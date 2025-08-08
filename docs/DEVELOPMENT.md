# MCP Server Development Guide

## Architecture Overview

TMD Weather MCP Server ใช้สถาปัตยกรรมแบบ modular ดังนี้:

```
tmd-weather-mcp-server/
├── tmd_weather_server.py    # MCP Server หลัก
├── weather_models.py        # Data models และ parser
├── weather_api.py          # API client และ cache
├── test_weather.py         # Unit tests
├── test_run.py            # Integration tests
└── docs/                  # Documentation
```

## Core Components

### 1. FastMCP Server (`tmd_weather_server.py`)

FastMCP server ที่ประกอบด้วย:
- **Tools**: 5 tools สำหรับดึงข้อมูลสภาพอากาศ
- **Resources**: 3 resources สำหรับข้อมูลพื้นฐาน
- **Prompts**: 3 prompt templates สำหรับการใช้งานทั่วไป

### 2. Data Models (`weather_models.py`)

#### WeatherStation
```python
@dataclass
class WeatherStation:
    wmo_station_number: str
    station_name_thai: str
    station_name_english: str
    province: str
    latitude: float
    longitude: float
```

#### WeatherObservation
```python
@dataclass
class WeatherObservation:
    datetime: datetime
    mean_sea_level_pressure: Optional[float]
    temperature: Optional[float]
    # ... other weather fields
```

#### TMDWeatherParser
XML parser ที่มีความสามารถ:
- Safe type conversion (float, int, datetime)
- Error handling สำหรับข้อมูลที่ไม่สมบูรณ์
- Structured parsing ของ XML hierarchy

### 3. API Client (`weather_api.py`)

#### TMDWeatherAPI
- Async HTTP client using `httpx`
- Configurable timeout and headers
- Proper connection management

#### WeatherDataCache
- In-memory caching ด้วย TTL
- Configurable cache duration
- Thread-safe operations

## MCP Features Implementation

### Tools

| Tool Name | Description | Parameters |
|-----------|-------------|------------|
| `get_all_stations` | ดึงรายชื่อสถานีทั้งหมด | - |
| `get_weather_by_province` | ค้นหาตามจังหวัด | province: str |
| `get_weather_by_station` | ค้นหาตามสถานี | station_name: str |
| `get_stations_near_location` | หาสถานีใกล้เคียง | latitude: float, longitude: float, radius_km: float |
| `get_weather_summary` | สรุปสภาพอากาศ | - |

### Resources

| URI | Description |
|-----|-------------|
| `tmd://stations` | รายชื่อสถานีทั้งหมด |
| `tmd://provinces` | รายชื่อจังหวัด |
| `tmd://api-schema` | โครงสร้างข้อมูล API |

### Prompts

| Prompt Name | Description | Arguments |
|-------------|-------------|-----------|
| `weather-report` | สร้างรายงานสภาพอากาศ | province: str, language: str? |
| `station-comparison` | เปรียบเทียบสถานี | station1: str, station2: str |
| `weather-summary` | สรุปสภาพอากาศ | - |

## Error Handling

### API Level
```python
try:
    response = await client.get(url, params=params)
    response.raise_for_status()
    return TMDWeatherParser.parse_xml(response.text)
except httpx.HTTPError as e:
    raise Exception(f"ไม่สามารถดึงข้อมูลจาก API ได้: {e}")
```

### Parser Level
```python
@staticmethod
def safe_float(value: str) -> Optional[float]:
    try:
        return float(value) if value and value.strip() else None
    except (ValueError, AttributeError):
        return None
```

### MCP Tool Level
```python
@mcp.tool()
async def get_weather_by_province(province: str) -> str:
    try:
        weather_data = await get_weather_data()
        # ... processing
        return json.dumps(result, ensure_ascii=False, indent=2)
    except Exception as e:
        return f"เกิดข้อผิดพลาดในการค้นหาข้อมูลจังหวัด: {str(e)}"
```

## Performance Considerations

### Caching Strategy
- **TTL**: 5 นาที (300 วินาที)
- **Scope**: ข้อมูลทั้งหมดจาก API
- **Invalidation**: Time-based automatic

### Memory Management
- Data models ใช้ `@dataclass` เพื่อประหยัด memory
- Cache ใช้ in-memory storage
- Async/await เพื่อไม่ block I/O operations

### Network Optimization
- Connection reuse ด้วย `httpx.AsyncClient`
- Timeout configuration (30 วินาที)
- User-Agent header สำหรับ identification

## Testing Strategy

### Unit Tests (`test_weather.py`)
- Data parsing functions
- Type conversion utilities
- Distance calculation
- Cache functionality

### Integration Tests (`test_run.py`)
- API connectivity
- End-to-end data flow
- Server functionality
- MCP protocol compliance

### Test Coverage
```bash
# รัน unit tests
pytest test_weather.py

# รัน integration tests  
python test_run.py

# รัน ทั้งหมด
pytest
```

## Deployment

### Development
```bash
# ติดตั้ง dependencies
uv pip install -e .

# รัน server
uv run tmd_weather_server.py
```

### Production Considerations
1. **Error Logging**: ใช้ structured logging
2. **Monitoring**: ติดตาม API response times
3. **Rate Limiting**: ระวัง API rate limits
4. **Health Checks**: ตรวจสอบการเชื่อมต่อ API

## Extension Points

### Adding New Tools
```python
@mcp.tool()
async def new_weather_tool(param: str) -> str:
    """Tool description"""
    try:
        # Implementation
        return result
    except Exception as e:
        return f"Error: {str(e)}"
```

### Adding New Resources
```python
# ใน list_resources()
Resource(
    uri="tmd://new-resource",
    name="New Resource",
    description="Description",
    mimeType="application/json"
)

# ใน read_resource()
elif uri == "tmd://new-resource":
    # Implementation
    return json.dumps(data, ensure_ascii=False)
```

### Custom Data Sources
1. สร้าง new API client class
2. Implement parser สำหรับ data format ใหม่
3. Update data models ตามต้องการ
4. เพิ่ม tools ใหม่

## Best Practices

### Code Style
- ใช้ type hints ทุกที่
- Async/await สำหรับ I/O operations
- Proper exception handling
- Clear docstrings

### API Design
- Consistent error messages
- JSON output format
- UTF-8 encoding support
- Reasonable timeouts

### MCP Compliance  
- ไม่ block stdio transport
- Fast response times
- Clear tool descriptions
- Proper schema definitions

## Troubleshooting

### Common Issues

1. **API Connection Failed**
   ```python
   # ตรวจสอบ network connectivity
   # ตรวจสอบ API endpoint
   # ดู HTTP status codes
   ```

2. **XML Parsing Error**
   ```python
   # ตรวจสอบ XML format
   # ดู parsing error messages
   # Test กับ sample XML
   ```

3. **MCP Transport Issues**
   ```python
   # ตรวจสอบ stdout/stderr
   # ดู Claude Desktop logs
   # ตรวจสอบ JSON-RPC messages
   ```

### Debug Mode
```python
# เปิด debug logging
import logging
logging.basicConfig(level=logging.DEBUG)
```
