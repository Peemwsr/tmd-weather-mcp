import asyncio
import json
import sys
import os
from typing import Any, Dict, List, Optional
from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware
from mcp.server.fastmcp import FastMCP
from weather_api import TMDWeatherAPI, WeatherDataCache
from weather_models import WeatherStationData, calculate_distance

# สร้าง API client และ cache
api_client = TMDWeatherAPI()
data_cache = WeatherDataCache(cache_duration_seconds=300)  # 5 นาที

# Lifecycle management
@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup
    print("🌤️  Starting TMD Weather MCP Server...", file=sys.stderr)
    yield
    # Shutdown
    print("🔄 Shutting down TMD Weather MCP Server...", file=sys.stderr)
    await api_client.close()
    data_cache.clear()

# Create FastAPI app
app = FastAPI(
    title="TMD Weather MCP Server",
    description="Model Context Protocol Server for Thai Meteorological Department Weather API",
    version="1.0.0",
    lifespan=lifespan
)

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Configure appropriately for production
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# สร้าง MCP server instance
mcp = FastMCP("tmd-weather")

async def get_weather_data() -> List[WeatherStationData]:
    """ดึงข้อมูลสภาพอากาศ (ใช้ cache ถ้ามี)"""
    cached_data = data_cache.get_data()
    if cached_data is not None:
        return cached_data
    
    # ดึงข้อมูลใหม่จาก API
    fresh_data = await api_client.fetch_weather_data()
    data_cache.set_data(fresh_data)
    return fresh_data

def format_station_info(station_data: WeatherStationData) -> Dict[str, Any]:
    """จัดรูปแบบข้อมูลสถานี"""
    station = station_data.station
    obs = station_data.observation
    
    return {
        "station_info": {
            "wmo_number": station.wmo_station_number,
            "name_thai": station.station_name_thai,
            "name_english": station.station_name_english,
            "province": station.province,
            "coordinates": {
                "latitude": station.latitude,
                "longitude": station.longitude
            }
        },
        "weather_data": {
            "observation_time": obs.datetime.strftime("%Y-%m-%d %H:%M"),
            "temperature": {
                "current": obs.temperature,
                "max": obs.max_temperature,
                "min": obs.min_temperature,
                "difference_from_max": obs.different_from_max_temperature,
                "difference_from_min": obs.different_from_min_temperature,
                "unit": "Celsius"
            },
            "pressure": {
                "mean_sea_level": obs.mean_sea_level_pressure,
                "unit": "mb"
            },
            "humidity": {
                "relative": obs.relative_humidity,
                "unit": "%"
            },
            "wind": {
                "direction": obs.wind_direction,
                "speed": obs.wind_speed,
                "direction_unit": "degree",
                "speed_unit": "km/h"
            },
            "rainfall": {
                "amount": obs.rainfall,
                "unit": "mm"
            }
        }
    }

# =============================================================================
# MCP TOOLS
# =============================================================================

@mcp.tool()
async def get_all_stations() -> str:
    """
    ดึงรายชื่อสถานีตรวจวัดอากาศทั้งหมดพร้อมพิกัด
    
    Returns:
        str: รายชื่อสถานีทั้งหมดในรูปแบบ JSON
    """
    try:
        weather_data = await get_weather_data()
        stations = []
        
        for station_data in weather_data:
            station = station_data.station
            stations.append({
                "wmo_number": station.wmo_station_number,
                "name_thai": station.station_name_thai,
                "name_english": station.station_name_english,
                "province": station.province,
                "latitude": station.latitude,
                "longitude": station.longitude
            })
        
        return json.dumps({
            "total_stations": len(stations),
            "stations": stations
        }, ensure_ascii=False, indent=2)
        
    except Exception as e:
        return f"เกิดข้อผิดพลาดในการดึงข้อมูลสถานี: {str(e)}"

