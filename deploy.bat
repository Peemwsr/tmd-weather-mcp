@echo off
REM TMD Weather MCP Server - Windows Deployment Script

setlocal enabledelayedexpansion

REM Configuration
set PROJECT_NAME=tmd-weather-mcp
set DOCKER_IMAGE=tmd-weather-mcp
set DEPLOY_USER=deploy
set DEPLOY_PATH=/opt/tmd-weather-mcp
set SSH_PORT=22
set USE_PROD=false

REM Parse arguments
:parse_args
if "%1"=="" goto :validate_args
if "%1"=="--host" (
    set TARGET_HOST=%2
    shift
    shift
    goto :parse_args
)
if "%1"=="--user" (
    set SSH_USER=%2
    shift
    shift
    goto :parse_args
)
if "%1"=="--method" (
    set DEPLOY_METHOD=%2
    shift
    shift
    goto :parse_args
)
if "%1"=="--registry" (
    set DOCKER_REGISTRY=%2
    shift
    shift
    goto :parse_args
)
if "%1"=="--prod" (
    set USE_PROD=true
    shift
    goto :parse_args
)
if "%1"=="--help" (
    call :show_usage
    exit /b 0
)
echo Unknown option: %1
call :show_usage
exit /b 1

:validate_args
if "%TARGET_HOST%"=="" (
    echo [ERROR] Target host is required. Use --host option.
    call :show_usage
    exit /b 1
)

if "%DEPLOY_METHOD%"=="" set DEPLOY_METHOD=files

goto :main

:show_usage
echo TMD Weather MCP Server - Windows Deployment Script
echo.
echo Usage: %0 [OPTIONS]
echo.
echo Options:
echo   --host HOST        Target host (IP or domain)
echo   --user USER        SSH user (default: deploy)
echo   --method METHOD    Deployment method (docker^|files)
echo   --registry URL     Docker registry URL
echo   --prod             Use production configuration
echo   --help             Show this help message
echo.
echo Examples:
echo   %0 --host 192.168.1.100 --method files
echo   %0 --host my-server.com --method docker --registry docker.io/myuser
echo   %0 --host 10.0.0.50 --method files --prod
echo.
goto :eof

:log_info
echo [INFO] %~1
goto :eof

:log_success
echo [SUCCESS] %~1
goto :eof

:log_error
echo [ERROR] %~1
goto :eof

:log_warning
echo [WARNING] %~1
goto :eof

:check_prerequisites
call :log_info "Checking prerequisites..."

REM Check if we have required tools
where ssh >nul 2>&1
if %errorlevel% neq 0 (
    call :log_error "SSH client not found. Please install OpenSSH or PuTTY."
    exit /b 1
)

where scp >nul 2>&1
if %errorlevel% neq 0 (
    call :log_error "SCP not found. Please install OpenSSH."
    exit /b 1
)

if "%DEPLOY_METHOD%"=="docker" (
    where docker >nul 2>&1
    if !errorlevel! neq 0 (
        call :log_error "Docker not found. Required for docker deployment method."
        exit /b 1
    )
)

REM Test SSH connection
ssh %SSH_USER%@%TARGET_HOST% -p %SSH_PORT% "echo 'SSH test'" >nul 2>&1
if %errorlevel% neq 0 (
    call :log_error "Cannot connect to target host: %TARGET_HOST%"
    exit /b 1
)

call :log_success "Prerequisites check passed!"
goto :eof

:deploy_via_docker
call :log_info "Deploying via Docker..."

REM Build image
if "%DOCKER_REGISTRY%"=="" (
    set FULL_IMAGE_NAME=%DOCKER_IMAGE%:latest
) else (
    set FULL_IMAGE_NAME=%DOCKER_REGISTRY%/%DOCKER_IMAGE%:latest
)

call :log_info "Building Docker image: %FULL_IMAGE_NAME%"
docker build -t %FULL_IMAGE_NAME% .
if %errorlevel% neq 0 (
    call :log_error "Docker build failed!"
    exit /b 1
)

if not "%DOCKER_REGISTRY%"=="" (
    call :log_info "Pushing to registry..."
    docker push %FULL_IMAGE_NAME%
    if !errorlevel! neq 0 (
        call :log_error "Docker push failed!"
        exit /b 1
    )
)

REM Deploy on target host
call :log_info "Deploying on target host..."

REM Create temporary script
set TEMP_SCRIPT=%TEMP%\deploy_docker.sh
(
echo #!/bin/bash
echo sudo mkdir -p %DEPLOY_PATH%
echo cd %DEPLOY_PATH%
echo sudo docker pull %FULL_IMAGE_NAME%
echo sudo docker-compose down ^|^| true
echo cat ^> docker-compose.yml ^<^< 'EOL'
echo version: '3.8'
echo services:
echo   tmd-weather-mcp:
echo     image: %FULL_IMAGE_NAME%
echo     container_name: tmd-weather-mcp-server
echo     restart: unless-stopped
echo     ports:
echo       - "8000:8000"
echo     environment:
echo       - MCP_TRANSPORT=http
echo       - HOST=0.0.0.0
echo       - PORT=8000
echo EOL
echo sudo docker-compose up -d
echo sleep 10
echo curl -f http://localhost:8000/health ^|^| echo "Health check failed"
) > %TEMP_SCRIPT%

