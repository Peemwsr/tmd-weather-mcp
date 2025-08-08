# Debug Script สำหรับตรวจสอบ MCP Configuration

## ตรวจสอบไฟล์ Configuration

### 1. หาไฟล์ claude_desktop_config.json
```cmd
echo %APPDATA%\Claude\claude_desktop_config.json
```

### 2. ตรวจสอบเนื้อหาไฟล์
```cmd
type "%APPDATA%\Claude\claude_desktop_config.json"
```

### 3. ตรวจสอบว่า TMD Weather Server ทำงาน
```cmd
cd "C:\Users\NT\Desktop\BootcampFile\tmd-weather-mcp-server"
uv run test_run.py
```

### 4. ทดสอบการเชื่อมต่อ API โดยตรง
```cmd
cd "C:\Users\NT\Desktop\BootcampFile\tmd-weather-mcp-server"
uv run -c "import asyncio; from weather_api import TMDWeatherAPI; asyncio.run(TMDWeatherAPI().fetch_weather_data())"
```

### 5. ตรวจสอบ Dependencies
```cmd
cd "C:\Users\NT\Desktop\BootcampFile\tmd-weather-mcp-server"
uv pip list
```

## ตรวจสอบ Claude Desktop Logs

### Main Log
```cmd
type "%APPDATA%\Claude\logs\mcp.log"
```

### TMD Weather Server Log
```cmd
type "%APPDATA%\Claude\logs\mcp-server-tmd-weather.log"
```

### หา Error Messages
```cmd
findstr /i "error\|failed\|exception" "%APPDATA%\Claude\logs\mcp*.log"
```

## ขั้นตอนการแก้ไขปัญหา

### 1. Restart Claude Desktop
- ปิด Claude Desktop ให้หมด
- เปิดใหม่และรอ 1-2 นาที

### 2. ตรวจสอบ Path
- ให้แน่ใจว่าโฟลเดอร์ tmd-weather-mcp-server มีอยู่จริง
- ตรวจสอบว่า uv command ใช้งานได้

### 3. Manual Start
```cmd
cd "C:\Users\NT\Desktop\BootcampFile\tmd-weather-mcp-server"
uv run tmd_weather_server.py
```

## คำสั่งทดสอบใน Claude Desktop

หลังจากเห็น hammer icon แล้ว ลองพิมพ์:

### Basic Tests
- "list all weather stations"  
- "แสดงสถานีตรวจวัด"
- "สภาพอากาศกรุงเทพ"

### Advanced Tests  
- "หาสถานีใกล้พิกัด 13.7563, 100.5018"
- "เปรียบเทียบสภาพอากาศเชียงใหม่กับภูเก็ต"
- "สรุปสภาพอากาศทั่วประเทศ"

## Expected Results

### ถ้าทำงานปกติจะเห็น:
- 🔨 hammer icon ใน Claude Desktop
- การตอบสนองของ TMD weather tools
- ข้อมูลสถานีและสภาพอากาศเป็นภาษาไทย

### ถ้าไม่ทำงาน:
- ไม่มี hammer icon
- Claude ตอบว่าไม่รู้จัก weather tools
- Error messages ใน logs
