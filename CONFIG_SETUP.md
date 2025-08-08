# การกำหนดค่า Claude Desktop Configuration

## ไฟล์ `claude_desktop_config.json` ที่สมบูรณ์

ไฟล์ `claude_desktop_config_complete.json` ในโฟลเดอร์นี้มีการกำหนดค่าทั้งหมด รวมทั้ง TMD Weather MCP Server

## วิธีการใช้งาน

### 1. ค้นหาไฟล์ config ของ Claude Desktop
```
Windows: %APPDATA%\Claude\claude_desktop_config.json
```

### 2. คัดลอกเนื้อหาจากไฟล์
คัดลอกเนื้อหาจาก `claude_desktop_config_complete.json` ไปใส่ในไฟล์ config จริง

### 3. ตรวจสอบ path ต่างๆ
ให้แน่ใจว่า path ทั้งหมดถูกต้อง:
- ✅ `C:/Users/NT/Desktop/BootcampFile/tmd-weather-mcp-server` - TMD Weather Server
- ✅ Path ของ server อื่นๆ ตามที่กำหนดไว้

### 4. Restart Claude Desktop
หลังจากแก้ไขไฟล์แล้ว ให้ restart Claude Desktop

## MCP Servers ที่มี

### 1. **mcp-mssql-1.0**
- Database: Microsoft SQL Server
- Environment: Conda (mcp-mssql-1.0)

### 2. **mcp-rag-qdrant-1.0** 
- Vector Database: Qdrant
- RAG with Ollama embedding
- Remote endpoints configured

### 3. **filesystem**
- File system access
- Directory: `/Users/NT/Desktop/BootcampFile`

### 4. **dmsc-specimen-server**
- DMSC Specimen data
- Virtual environment: `.venv`

### 5. **tmd-weather** ⭐ (ใหม่)
- Thai Meteorological Department API
- Weather data from all stations
- Station search and location-based queries

## การทดสอบ

### ตรวจสอบ Icons ใน Claude Desktop
หลัง restart ควรเห็น:
- 🔨 hammer icon - แสดง Tools ทั้งหมด
- 🔌 plug icon - แสดง Resources และ Prompts

### คำสั่งทดสอบ TMD Weather Server
- "แสดงสถานีตรวจวัดอากาศทั้งหมด"
- "สภาพอากาศในจังหวัดเชียงใหม่"  
- "หาสถานีใกล้กรุงเทพฯ"
- "สรุปสภาพอากาศทั่วประเทศ"

## การแก้ไขปัญหา

### หาก TMD Weather Server ไม่ทำงาน:
1. ตรวจสอบว่าติดตั้ง `uv` แล้ว
2. รัน `setup.bat` ในโฟลเดอร์ server
3. ตรวจสอบ logs ใน `%APPDATA%\Claude\logs\mcp*.log`

### หาก Server อื่นๆ มีปัญหา:
1. ตรวจสอบ path ของ Python executable
2. ตรวจสอบว่า dependencies ติดตั้งครบ
3. ดู error messages ใน Claude Desktop logs

## Path Notes
- ใช้ forward slash (`/`) หรือ escaped backslash (`\\`) ใน JSON
- ตรวจสอบว่าทุก path มีอยู่จริง
- Environment variables ถูกตั้งค่าถูกต้อง