REM Transfer and execute script
scp -P %SSH_PORT% %TEMP_SCRIPT% %SSH_USER%@%TARGET_HOST%:/tmp/deploy_docker.sh
ssh %SSH_USER%@%TARGET_HOST% -p %SSH_PORT% "chmod +x /tmp/deploy_docker.sh && /tmp/deploy_docker.sh && rm /tmp/deploy_docker.sh"

del %TEMP_SCRIPT%

if %errorlevel% equ 0 (
    call :log_success "Docker deployment completed!"
) else (
    call :log_error "Docker deployment failed!"
    exit /b 1
)
goto :eof

:deploy_via_files
call :log_info "Deploying via file transfer..."

REM Create deployment package
set TIMESTAMP=%date:~10,4%%date:~4,2%%date:~7,2%_%time:~0,2%%time:~3,2%%time:~6,2%
set TIMESTAMP=%TIMESTAMP: =0%
set PACKAGE_NAME=tmd-weather-mcp-%TIMESTAMP%.zip

call :log_info "Creating deployment package: %PACKAGE_NAME%"

REM Create temporary directory and package
powershell -Command "& {
    $exclude = @('*.git*', '__pycache__', '*.venv*', 'logs\*', '*.pyc')
    $files = Get-ChildItem -Recurse | Where-Object { 
        $item = $_
        -not ($exclude | Where-Object { $item.FullName -like \"*$_*\" })
    }
    Compress-Archive -Path $files.FullName -DestinationPath '%PACKAGE_NAME%' -Force
}"

if %errorlevel% neq 0 (
    call :log_error "Failed to create deployment package!"
    exit /b 1
)

REM Transfer package
call :log_info "Transferring package to target host..."
scp -P %SSH_PORT% %PACKAGE_NAME% %SSH_USER%@%TARGET_HOST%:/tmp/

REM Create deployment script
set TEMP_SCRIPT=%TEMP%\deploy_files.sh
(
echo #!/bin/bash
echo sudo mkdir -p %DEPLOY_PATH%
echo cd %DEPLOY_PATH%
echo sudo docker-compose down ^|^| true
if "%USE_PROD%"=="true" (
    echo sudo unzip -o /tmp/%PACKAGE_NAME%
    echo sudo chown -R $USER:$USER %DEPLOY_PATH%
    echo chmod +x docker-manage.sh
    echo ./docker-manage.sh up-prod
) else (
    echo sudo unzip -o /tmp/%PACKAGE_NAME%
    echo sudo chown -R $USER:$USER %DEPLOY_PATH%
    echo chmod +x docker-manage.sh
    echo ./docker-manage.sh up
)
echo rm /tmp/%PACKAGE_NAME%
echo sleep 15
echo ./docker-manage.sh health
) > %TEMP_SCRIPT%

REM Transfer and execute deployment script
scp -P %SSH_PORT% %TEMP_SCRIPT% %SSH_USER%@%TARGET_HOST%:/tmp/deploy_files.sh
ssh %SSH_USER%@%TARGET_HOST% -p %SSH_PORT% "chmod +x /tmp/deploy_files.sh && /tmp/deploy_files.sh && rm /tmp/deploy_files.sh"

REM Cleanup
del %PACKAGE_NAME%
del %TEMP_SCRIPT%

if %errorlevel% equ 0 (
    call :log_success "File transfer deployment completed!"
) else (
    call :log_error "File transfer deployment failed!"
    exit /b 1
)
goto :eof

:main
call :log_info "Starting deployment to %TARGET_HOST% using %DEPLOY_METHOD% method..."

REM Check prerequisites
call :check_prerequisites
if %errorlevel% neq 0 exit /b 1

REM Deploy based on method
if "%DEPLOY_METHOD%"=="docker" (
    call :deploy_via_docker
) else if "%DEPLOY_METHOD%"=="files" (
    call :deploy_via_files
) else (
    call :log_error "Unknown deployment method: %DEPLOY_METHOD%"
    call :log_info "Supported methods: docker, files"
    exit /b 1
)

if %errorlevel% neq 0 exit /b 1

REM Final verification
call :log_info "Verifying deployment..."
timeout /t 5 /nobreak >nul

ssh %SSH_USER%@%TARGET_HOST% -p %SSH_PORT% "curl -f http://localhost/health" >nul 2>&1
if %errorlevel% equ 0 (
    call :log_success "🎉 Deployment successful! Service is healthy."
    call :log_info "Access your TMD Weather MCP Server at: http://%TARGET_HOST%"
) else (
    call :log_warning "⚠️ Deployment completed but health check failed."
    call :log_info "Check logs with: ssh %SSH_USER%@%TARGET_HOST% 'cd %DEPLOY_PATH% && ./docker-manage.sh logs'"
)

endlocal
