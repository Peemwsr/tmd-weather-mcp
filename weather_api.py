import httpx
import asyncio
from typing import List, Optional
from weather_models import WeatherStationData, TMDWeatherParser


class TMDWeatherAPI:
    """Client สำหรับเชื่อมต่อกับ TMD Weather API"""
    
    def __init__(self, base_url: str = "https://data.tmd.go.th", uid: str = "api", ukey: str = "api12345"):
        self.base_url = base_url
        self.uid = uid
        self.ukey = ukey
        self._client = None
    
    async def _get_client(self) -> httpx.AsyncClient:
        """สร้าง HTTP client"""
        if self._client is None:
            self._client = httpx.AsyncClient(
                timeout=httpx.Timeout(30.0),
                headers={
                    "User-Agent": "TMD-Weather-MCP-Server/1.0",
                    "Accept": "application/xml"
                }
            )
        return self._client
    
    async def fetch_weather_data(self) -> List[WeatherStationData]:
        """ดึงข้อมูลสภาพอากาศทั้งหมด"""
        try:
            client = await self._get_client()
            url = f"{self.base_url}/api/WeatherToday/V2/"
            params = {
                "uid": self.uid,
                "ukey": self.ukey
            }
            
            response = await client.get(url, params=params)
            response.raise_for_status()
            
            # แปลง XML เป็นข้อมูลที่ใช้งานได้
            return TMDWeatherParser.parse_xml(response.text)
            
        except httpx.HTTPError as e:
            raise Exception(f"ไม่สามารถดึงข้อมูลจาก API ได้: {e}")
        except Exception as e:
            raise Exception(f"เกิดข้อผิดพลาดในการดึงข้อมูล: {e}")
    
    async def close(self):
        """ปิด connection"""
        if self._client:
            await self._client.aclose()
            self._client = None
    
    def __del__(self):
        """Cleanup เมื่อ object ถูกลบ"""
        if self._client:
            try:
                asyncio.create_task(self.close())
            except:
                pass


class WeatherDataCache:
    """Cache สำหรับเก็บข้อมูลสภาพอากาศ"""
    
    def __init__(self, cache_duration_seconds: int = 300):  # 5 นาที
        self.cache_duration = cache_duration_seconds
        self._data = None
        self._last_update = None
    
    def is_expired(self) -> bool:
        """ตรวจสอบว่า cache หมดอายุหรือไม่"""
        if self._last_update is None:
            return True
        
        import time
        return (time.time() - self._last_update) > self.cache_duration
    
    def get_data(self) -> Optional[List[WeatherStationData]]:
        """ดึงข้อมูลจาก cache"""
        if self.is_expired():
            return None
        return self._data
    
    def set_data(self, data: List[WeatherStationData]):
        """เก็บข้อมูลใน cache"""
        import time
        self._data = data
        self._last_update = time.time()
    
    def clear(self):
        """ล้าง cache"""
        self._data = None
        self._last_update = None
