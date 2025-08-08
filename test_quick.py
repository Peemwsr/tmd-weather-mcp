# Quick Test Script สำหรับ TMD Weather MCP Server

import sys
import asyncio
from pathlib import Path

# Add current directory to path
current_dir = Path(__file__).parent
sys.path.insert(0, str(current_dir))

async def test_imports():
    """ทดสอบการ import modules"""
    print("🧪 ทดสอบการ import modules...")
    
    try:
        from mcp.server.fastmcp import FastMCP
        print("✅ FastMCP imported successfully")
    except Exception as e:
        print(f"❌ FastMCP import failed: {e}")
        return False
    
    try:
        import httpx
        print("✅ httpx imported successfully")
    except Exception as e:
        print(f"❌ httpx import failed: {e}")
        return False
    
    try:
        from weather_models import TMDWeatherParser, WeatherStation, calculate_distance
        print("✅ weather_models imported successfully")
    except Exception as e:
        print(f"❌ weather_models import failed: {e}")
        return False
    
    try:
        from weather_api import TMDWeatherAPI, WeatherDataCache
        print("✅ weather_api imported successfully")
    except Exception as e:
        print(f"❌ weather_api import failed: {e}")
        return False
    
    return True

async def test_api_connection():
    """ทดสอบการเชื่อมต่อ API"""
    print("\n🌐 ทดสอบการเชื่อมต่อ TMD API...")
    
    try:
        from weather_api import TMDWeatherAPI
        
        api = TMDWeatherAPI()
        data = await api.fetch_weather_data()
        await api.close()
        
        if data:
            print(f"✅ เชื่อมต่อ API สำเร็จ! ได้รับข้อมูล {len(data)} สถานี")
            
            # แสดงตัวอย่างข้อมูล
            sample = data[0]
            print(f"📍 ตัวอย่าง: {sample.station.station_name_thai}")
            print(f"🌡️  อุณหภูมิ: {sample.observation.temperature}°C")
            print(f"💧 ความชื้น: {sample.observation.relative_humidity}%")
            return True
        else:
            print("❌ ไม่ได้รับข้อมูลจาก API")
            return False
            
    except Exception as e:
        print(f"❌ การเชื่อมต่อ API ล้มเหลว: {e}")
        return False

async def test_server_creation():
    """ทดสอบการสร้าง MCP server"""
    print("\n🚀 ทดสอบการสร้าง MCP Server...")
    
    try:
        from mcp.server.fastmcp import FastMCP
        
        # สร้าง server instance
        mcp = FastMCP("test-tmd-weather")
        print("✅ สร้าง FastMCP server สำเร็จ")
        
        # ทดสอบการลงทะเบียน tool
        @mcp.tool()
        async def test_tool() -> str:
            """Tool ทดสอบ"""
            return "Test successful!"
        
        print("✅ ลงทะเบียน tool สำเร็จ")
        return True
        
    except Exception as e:
        print(f"❌ การสร้าง server ล้มเหลว: {e}")
        return False

def test_xml_parsing():
    """ทดสอบการแปลง XML"""
    print("\n📄 ทดสอบการแปลง XML...")
    
    sample_xml = '''<?xml version="1.0" encoding="UTF-8"?>
    <WeatherToday Version="2.0">
        <Header>
            <Title>WeatherToday</Title>
            <status>200 OK</status>
        </Header>
        <Stations>
            <Station>
                <WmoStationNumber>48300</WmoStationNumber>
                <StationNameThai>ทดสอบ</StationNameThai>
                <StationNameEnglish>TEST</StationNameEnglish>
                <Province>ทดสอบ</Province>
                <Latitude Unit="decimal degree">13.7563</Latitude>
                <Longitude Unit="decimal degree">100.5018</Longitude>
                <Observation type="ObservationToday">
                    <DateTime>2025-08-06 07:00</DateTime>
                    <Temperature Unit="celcius">25.9</Temperature>
                    <RelativeHumidity Unit="%">80</RelativeHumidity>
                </Observation>
            </Station>
        </Stations>
    </WeatherToday>'''
    
    try:
        from weather_models import TMDWeatherParser
        
        results = TMDWeatherParser.parse_xml(sample_xml)
        print(f"✅ แปลง XML สำเร็จ! ได้ข้อมูล {len(results)} สถานี")
        
        if results:
            station_data = results[0]
            print(f"📍 สถานี: {station_data.station.station_name_thai}")
            print(f"🗺️  พิกัด: {station_data.station.latitude}, {station_data.station.longitude}")
        
        return True
        
    except Exception as e:
        print(f"❌ แปลง XML ล้มเหลว: {e}")
        return False

async def main():
    """ฟังก์ชันหลักสำหรับการทดสอบ"""
    print("🌤️  TMD Weather MCP Server - Quick Test")
    print("=" * 50)
    
    # ทดสอบขั้นตอนต่างๆ
    tests_passed = 0
    total_tests = 4
    
    # Test 1: Imports
    if await test_imports():
        tests_passed += 1
    
    # Test 2: XML Parsing
    if test_xml_parsing():
        tests_passed += 1
    
    # Test 3: Server Creation
    if await test_server_creation():
        tests_passed += 1
    
    # Test 4: API Connection
    if await test_api_connection():
        tests_passed += 1
    
    # สรุปผล
    print("\n" + "=" * 50)
    print(f"📊 สรุปผลการทดสอบ: {tests_passed}/{total_tests} ผ่าน")
    
    if tests_passed == total_tests:
        print("🎉 การทดสอบผ่านทั้งหมด! Server พร้อมใช้งาน")
        print("\n🎯 ขั้นตอนถัดไป:")
        print("1. คัดลอก claude_desktop_config_fixed.json ไปยัง Claude Desktop")
        print("2. Restart Claude Desktop")
        print("3. หา hammer icon 🔨 และทดสอบคำสั่ง")
        print("4. ลองพิมพ์: 'แสดงสถานีตรวจวัดอากาศ'")
        
    else:
        print("⚠️  การทดสอบบางส่วนไม่ผ่าน")
        print("\n🔧 แนะนำการแก้ไข:")
        print("1. รัน: python quick_setup.py")
        print("2. ตรวจสอบการเชื่อมต่อ internet")
        print("3. ติดตั้ง dependencies ที่ขาดหายไป")

if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        print("\n👋 ยกเลิกการทดสอบ")
    except Exception as e:
        print(f"\n❌ เกิดข้อผิดพลาด: {e}")
    finally:
        print("\nกด Enter เพื่อออก...")
        try:
            input()
        except:
            pass