@mcp.tool()
async def get_weather_by_province(province: str) -> str:
    """
    ค้นหาข้อมูลสภาพอากาศตามจังหวัด
    
    Args:
        province: ชื่อจังหวัด (เช่น "กรุงเทพมหานคร", "เชียงใหม่")
    
    Returns:
        str: ข้อมูลสภาพอากาศในจังหวัดที่ระบุ
    """
    try:
        weather_data = await get_weather_data()
        province_data = []
        
        for station_data in weather_data:
            if province.lower() in station_data.station.province.lower():
                province_data.append(format_station_info(station_data))
        
        if not province_data:
            return f"ไม่พบข้อมูลสำหรับจังหวัด '{province}'"
        
        return json.dumps({
            "province": province,
            "stations_found": len(province_data),
            "weather_data": province_data
        }, ensure_ascii=False, indent=2)
        
    except Exception as e:
        return f"เกิดข้อผิดพลาดในการค้นหาข้อมูลจังหวัด: {str(e)}"

@mcp.tool()
async def get_weather_by_station(station_name: str) -> str:
    """
    ค้นหาข้อมูลสภาพอากาศตามชื่อสถานีหรือรหัสสถานี
    
    Args:
        station_name: ชื่อสถานี (ภาษาไทยหรืออังกฤษ) หรือรหัส WMO
    
    Returns:
        str: ข้อมูลสภาพอากาศของสถานีที่ระบุ
    """
    try:
        weather_data = await get_weather_data()
        found_stations = []
        
        search_term = station_name.lower()
        
        for station_data in weather_data:
            station = station_data.station
            if (search_term in station.station_name_thai.lower() or
                search_term in station.station_name_english.lower() or
                search_term in station.wmo_station_number.lower()):
                found_stations.append(format_station_info(station_data))
        
        if not found_stations:
            return f"ไม่พบสถานีที่มีชื่อหรือรหัส '{station_name}'"
        
        return json.dumps({
            "search_term": station_name,
            "stations_found": len(found_stations),
            "weather_data": found_stations
        }, ensure_ascii=False, indent=2)
        
    except Exception as e:
        return f"เกิดข้อผิดพลาดในการค้นหาสถานี: {str(e)}"

@mcp.tool()
async def get_stations_near_location(latitude: float, longitude: float, radius_km: float = 50.0) -> str:
    """
    ค้นหาสถานีตรวจวัดในรัศมีที่กำหนดจากพิกัดที่ระบุ
    
    Args:
        latitude: ละติจูด
        longitude: ลองจิจูด  
        radius_km: รัศมีการค้นหาในกิโลเมตร (ค่าเริ่มต้น 50 กม.)
    
    Returns:
        str: รายการสถานีใกล้เคียงพร้อมระยะทาง
    """
    try:
        weather_data = await get_weather_data()
        nearby_stations = []
        
        for station_data in weather_data:
            station = station_data.station
            distance = calculate_distance(
                latitude, longitude,
                station.latitude, station.longitude
            )
            
            if distance <= radius_km:
                station_info = format_station_info(station_data)
                station_info["distance_km"] = round(distance, 2)
                nearby_stations.append(station_info)
        
        # เรียงตามระยะทาง
        nearby_stations.sort(key=lambda x: x["distance_km"])
        
        return json.dumps({
            "search_location": {
                "latitude": latitude,
                "longitude": longitude
            },
            "search_radius_km": radius_km,
            "stations_found": len(nearby_stations),
            "nearby_stations": nearby_stations
        }, ensure_ascii=False, indent=2)
        
    except Exception as e:
        return f"เกิดข้อผิดพลาดในการค้นหาสถานีใกล้เคียง: {str(e)}"

