@echo off
echo 🌤️ TMD Weather MCP - Complete Setup for Windows
echo ===============================================

echo 📋 Checking requirements...

REM Check if Git is installed
where git >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Git not found!
    echo.
    echo 📥 Installing Git for Windows...
    
    REM Try winget first
    where winget >nul 2>&1
    if %errorlevel% equ 0 (
        echo Using winget to install Git...
        winget install --id Git.Git --silent
        if %errorlevel% equ 0 (
            echo ✅ Git installed via winget
        ) else (
            echo ⚠️ Winget installation failed
            goto :manual_git_install
        )
    ) else (
        goto :manual_git_install
    )
    
    REM Refresh PATH
    echo 🔄 Refreshing PATH...
    call refreshenv 2>nul || echo Please restart Command Prompt for PATH changes
    
    REM Check again
    where git >nul 2>&1
    if %errorlevel% neq 0 (
        goto :manual_git_install
    )
) else (
    echo ✅ Git found
)

REM Check if GitHub CLI is installed
where gh >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ GitHub CLI not found!
    echo.
    echo 📥 Installing GitHub CLI...
    
    REM Try winget first
    where winget >nul 2>&1
    if %errorlevel% equ 0 (
        echo Using winget to install GitHub CLI...
        winget install --id GitHub.cli --silent
        if %errorlevel% equ 0 (
            echo ✅ GitHub CLI installed via winget
        ) else (
            echo ⚠️ Winget installation failed
            goto :manual_gh_install
        )
    ) else (
        goto :manual_gh_install
    )
    
    REM Refresh PATH
    echo 🔄 Refreshing PATH...
    call refreshenv 2>nul || echo Please restart Command Prompt for PATH changes
    
    REM Check again
    where gh >nul 2>&1
    if %errorlevel% neq 0 (
        goto :manual_gh_install
    )
) else (
    echo ✅ GitHub CLI found
)

REM Configure Git if needed
git config --get user.email >nul 2>&1
if %errorlevel% neq 0 (
    echo ⚙️ Configuring Git...
    set /p GIT_NAME="Enter your name: "
    set /p GIT_EMAIL="Enter your email: "
    
    git config --global user.name "%GIT_NAME%"
    git config --global user.email "%GIT_EMAIL%"
    echo ✅ Git configured
)

echo.
echo 🔐 Logging into GitHub...
gh auth login

if %errorlevel% neq 0 (
    echo ❌ GitHub login failed
    goto :manual_setup
)

echo.
echo 📂 Setting up repository...

REM Navigate to project directory  
cd /d "C:\Users\NT\Desktop\BootcampFile\tmd-weather-mcp-server"

if not exist "tmd_weather_server.py" (
    echo ❌ Not in correct directory!
    echo Please make sure you're in the tmd-weather-mcp-server folder
    pause
    exit /b 1
)

REM Initialize git if needed
if not exist ".git" (
    git init
    echo ✅ Git repository initialized
)

REM Add all files
git add .

REM Create commit
git diff --staged --quiet
if %errorlevel% neq 0 (
    git commit -m "🌤️ Initial commit: TMD Weather MCP Server"
    echo ✅ Initial commit created
) else (
    echo ℹ️ No changes to commit
)

echo.
echo 🚀 Creating GitHub repository...

REM Get username from git config or ask
for /f "tokens=*" %%i in ('git config --get user.name 2^>nul') do set GIT_USER=%%i
if "%GIT_USER%"=="" (
    set /p GIT_USER="Enter GitHub username: "
)

REM Create repository
gh repo create tmd-weather-mcp --public --description "🌤️ Model Context Protocol Server for Thai Meteorological Department Weather API" --source . --push

if %errorlevel% equ 0 (
    echo.
    echo 🎉 SUCCESS! Repository created and pushed!
    echo ================================
    echo.
    echo 📋 Repository: https://github.com/%GIT_USER%/tmd-weather-mcp
    echo 📚 View online: https://github.com/%GIT_USER%/tmd-weather-mcp
    echo.
    echo 🚀 Next steps for deployment:
    echo 1. Deploy to server:
    echo    git clone https://github.com/%GIT_USER%/tmd-weather-mcp.git
    echo    cd tmd-weather-mcp
    echo    ./docker-manage.sh up-prod
    echo.
    echo 2. Or use deployment script:
    echo    ./deploy.sh --host YOUR_SERVER_IP --method git --prod
    echo.
) else (
    echo ❌ Repository creation failed
    goto :manual_setup
)

goto :end

:manual_git_install
echo.
echo 📥 Please install Git manually:
echo 1. Go to: https://git-scm.com/download/windows
echo 2. Download and install Git for Windows
echo 3. Restart Command Prompt
echo 4. Run this script again
echo.
pause
exit /b 1

:manual_gh_install
echo.
echo 📥 Please install GitHub CLI manually:
echo 1. Go to: https://cli.github.com/
echo 2. Download for Windows
echo 3. Install the .msi file
echo 4. Restart Command Prompt
echo 5. Run this script again
echo.
pause
exit /b 1

:manual_setup
echo.
echo 🔧 Manual setup required:
echo.
echo 1. Create repository at: https://github.com/new
echo    - Repository name: tmd-weather-mcp
echo    - Make it public
echo    - Don't add README
echo.
echo 2. Then run these commands:
echo    cd "C:\Users\NT\Desktop\BootcampFile\tmd-weather-mcp-server"
echo    git init
echo    git add .
echo    git commit -m "Initial commit"
echo    git remote add origin https://github.com/YOUR_USERNAME/tmd-weather-mcp.git
echo    git branch -M main
echo    git push -u origin main
echo.
pause
exit /b 1

:end
echo.
echo ✅ Setup completed!
pause
