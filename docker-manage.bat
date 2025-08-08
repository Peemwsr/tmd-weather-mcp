@echo off
REM TMD Weather MCP Server - Docker Management Script for Windows

setlocal enabledelayedexpansion

REM Project settings
set PROJECT_NAME=tmd-weather-mcp
set COMPOSE_FILE=docker-compose.yml
set COMPOSE_PROD_FILE=docker-compose.prod.yml

REM Functions
goto :main

:log_info
echo [INFO] %~1
goto :eof

:log_success
echo [SUCCESS] %~1
goto :eof

:log_warning
echo [WARNING] %~1
goto :eof

:log_error
echo [ERROR] %~1
goto :eof

:show_usage
echo TMD Weather MCP Server - Docker Management
echo.
echo Usage: %0 [COMMAND]
echo.
echo Commands:
echo   build         Build the Docker images
echo   up            Start services (development mode)
echo   up-prod       Start services (production mode)
echo   down          Stop and remove services
echo   restart       Restart services
echo   logs          Show logs
echo   status        Show service status
echo   health        Check service health
echo   clean         Remove unused Docker resources
echo   update        Pull latest images and restart
echo   test          Run API tests
echo.
goto :eof

:build_services
call :log_info "Building Docker images..."
docker-compose -f %COMPOSE_FILE% build --no-cache
if %errorlevel% equ 0 (
    call :log_success "Build completed!"
) else (
    call :log_error "Build failed!"
    exit /b 1
)
goto :eof

:start_development
call :log_info "Starting development services..."
docker-compose -f %COMPOSE_FILE% up -d --build
if %errorlevel% equ 0 (
    call :log_success "Development services started!"
    call :show_service_urls
) else (
    call :log_error "Failed to start services!"
    exit /b 1
)
goto :eof

:start_production
call :log_info "Starting production services..."
docker-compose -f %COMPOSE_FILE% -f %COMPOSE_PROD_FILE% up -d --build
if %errorlevel% equ 0 (
    call :log_success "Production services started!"
    call :show_service_urls
) else (
    call :log_error "Failed to start production services!"
    exit /b 1
)
goto :eof

:stop_services
call :log_info "Stopping services..."
docker-compose -f %COMPOSE_FILE% down
if %errorlevel% equ 0 (
    call :log_success "Services stopped!"
) else (
    call :log_error "Failed to stop services!"
)
goto :eof

:restart_services
call :log_info "Restarting services..."
docker-compose -f %COMPOSE_FILE% restart
if %errorlevel% equ 0 (
    call :log_success "Services restarted!"
) else (
    call :log_error "Failed to restart services!"
)
goto :eof

:show_logs
call :log_info "Showing service logs..."
docker-compose -f %COMPOSE_FILE% logs -f --tail=100
goto :eof

:show_status
call :log_info "Service status:"
docker-compose -f %COMPOSE_FILE% ps
echo.
call :log_info "Container resource usage:"
docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}\t{{.NetIO}}"
goto :eof

:check_health
call :log_info "Checking service health..."

REM Check main application
curl -s http://localhost/health >nul 2>&1
if %errorlevel% equ 0 (
    call :log_success "✓ TMD Weather MCP Server is healthy"
) else (
    call :log_error "✗ TMD Weather MCP Server is unhealthy"
)

REM Check direct application access
curl -s http://localhost:8000/health >nul 2>&1
if %errorlevel% equ 0 (
    call :log_success "✓ Direct application access working"
) else (
    call :log_warning "✗ Direct application access not working"
)

REM Check nginx
docker-compose exec nginx nginx -t >nul 2>&1
if %errorlevel% equ 0 (
    call :log_success "✓ Nginx configuration is valid"
) else (
    call :log_error "✗ Nginx configuration has errors"
)
goto :eof

:clean_docker
call :log_info "Cleaning unused Docker resources..."
docker system prune -f
docker volume prune -f
call :log_success "Docker cleanup completed!"
goto :eof

:update_services
call :log_info "Updating services..."
docker-compose -f %COMPOSE_FILE% pull
docker-compose -f %COMPOSE_FILE% up -d --build
call :log_success "Services updated!"
goto :eof

:run_tests
call :log_info "Running API tests..."

REM Wait for services to be ready
timeout /t 10 /nobreak >nul

REM Test health endpoint
echo Testing health endpoint...
curl -f http://localhost/health
if %errorlevel% neq 0 (
    call :log_error "Health check failed"
    exit /b 1
)

REM Test tools list
echo Testing tools list...
curl -f http://localhost/mcp/tools
if %errorlevel% neq 0 (
    call :log_error "Tools list failed"
    exit /b 1
)

call :log_success "All tests passed!"
goto :eof

:show_service_urls
echo.
call :log_info "Service URLs:"
echo   • Application: http://localhost:8000
echo   • Nginx Proxy: http://localhost
echo   • API Docs: http://localhost/docs
echo   • Health Check: http://localhost/health
echo   • Tools List: http://localhost/mcp/tools
docker-compose ps | findstr prometheus >nul 2>&1
if %errorlevel% equ 0 (
    echo   • Prometheus: http://localhost:9090
)
echo.
goto :eof

:main
REM Main script logic
if "%1"=="build" (
    call :build_services
) else if "%1"=="up" (
    call :start_development
) else if "%1"=="up-prod" (
    call :start_production
) else if "%1"=="down" (
    call :stop_services
) else if "%1"=="restart" (
    call :restart_services
) else if "%1"=="logs" (
    call :show_logs
) else if "%1"=="status" (
    call :show_status
) else if "%1"=="health" (
    call :check_health
) else if "%1"=="clean" (
    call :clean_docker
) else if "%1"=="update" (
    call :update_services
) else if "%1"=="test" (
    call :run_tests
) else (
    call :show_usage
    exit /b 1
)

endlocal