@mcp.tool()
async def get_weather_summary() -> str:
    """
    สรุปสภาพอากาศทั่วประเทศ
    
    Returns:
        str: สรุปข้อมูลสภาพอากาศทั่วประเทศ
    """
    try:
        weather_data = await get_weather_data()
        
        if not weather_data:
            return "ไม่มีข้อมูลสภาพอากาศ"
        
        # รวบรวมสถิติ
        temperatures = [d.observation.temperature for d in weather_data if d.observation.temperature is not None]
        humidity_values = [d.observation.relative_humidity for d in weather_data if d.observation.relative_humidity is not None]
        rainfall_values = [d.observation.rainfall for d in weather_data if d.observation.rainfall is not None and d.observation.rainfall > 0]
        
        # จังหวัดที่มีข้อมูล
        provinces = list(set(d.station.province for d in weather_data))
        
        summary = {
            "data_summary": {
                "total_stations": len(weather_data),
                "provinces_covered": len(provinces),
                "observation_time": weather_data[0].observation.datetime.strftime("%Y-%m-%d %H:%M") if weather_data else None
            },
            "temperature_summary": {
                "average": round(sum(temperatures) / len(temperatures), 1) if temperatures else None,
                "highest": max(temperatures) if temperatures else None,
                "lowest": min(temperatures) if temperatures else None,
                "stations_with_data": len(temperatures)
            },
            "humidity_summary": {
                "average": round(sum(humidity_values) / len(humidity_values), 1) if humidity_values else None,
                "highest": max(humidity_values) if humidity_values else None,
                "lowest": min(humidity_values) if humidity_values else None
            },
            "rainfall_summary": {
                "stations_with_rain": len(rainfall_values),
                "total_rainfall": round(sum(rainfall_values), 2) if rainfall_values else 0,
                "max_rainfall": max(rainfall_values) if rainfall_values else 0
            },
            "provinces": sorted(provinces)
        }
        
        return json.dumps(summary, ensure_ascii=False, indent=2)
        
    except Exception as e:
        return f"เกิดข้อผิดพลาดในการสรุปข้อมูล: {str(e)}"

# =============================================================================
# FastAPI ROUTES
# =============================================================================

@app.get("/health")
async def health_check():
    """Health check endpoint"""
    try:
        # Test API connection
        weather_data = await get_weather_data()
        stations_count = len(weather_data) if weather_data else 0
        
        return JSONResponse({
            "status": "healthy",
            "service": "TMD Weather MCP Server",
            "version": "1.0.0",
            "stations_available": stations_count,
            "cache_status": "active" if not data_cache.is_expired() else "expired"
        })
    except Exception as e:
        raise HTTPException(status_code=503, detail=f"Service unhealthy: {str(e)}")

@app.get("/")
async def root():
    """Root endpoint redirect to docs"""
    return {"message": "TMD Weather MCP Server", "docs": "/docs", "health": "/health"}

# Mount MCP endpoints
@app.get("/mcp/tools")
async def list_tools():
    """List available MCP tools"""
    tools = [
        {"name": "get_all_stations", "description": "ดึงรายชื่อสถานีตรวจวัดอากาศทั้งหมด"},
        {"name": "get_weather_by_province", "description": "ค้นหาข้อมูลสภาพอากาศตามจังหวัด"},
        {"name": "get_weather_by_station", "description": "ค้นหาตามชื่อสถานีหรือรหัสสถานี"},
        {"name": "get_stations_near_location", "description": "หาสถานีใกล้เคียงจากพิกัด"},
        {"name": "get_weather_summary", "description": "สรุปสภาพอากาศทั่วประเทศ"}
    ]
    return {"tools": tools}

# =============================================================================
# MAIN ENTRY POINT
# =============================================================================

if __name__ == "__main__":
    import uvicorn
    
    # Get configuration from environment
    host = os.getenv("HOST", "127.0.0.1")
    port = int(os.getenv("PORT", "8000"))
    transport = os.getenv("MCP_TRANSPORT", "stdio")
    
    if transport == "http":
        # Run HTTP server
        uvicorn.run(
            app,
            host=host,
            port=port,
            log_level="info",
            access_log=True
        )
    else:
        # Run MCP stdio server
        try:
            mcp.run(transport='stdio')
        except KeyboardInterrupt:
            print("\nกำลังปิดเซิร์ฟเวอร์...", file=sys.stderr)
        finally:
            asyncio.run(api_client.close())
            print("ปิดเซิร์ฟเวอร์เรียบร้อย", file=sys.stderr)
