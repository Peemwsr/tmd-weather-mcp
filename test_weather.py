import pytest
import asyncio
from weather_models import TMDWeatherParser, WeatherStation, WeatherObservation


class TestTMDWeatherParser:
    """Test cases สำหรับ TMDWeatherParser"""
    
    def test_safe_float(self):
        """ทดสอบการแปลง string เป็น float"""
        assert TMDWeatherParser.safe_float("25.5") == 25.5
        assert TMDWeatherParser.safe_float("") is None
        assert TMDWeatherParser.safe_float("invalid") is None
        assert TMDWeatherParser.safe_float("0") == 0.0
    
    def test_safe_int(self):
        """ทดสอบการแปลง string เป็น int"""
        assert TMDWeatherParser.safe_int("25") == 25
        assert TMDWeatherParser.safe_int("25.7") == 25
        assert TMDWeatherParser.safe_int("") is None
        assert TMDWeatherParser.safe_int("invalid") is None
    
    def test_parse_datetime(self):
        """ทดสอบการแปลงวันเวลา"""
        dt = TMDWeatherParser.parse_datetime("2025-08-06 07:00")
        assert dt.year == 2025
        assert dt.month == 8
        assert dt.day == 6
        assert dt.hour == 7
        assert dt.minute == 0
    
    def test_parse_xml(self):
        """ทดสอบการแปลง XML"""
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
        
        results = TMDWeatherParser.parse_xml(sample_xml)
        
        assert len(results) == 1
        station_data = results[0]
        
        # ตรวจสอบข้อมูลสถานี
        assert station_data.station.wmo_station_number == "48300"
        assert station_data.station.station_name_thai == "แม่ฮ่องสอน"
        assert station_data.station.station_name_english == "MAE HONG SON"
        assert station_data.station.province == "แม่ฮ่องสอน"
        assert station_data.station.latitude == 19.29897
        assert station_data.station.longitude == 97.97578
        
        # ตรวจสอบข้อมูลการตรวจวัด
        obs = station_data.observation
        assert obs.temperature == 25.9
        assert obs.max_temperature == 33.5
        assert obs.min_temperature == 24.8
        assert obs.relative_humidity == 93
        assert obs.wind_direction == 0
        assert obs.wind_speed == 0
        assert obs.rainfall == 12.60
        assert obs.mean_sea_level_pressure == 1005.83


@pytest.mark.asyncio
async def test_weather_api_initialization():
    """ทดสอบการสร้าง TMDWeatherAPI"""
    from weather_api import TMDWeatherAPI
    
    api = TMDWeatherAPI()
    assert api.base_url == "https://data.tmd.go.th"
    assert api.uid == "api"
    assert api.ukey == "api12345"
    
    # ทดสอบ custom parameters
    custom_api = TMDWeatherAPI(
        base_url="https://custom.api.com",
        uid="custom_uid", 
        ukey="custom_key"
    )
    assert custom_api.base_url == "https://custom.api.com"
    assert custom_api.uid == "custom_uid"
    assert custom_api.ukey == "custom_key"


def test_distance_calculation():
    """ทดสอบการคำนวณระยะทาง"""
    from weather_models import calculate_distance
    
    # ทดสอบระยะทางระหว่างกรุงเทพกับเชียงใหม่ (ประมาณ 600+ กม.)
    bangkok_lat, bangkok_lon = 13.7563, 100.5018
    chiangmai_lat, chiangmai_lon = 18.7883, 98.9853
    
    distance = calculate_distance(bangkok_lat, bangkok_lon, chiangmai_lat, chiangmai_lon)
    
    # ระยะทางจริงประมาณ 600+ กม.
    assert 600 < distance < 700
    
    # ทดสอบจุดเดียวกัน (ระยะทางควรเป็น 0)
    same_point_distance = calculate_distance(bangkok_lat, bangkok_lon, bangkok_lat, bangkok_lon)
    assert same_point_distance < 0.001  # ใกล้เคียง 0


def test_weather_data_cache():
    """ทดสอบ WeatherDataCache"""
    from weather_api import WeatherDataCache
    
    cache = WeatherDataCache(cache_duration_seconds=1)  # 1 วินาที
    
    # ตอนแรกควรไม่มีข้อมูล
    assert cache.get_data() is None
    assert cache.is_expired() is True
    
    # เพิ่มข้อมูล
    test_data = [WeatherStation("48300", "test", "TEST", "test", 0.0, 0.0)]
    cache.set_data(test_data)
    
    # ควรมีข้อมูล
    assert cache.get_data() is not None
    assert cache.is_expired() is False
    
    # รอให้หมดอายุ
    import time
    time.sleep(1.1)
    assert cache.is_expired() is True
    assert cache.get_data() is None
    
    # ทดสอบการล้าง cache
    cache.set_data(test_data)
    cache.clear()
    assert cache.get_data() is None


if __name__ == "__main__":
    pytest.main([__file__])
