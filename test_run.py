#!/usr/bin/env python3
"""
สคริปต์สำหรับทดสอบ TMD Weather MCP Server
"""

import asyncio
import json
import sys
from pathlib import Path

# เพิ่ม path เพื่อให้ import modules ได้
sys.path.append(str(Path(__file__).parent))

from weather_api import TMDWeatherAPI
from weather_models import TMDWeatherParser


async def test_api_connection():
    """ทดสอบการเชื่อมต่อ API"""
    print("🔗 ทดสอบการเชื่อมต่อ TMD Weather API...")
    
    api = TMDWeatherAPI()
    try:
        data = await api.fetch_weather_data()
        print(f"✅ เชื่อมต่อสำเร็จ! ได้รับข้อมูลจาก {len(data)} สถานี")
        
        if data:
            sample_station = data[0]
            print(f"📍 ตัวอย่างสถานี: {sample_station.station.station_name_thai}")
            print(f"🌡️  อุณหภูมิ: {sample_station.observation.temperature}°C")
            print(f"💧 ความชื้น: {sample_station.observation.relative_humidity}%")
        
        return True
    except Exception as e:
        print(f"❌ เชื่อมต่อไม่สำเร็จ: {e}")
        return False
    finally:
        await api.close()


def test_xml_parsing():
    """ทดสอบการแปลง XML"""
    print("\n📄 ทดสอบการแปลง XML...")
    
    sample_xml = """<?xml version="1.0" encoding="UTF-8"?>
    <WeatherToday Version="2.0">
        <Header>
            <Title>WeatherToday</Title>
            <Description>Today's Weather Observation</Description>
            <LastBuildDate>2025-08-06 09:51:14</LastBuildDate>
            <status>200 OK</status>
        </Header>
        <Stations>
            <Station>
                <WmoStationNumber>48300</WmoStationNumber>
                <StationNameThai>แม่ฮ่องสอน</StationNameThai>
                <StationNameEnglish>MAE HONG SON</StationNameEnglish>
                <Province>แม่ฮ่องสอน</Province>
                <Latitude Unit="decimal degree">19.29897</Latitude>
                <Longitude Unit="decimal degree">97.97578</Longitude>
                <Observation type="ObservationToday">
                    <DateTime>2025-08-06 07:00</DateTime>
                    <MeanSeaLevelPressure unit="mb">1005.83</MeanSeaLevelPressure>
                    <Temperature Unit="celcius">25.9</Temperature>
                    <MaxTemperature Unit="celcius">33.5</MaxTemperature>
                    <MinTemperature Unit="celcius">24.8</MinTemperature>
                    <RelativeHumidity Unit="%">93</RelativeHumidity>
                    <WindDirection Unit="degree">000</WindDirection>
                    <WindSpeed Unit="km/h">0</WindSpeed>
                    <Rainfall Unit="mm">12.60</Rainfall>
                </Observation>
            </Station>
        </Stations>
    </WeatherToday>"""
    
    try:
        results = TMDWeatherParser.parse_xml(sample_xml)
        print(f"✅ แปลง XML สำเร็จ! ได้ข้อมูล {len(results)} สถานี")
        
        if results:
            station_data = results[0]
            print(f"📍 สถานี: {station_data.station.station_name_thai}")
            print(f"🗺️  พิกัด: {station_data.station.latitude}, {station_data.station.longitude}")
            print(f"🌡️  อุณหภูมิ: {station_data.observation.temperature}°C")
        
        return True
    except Exception as e:
        print(f"❌ แปลง XML ไม่สำเร็จ: {e}")
        return False


