@echo off
REM สคริปต์สำหรับติดตั้งและรัน TMD Weather MCP Server
REM สำหรับ Windows

title TMD Weather MCP Server

echo 🌤️  TMD Weather MCP Server - ติดตั้งและเรียกใช้งาน
echo ============================================================

:check_python
echo กำลังตรวจสอบ Python...
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ ไม่พบ Python กรุณาติดตั้ง Python 3.10+ จาก https://python.org
    pause
    exit /b 1
)

for /f "tokens=2" %%i in ('python --version') do set python_version=%%i
echo Python version: %python_version%
echo ✅ พบ Python

:check_uv
echo กำลังตรวจสอบ uv...
uv --version >nul 2>&1
if %errorlevel% neq 0 (
    echo 📦 กำลังติดตั้ง uv...
    powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
    if %errorlevel% neq 0 (
        echo ❌ ไม่สามารถติดตั้ง uv ได้
        pause
        exit /b 1
    )
    echo ✅ ติดตั้ง uv เสร็จสิ้น
) else (
    echo ✅ uv ติดตั้งแล้ว
)

:main_menu
echo.
echo เลือกการดำเนินการ:
echo 1) ติดตั้งระบบ
echo 2) ทดสอบระบบ  
echo 3) รันเซิร์ฟเวอร์
echo 4) แสดงคำแนะนำการใช้งาน
echo 5) ออก
echo.
set /p choice="เลือก (1-5): "

if "%choice%"=="1" goto install
if "%choice%"=="2" goto test
if "%choice%"=="3" goto run_server
if "%choice%"=="4" goto show_instructions
if "%choice%"=="5" goto exit
echo ❌ เลือกไม่ถูกต้อง กรุณาเลือก 1-5
goto main_menu

:install
echo 📦 กำลังติดตั้ง dependencies...

REM สร้าง virtual environment
uv venv
if %errorlevel% neq 0 (
    echo ❌ ไม่สามารถสร้าง virtual environment ได้
    pause
    goto main_menu
)

REM เปิดใช้งาน virtual environment และติดตั้ง
call .venv\Scripts\activate
uv pip install -e .
if %errorlevel% neq 0 (
    echo ❌ ไม่สามารถติดตั้ง dependencies ได้
    pause
    goto main_menu
)

echo ✅ ติดตั้ง dependencies เสร็จสิ้น
echo 🎉 ติดตั้งเสร็จสิ้น!
pause
goto main_menu

:test
echo 🧪 กำลังทดสอบระบบ...
call .venv\Scripts\activate
python test_run.py
pause
goto main_menu

:run_server
echo 🚀 กำลังเรียกใช้ TMD Weather MCP Server...
echo กด Ctrl+C เพื่อหยุดเซิร์ฟเวอร์
call .venv\Scripts\activate
uv run tmd_weather_server.py
pause
goto main_menu

:show_instructions
echo.
echo 📋 คำแนะนำการใช้งาน:
echo.
echo 1. การกำหนดค่าใน Claude Desktop:
echo    แก้ไขไฟล์ %%APPDATA%%\Claude\claude_desktop_config.json
echo.
echo    {
echo        "mcpServers": {
echo            "tmd-weather": {
echo                "command": "uv",
echo                "args": [
echo                    "--directory",
echo                    "%CD%",
echo                    "run",
echo                    "tmd_weather_server.py"
echo                ]
echo            }
echo        }
echo    }
echo.
echo 2. รีสตาร์ท Claude Desktop
echo.
echo 3. ทดสอบด้วยคำสั่ง เช่น:
echo    - 'แสดงสถานีตรวจวัดอากาศทั้งหมด'
echo    - 'สภาพอากาศในจังหวัดเชียงใหม่'
echo    - 'สรุปสภาพอากาศทั่วประเทศ'
echo.
echo 4. ตรวจสอบ logs ใน %%APPDATA%%\Claude\logs\mcp*.log หากมีปัญหา
echo.
pause
goto main_menu

:exit
echo 👋 ขออำลา!
pause
exit /b 0
