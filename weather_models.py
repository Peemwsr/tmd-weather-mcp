from typing import Any, Dict, List, Optional
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from datetime import datetime


@dataclass
class WeatherStation:
    """ข้อมูลสถานีตรวจวัดอากาศ"""
    wmo_station_number: str
    station_name_thai: str
    station_name_english: str
    province: str
    latitude: float
    longitude: float


@dataclass
class WeatherObservation:
    """ข้อมูลการตรวจวัดสภาพอากาศ"""
    datetime: datetime
    mean_sea_level_pressure: Optional[float]
    temperature: Optional[float]
    max_temperature: Optional[float]
    different_from_max_temperature: Optional[float]
    min_temperature: Optional[float]
    different_from_min_temperature: Optional[float]
    relative_humidity: Optional[int]
    wind_direction: Optional[int]
    wind_speed: Optional[float]
    rainfall: Optional[float]


@dataclass
class WeatherStationData:
    """ข้อมูลสถานีพร้อมการตรวจวัด"""
    station: WeatherStation
    observation: WeatherObservation


class TMDWeatherParser:
    """Parser สำหรับข้อมูล XML จาก TMD API"""
    
    @staticmethod
    def safe_float(value: str) -> Optional[float]:
        """แปลงค่าเป็น float อย่างปลอดภัย"""
        try:
            return float(value) if value and value.strip() else None
        except (ValueError, AttributeError):
            return None
    
    @staticmethod
    def safe_int(value: str) -> Optional[int]:
        """แปลงค่าเป็น int อย่างปลอดภัย"""
        try:
            return int(float(value)) if value and value.strip() else None
        except (ValueError, AttributeError):
            return None
    
    @staticmethod
    def parse_datetime(dt_str: str) -> datetime:
        """แปลงเวลาจากรูปแบบ YYYY-MM-DD HH:MM"""
        try:
            return datetime.strptime(dt_str, "%Y-%m-%d %H:%M")
        except ValueError:
            return datetime.now()
    
    @classmethod
    def parse_xml(cls, xml_content: str) -> List[WeatherStationData]:
        """แปลง XML เป็นข้อมูลสถานีและการตรวจวัด"""
        try:
            root = ET.fromstring(xml_content)
            stations_data = []
            
            # ดึงข้อมูลสถานีทั้งหมด
            stations = root.find('Stations')
            if stations is None:
                return []
            
            for station_elem in stations.findall('Station'):
                # ข้อมูลสถานี
                station = cls._parse_station(station_elem)
                if not station:
                    continue
                
                # ข้อมูลการตรวจวัด
                observation = cls._parse_observation(station_elem)
                if not observation:
                    continue
                
                stations_data.append(WeatherStationData(station, observation))
            
            return stations_data
            
        except ET.ParseError as e:
            raise ValueError(f"ไม่สามารถแปลง XML ได้: {e}")
        except Exception as e:
            raise ValueError(f"เกิดข้อผิดพลาดในการแปลงข้อมูล: {e}")
    
    @classmethod
    def _parse_station(cls, station_elem) -> Optional[WeatherStation]:
        """แปลงข้อมูลสถานี"""
        try:
            wmo = station_elem.find('WmoStationNumber')
            name_thai = station_elem.find('StationNameThai')
            name_english = station_elem.find('StationNameEnglish')
            province = station_elem.find('Province')
            latitude = station_elem.find('Latitude')
            longitude = station_elem.find('Longitude')
            
            if None in [wmo, name_thai, name_english, province, latitude, longitude]:
                return None
            
            return WeatherStation(
                wmo_station_number=wmo.text.strip(),
                station_name_thai=name_thai.text.strip(),
                station_name_english=name_english.text.strip(),
                province=province.text.strip(),
                latitude=cls.safe_float(latitude.text) or 0.0,
                longitude=cls.safe_float(longitude.text) or 0.0
            )
        except Exception:
            return None
    
    @classmethod
    def _parse_observation(cls, station_elem) -> Optional[WeatherObservation]:
        """แปลงข้อมูลการตรวจวัด"""
        try:
            obs_elem = station_elem.find('Observation')
            if obs_elem is None:
                return None
            
            datetime_elem = obs_elem.find('DateTime')
            if datetime_elem is None:
                return None
            
            return WeatherObservation(
                datetime=cls.parse_datetime(datetime_elem.text.strip()),
                mean_sea_level_pressure=cls.safe_float(cls._get_element_text(obs_elem, 'MeanSeaLevelPressure')),
                temperature=cls.safe_float(cls._get_element_text(obs_elem, 'Temperature')),
                max_temperature=cls.safe_float(cls._get_element_text(obs_elem, 'MaxTemperature')),
                different_from_max_temperature=cls.safe_float(cls._get_element_text(obs_elem, 'DifferentFromMaxTemperature')),
                min_temperature=cls.safe_float(cls._get_element_text(obs_elem, 'MinTemperature')),
                different_from_min_temperature=cls.safe_float(cls._get_element_text(obs_elem, 'DifferentFromMinTemperature')),
                relative_humidity=cls.safe_int(cls._get_element_text(obs_elem, 'RelativeHumidity')),
                wind_direction=cls.safe_int(cls._get_element_text(obs_elem, 'WindDirection')),
                wind_speed=cls.safe_float(cls._get_element_text(obs_elem, 'WindSpeed')),
                rainfall=cls.safe_float(cls._get_element_text(obs_elem, 'Rainfall'))
            )
        except Exception:
            return None
    
    @staticmethod
    def _get_element_text(parent, tag_name: str) -> str:
        """ดึงค่าจาก XML element อย่างปลอดภัย"""
        elem = parent.find(tag_name)
        return elem.text if elem is not None and elem.text else ""


def calculate_distance(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """คำนวณระยะทางระหว่างสองจุดในกิโลเมตร (Haversine formula)"""
    import math
    
    R = 6371  # รัศมีของโลกในกิโลเมตร
    
    # แปลงองศาเป็น radians
    lat1_rad = math.radians(lat1)
    lon1_rad = math.radians(lon1)
    lat2_rad = math.radians(lat2)
    lon2_rad = math.radians(lon2)
    
    # คำนวณความแตกต่าง
    dlat = lat2_rad - lat1_rad
    dlon = lon2_rad - lon1_rad
    
    # Haversine formula
    a = math.sin(dlat/2)**2 + math.cos(lat1_rad) * math.cos(lat2_rad) * math.sin(dlon/2)**2
    c = 2 * math.asin(math.sqrt(a))
    
    return R * c