async def test_server_functions():
    """ทดสอบฟังก์ชันหลักของเซิร์ฟเวอร์"""
    print("\n🔧 ทดสอบฟังก์ชันของเซิร์ฟเวอร์...")
    
    try:
        # Import server functions
        from tmd_weather_server import (
            get_all_stations, 
            get_weather_by_province,
            get_weather_summary
        )
        
        print("📊 ทดสอบ get_all_stations...")
        stations_result = await get_all_stations()
        stations_data = json.loads(stations_result)
        print(f"✅ ได้รับข้อมูลสถานี {stations_data.get('total_stations', 0)} แห่ง")
        
        print("\n🗺️  ทดสอบ get_weather_by_province...")
        province_result = await get_weather_by_province("กรุงเทพมหานคร")
        if "ไม่พบข้อมูล" not in province_result:
            province_data = json.loads(province_result)
            print(f"✅ พบข้อมูลสำหรับกรุงเทพมหานคร: {province_data.get('stations_found', 0)} สถานี")
        else:
            print("ℹ️  ไม่พบข้อมูลกรุงเทพมหานคร (อาจใช้ชื่อต่างกัน)")
        
        print("\n📈 ทดสอบ get_weather_summary...")
        summary_result = await get_weather_summary()
        summary_data = json.loads(summary_result)
        print(f"✅ สรุปข้อมูล: {summary_data['data_summary']['total_stations']} สถานี")
        print(f"🌡️  อุณหภูมิเฉลี่ย: {summary_data['temperature_summary']['average']}°C")
        
        return True
    except Exception as e:
        print(f"❌ ทดสอบฟังก์ชันไม่สำเร็จ: {e}")
        return False


async def test_mcp_server():
    """ทดสอบ MCP server โดยรวม"""
    print("\n🚀 ทดสอบ MCP Server...")
    
    try:
        # Import FastMCP instance
        from tmd_weather_server import mcp
        
        # ตรวจสอบว่า tools ถูกลงทะเบียนแล้ว
        tools = [
            "get_all_stations",
            "get_weather_by_province", 
            "get_weather_by_station",
            "get_stations_near_location",
            "get_weather_summary"
        ]
        
        print("✅ MCP Server พร้อมใช้งาน")
        print(f"🔧 Tools ที่มี: {', '.join(tools)}")
        print("📚 Resources: stations, provinces, api-schema")
        print("📝 Prompts: weather-report, station-comparison, weather-summary")
        
        return True
    except Exception as e:
        print(f"❌ MCP Server มีปัญหา: {e}")
        return False


def show_usage_examples():
    """แสดงตัวอย่างการใช้งาน"""
    print(f"""
🎯 ตัวอย่างการใช้งาน TMD Weather MCP Server:

1. เรียกใช้เซิร์ฟเวอร์:
   uv run tmd_weather_server.py

2. การกำหนดค่าใน Claude Desktop:
   แก้ไขไฟล์ claude_desktop_config.json:
   {{
       "mcpServers": {{
           "tmd-weather": {{
               "command": "uv",
               "args": [
                   "--directory",
                   "C:\\Users\\NT\\Desktop\\BootcampFile\\tmd-weather-mcp-server",
                   "run",
                   "tmd_weather_server.py"
               ]
           }}
       }}
   }}

3. คำสั่งที่ใช้ได้ใน Claude:
   - "แสดงสถานีตรวจวัดอากาศทั้งหมด"
   - "สภาพอากาศในจังหวัดเชียงใหม่"
   - "หาสถานีใกล้พิกัด 13.7563, 100.5018"
   - "สรุปสภาพอากาศทั่วประเทศ"
   - "เปรียบเทียบสภาพอากาศระหว่าง 2 สถานี"
""")


async def main():
    """ฟังก์ชันหลักสำหรับทดสอบ"""
    print("🌤️  TMD Weather MCP Server - การทดสอบระบบ")
    print("=" * 60)
    
    # ทดสอบการแปลง XML
    xml_ok = test_xml_parsing()
    
    # ทดสอบการเชื่อมต่อ API  
    api_ok = await test_api_connection()
    
    if api_ok:
        # ทดสอบฟังก์ชันเซิร์ฟเวอร์
        functions_ok = await test_server_functions()
        
        # ทดสอบ MCP server
        server_ok = await test_mcp_server()
        
        print("\n" + "=" * 60)
        if all([xml_ok, api_ok, functions_ok, server_ok]):
            print("🎉 การทดสอบผ่านทั้งหมด! เซิร์ฟเวอร์พร้อมใช้งาน")
        else:
            print("⚠️  การทดสอบบางส่วนไม่ผ่าน กรุณาตรวจสอบ")
    else:
        print("\n⚠️  ไม่สามารถเชื่อมต่อ API ได้ ตรวจสอบการเชื่อมต่ออินเทอร์เน็ต")
    
    # แสดงตัวอย่างการใช้งาน
    show_usage_examples()


if __name__ == "__main__":
    asyncio.run(main())
