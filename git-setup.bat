@echo off
REM TMD Weather MCP Server - Windows Git Setup Script

setlocal enabledelayedexpansion

REM Colors (limited in Windows CMD)
set "INFO_COLOR=echo [INFO]"
set "SUCCESS_COLOR=echo [SUCCESS]"
set "WARNING_COLOR=echo [WARNING]"
set "ERROR_COLOR=echo [ERROR]"

REM Project info
set PROJECT_NAME=tmd-weather-mcp
set PROJECT_DESCRIPTION=Model Context Protocol Server for Thai Meteorological Department Weather API
set BRANCH_NAME=main
set IS_PRIVATE=false

REM Parse arguments
:parse_args
if "%1"=="" goto :validate_args
if "%1"=="--username" (
    set GITHUB_USERNAME=%2
    shift
    shift
    goto :parse_args
)
if "%1"=="--repo" (
    set REPO_URL=%2
    shift
    shift
    goto :parse_args
)
if "%1"=="--private" (
    set IS_PRIVATE=true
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
if "%GITHUB_USERNAME%"=="" if "%REPO_URL%"=="" (
    echo [ERROR] Either --username or --repo must be provided
    call :show_usage
    exit /b 1
)

goto :main

:show_usage
echo TMD Weather MCP Server - Windows Git Setup Script
echo.
echo Usage: %0 [OPTIONS]
echo.
echo Options:
echo   --username USER    GitHub username
echo   --repo REPO_URL    GitHub repository URL
echo   --private          Create private repository
echo   --help             Show this help message
echo.
echo Examples:
echo   %0 --username myuser
echo   %0 --repo https://github.com/myuser/tmd-weather-mcp.git
echo   %0 --username myuser --private
echo.
goto :eof

:check_prerequisites
%INFO_COLOR% Checking prerequisites...

REM Check git
where git >nul 2>&1
if %errorlevel% neq 0 (
    %ERROR_COLOR% Git is not installed. Please install git first.
    echo Download from: https://git-scm.com/download/windows
    exit /b 1
)

REM Check gh CLI (optional)
where gh >nul 2>&1
if %errorlevel% equ 0 (
    set HAS_GH_CLI=true
    %INFO_COLOR% GitHub CLI detected - can create repository automatically
) else (
    set HAS_GH_CLI=false
    %WARNING_COLOR% GitHub CLI not found - you'll need to create repository manually
)

REM Check if we're in the right directory
if not exist "tmd_weather_server.py" (
    %ERROR_COLOR% Please run this script from the tmd-weather-mcp-server directory
    exit /b 1
)

%SUCCESS_COLOR% Prerequisites check passed!
goto :eof

:init_git_repo
%INFO_COLOR% Initializing git repository...

if exist ".git" (
    %INFO_COLOR% Git repository already exists
) else (
    git init
    if %errorlevel% equ 0 (
        %SUCCESS_COLOR% Git repository initialized
    ) else (
        %ERROR_COLOR% Failed to initialize git repository
        exit /b 1
    )
)

REM Configure git if needed
git config --get user.email >nul 2>&1
if %errorlevel% neq 0 (
    %WARNING_COLOR% Git email not configured. Please run:
    echo   git config --global user.email "your-email@example.com"
    echo   git config --global user.name "Your Name"
    pause
)
goto :eof

:determine_repo_url
if not "%REPO_URL%"=="" (
    %INFO_COLOR% Using provided repository URL: %REPO_URL%
    goto :eof
)

if "%GITHUB_USERNAME%"=="" (
    %ERROR_COLOR% Either --repo or --username must be provided
    exit /b 1
)

set REPO_URL=https://github.com/%GITHUB_USERNAME%/%PROJECT_NAME%.git
%INFO_COLOR% Using repository URL: %REPO_URL%
goto :eof

:create_github_repo
if "%HAS_GH_CLI%"=="false" (
    %WARNING_COLOR% GitHub CLI not available. Please create repository manually:
    echo   1. Go to https://github.com/new
    echo   2. Repository name: %PROJECT_NAME%
    echo   3. Description: %PROJECT_DESCRIPTION%
    if "%IS_PRIVATE%"=="true" (
        echo   4. Set as Private
    ) else (
        echo   4. Set as Public
    )
    echo   5. Don't initialize with README (we have our own^)
    echo.
    pause
    goto :eof
)

%INFO_COLOR% Creating GitHub repository...

REM Check if already logged in
gh auth status >nul 2>&1
if %errorlevel% neq 0 (
    %INFO_COLOR% Please login to GitHub CLI:
    gh auth login
)

REM Create repository
if "%IS_PRIVATE%"=="true" (
    set PRIVACY_FLAG=--private
) else (
    set PRIVACY_FLAG=--public
)

gh repo create %PROJECT_NAME% %PRIVACY_FLAG% --description "%PROJECT_DESCRIPTION%" --source . --push
if %errorlevel% equ 0 (
    %SUCCESS_COLOR% GitHub repository created and pushed!
    set REPO_CREATED=true
) else (
    %WARNING_COLOR% Repository might already exist, continuing with push...
    set REPO_CREATED=false
)
goto :eof

:add_and_commit
%INFO_COLOR% Adding files to git...

git add .
if %errorlevel% neq 0 (
    %ERROR_COLOR% Failed to add files to git
    exit /b 1
)

REM Check if there are changes to commit
git diff --staged --quiet
if %errorlevel% equ 0 (
    %INFO_COLOR% No changes to commit
    goto :eof
)

%INFO_COLOR% Creating initial commit...
git commit -m "🌤️ Initial commit: TMD Weather MCP Server"
if %errorlevel% equ 0 (
    %SUCCESS_COLOR% Initial commit created!
) else (
    %ERROR_COLOR% Failed to create commit
    exit /b 1
)
goto :eof

:setup_remote_and_push
%INFO_COLOR% Setting up remote repository...

REM Check if remote already exists
git remote get-url origin >nul 2>&1
if %errorlevel% equ 0 (
    for /f %%i in ('git remote get-url origin') do set EXISTING_REMOTE=%%i
    if not "!EXISTING_REMOTE!"=="%REPO_URL%" (
        %WARNING_COLOR% Existing remote differs from target URL
        %INFO_COLOR% Existing: !EXISTING_REMOTE!
        %INFO_COLOR% Target: %REPO_URL%
        set /p "UPDATE_REMOTE=Update remote URL? (y/N): "
        if /i "!UPDATE_REMOTE!"=="y" (
            git remote set-url origin %REPO_URL%
            %INFO_COLOR% Remote URL updated
        )
    ) else (
        %INFO_COLOR% Remote origin already set correctly
    )
) else (
    git remote add origin %REPO_URL%
    if %errorlevel% equ 0 (
        %SUCCESS_COLOR% Remote origin added
    ) else (
        %ERROR_COLOR% Failed to add remote origin
        exit /b 1
    )
)

%INFO_COLOR% Pushing to repository...
git push -u origin %BRANCH_NAME%
if %errorlevel% equ 0 (
    %SUCCESS_COLOR% Successfully pushed to %REPO_URL%
) else (
    %ERROR_COLOR% Failed to push to repository
    echo This might be due to:
    echo   1. Repository doesn't exist
    echo   2. Authentication issues  
    echo   3. Permission denied
    echo.
    %INFO_COLOR% Please check the repository exists and you have push access
    exit /b 1
)
goto :eof

:update_deployment_scripts
%INFO_COLOR% Updating deployment scripts with repository URL...

REM Update deploy.sh if exists
if exist "deploy.sh" (
    powershell -Command "(Get-Content 'deploy.sh') -replace 'GIT_REPO=\"https://github.com/yourusername/tmd-weather-mcp.git\"', 'GIT_REPO=\"%REPO_URL%\"' | Set-Content 'deploy.sh'"
    %INFO_COLOR% Updated deploy.sh
)

REM Update README.md
if exist "README.md" if not "%GITHUB_USERNAME%"=="" (
    powershell -Command "(Get-Content 'README.md') -replace 'yourusername', '%GITHUB_USERNAME%' | Set-Content 'README.md'"
    %INFO_COLOR% Updated README.md
)

REM Commit updates if any
git diff --quiet
if %errorlevel% neq 0 (
    git add .
    git commit -m "📝 Update repository URLs in deployment scripts"
    git push origin %BRANCH_NAME%
    %SUCCESS_COLOR% Repository URLs updated and pushed
)
goto :eof

:show_final_info
echo.
echo 🎉 Repository setup completed!
echo ================================
%INFO_COLOR% Repository: %REPO_URL%
%INFO_COLOR% Branch: %BRANCH_NAME%
echo.

echo 📋 Next steps:
echo 1. View your repository: %REPO_URL:.git=%
echo 2. Clone on other machines:
echo    git clone %REPO_URL%
echo.

echo 🚀 Deployment commands:
echo # Deploy to remote server
echo ./deploy.sh --host YOUR_SERVER_IP --method git --prod
echo.
echo # Deploy via Docker  
echo ./deploy.sh --host YOUR_SERVER_IP --method docker --registry %GITHUB_USERNAME%
echo.

echo 📚 Documentation:
echo • README.md - Project overview
echo • DEPLOYMENT_GUIDE.md - Deployment instructions
echo • DOCKER_README.md - Docker setup guide
echo.

echo 🌐 After deployment, access at:
echo • http://your-server/docs - API documentation
echo • http://your-server/health - Health check
echo • http://your-server/mcp/tools - MCP tools list
echo.
goto :eof

:main
echo 🌤️ TMD Weather MCP Server - Git Repository Setup
echo ==================================================

call :check_prerequisites
if %errorlevel% neq 0 exit /b 1

call :determine_repo_url
call :init_git_repo
if %errorlevel% neq 0 exit /b 1

if not "%REPO_CREATED%"=="true" (
    call :create_github_repo
)

call :add_and_commit
if %errorlevel% neq 0 exit /b 1

call :setup_remote_and_push
if %errorlevel% neq 0 exit /b 1

call :update_deployment_scripts
call :show_final_info

endlocal
