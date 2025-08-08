@echo off
echo 🌤️ TMD Weather MCP - Quick GitHub Setup for Windows
echo =====================================================

REM Check if GitHub CLI is installed
where gh >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ GitHub CLI not found!
    echo.
    echo 📥 Please install GitHub CLI first:
    echo 1. Go to: https://cli.github.com/
    echo 2. Download for Windows
    echo 3. Install the .msi file
    echo 4. Restart Command Prompt
    echo.
    echo Or install via winget:
    echo    winget install --id GitHub.cli
    echo.
    pause
    exit /b 1
)

echo ✅ GitHub CLI found!

REM Get GitHub username
set /p GITHUB_USERNAME="Enter your GitHub username: "
if "%GITHUB_USERNAME%"=="" (
    echo ❌ Username cannot be empty
    pause
    exit /b 1
)

echo.
echo 🔐 Logging into GitHub...
gh auth login

if %errorlevel% neq 0 (
    echo ❌ GitHub login failed
    pause
    exit /b 1
)

echo.
echo 📂 Setting up Git repository...

REM Navigate to project directory
cd /d "C:\Users\NT\Desktop\BootcampFile\tmd-weather-mcp-server"

REM Initialize git if not already done
if not exist ".git" (
    git init
    echo ✅ Git repository initialized
)

REM Add all files
git add .

REM Create initial commit
git commit -m "🌤️ Initial commit: TMD Weather MCP Server

Features:
- 5 MCP tools for Thai weather data
- HTTP API with FastAPI  
- Docker deployment support
- Production-ready configuration
- Automated deployment scripts
- Comprehensive documentation

Data source: กรมอุตุนิยมวิทยา (TMD)"

if %errorlevel% neq 0 (
    echo ⚠️  No changes to commit or commit failed
)

echo.
echo 🚀 Creating GitHub repository...

REM Create repository and push
gh repo create tmd-weather-mcp --public --description "🌤️ Model Context Protocol Server for Thai Meteorological Department Weather API" --source . --push

if %errorlevel% equ 0 (
    echo.
    echo 🎉 SUCCESS! Repository created and pushed!
    echo ================================
    echo.
    echo 📋 Your repository: https://github.com/%GITHUB_USERNAME%/tmd-weather-mcp
    echo.
    echo 🚀 Next steps:
    echo 1. View repository: https://github.com/%GITHUB_USERNAME%/tmd-weather-mcp
    echo 2. Deploy to server:
    echo    ./deploy.sh --host YOUR_SERVER_IP --method git --prod
    echo.
    echo 📚 Documentation available:
    echo • README.md - Project overview
    echo • DEPLOYMENT_GUIDE.md - Deployment instructions  
    echo • DOCKER_README.md - Docker setup
    echo.
) else (
    echo.
    echo ❌ Failed to create repository
    echo.
    echo 🔧 Try manual method:
    echo 1. Go to: https://github.com/new
    echo 2. Repository name: tmd-weather-mcp
    echo 3. Make it public
    echo 4. Don't add README
    echo 5. Create repository
    echo 6. Then run:
    echo    git remote add origin https://github.com/%GITHUB_USERNAME%/tmd-weather-mcp.git
    echo    git branch -M main  
    echo    git push -u origin main
    echo.
)

pause
