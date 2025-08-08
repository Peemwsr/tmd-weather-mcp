# TMD Weather API Documentation

## API Endpoint
- **URL**: https://data.tmd.go.th/api/WeatherToday/V2/
- **Method**: GET
- **Format**: XML
- **Parameters**: 
  - `uid=api`
  - `ukey=api12345`

## Data Structure

### XML Schema

```xml
<WeatherToday Version="2.0">
  <Header>
    <Title>WeatherToday</Title>
    <Description>Today's Weather Observation</Description>
    <Uri>http://data.tmd.go.th/api/WeatherToday/V2/index.php</Uri>
    <LastBuildDate>2025-08-06 09:51:14</LastBuildDate>
    <CopyRight>Thai Meteorological Department:2017</CopyRight>
    <Generator>TMDData_API Services</Generator>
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
        <DifferentFromMaxTemperature Unit="celcius">-3.1</DifferentFromMaxTemperature>
        <MinTemperature Unit="celcius">24.8</MinTemperature>
        <DifferentFromMinTemperature Unit="celcius">-0.2</DifferentFromMinTemperature>
        <RelativeHumidity Unit="%">93</RelativeHumidity>
        <WindDirection Unit="degree">000</WindDirection>
        <WindSpeed Unit="km/h">0</WindSpeed>
        <Rainfall Unit="mm">12.60</Rainfall>
      </Observation>
    </Station>
  </Stations>
</WeatherToday>
```

## Field Descriptions

### Header Fields
| Field | Description | Type |
|-------|-------------|------|
| Title | ชื่อรายงาน | string |
| Description | คำอธิบายรายงาน | string |
| Uri | URL ของ API | string |
| LastBuildDate | วันเวลาที่อัปเดตล่าสุด | datetime |
| CopyRight | ลิขสิทธิ์ | string |
| Generator | ระบบที่สร้างข้อมูล | string |
| status | สถานะการตอบกลับ | string |

### Station Fields
| Field | Description | Type | Unit |
|-------|-------------|------|------|
| WmoStationNumber | รหัสสถานี WMO | string | - |
| StationNameThai | ชื่อสถานีภาษาไทย | string | - |
| StationNameEnglish | ชื่อสถานีภาษาอังกฤษ | string | - |
| Province | จังหวัด | string | - |
| Latitude | ละติจูด | float | decimal degree |
| Longitude | ลองจิจูด | float | decimal degree |

### Observation Fields
| Field | Description | Type | Unit |
|-------|-------------|------|------|
| DateTime | วันเวลาที่ตรวจวัด | datetime | YYYY-MM-DD HH:MM |
| MeanSeaLevelPressure | ความดันอากาศ | float | mb (millibar) |
| Temperature | อุณหภูมิปัจจุบัน | float | Celsius |
| MaxTemperature | อุณหภูมิสูงสุด | float | Celsius |
| DifferentFromMaxTemperature | ความแตกต่างจากอุณหภูมิสูงสุด | float | Celsius |
| MinTemperature | อุณหภูมิต่ำสุด | float | Celsius |
| DifferentFromMinTemperature | ความแตกต่างจากอุณหภูมิต่ำสุด | float | Celsius |
| RelativeHumidity | ความชื้นสัมพัทธ์ | integer | % |
| WindDirection | ทิศทางลม | integer | degree (0-360) |
| WindSpeed | ความเร็วลม | float | km/h |
| Rainfall | ปริมาณน้ำฝน | float | mm |

## Special Values

### Wind Direction
- `000` = ไม่มีลม (calm)
- `090` = ลมตะวันออก (East)
- `180` = ลมใต้ (South)
- `270` = ลมตะวันตก (West)
- `360/000` = ลมเหนือ (North)

### Missing Data
- ข้อมูลบางช่องอาจเป็นค่าว่างหากไม่มีการตรวจวัด
- ค่า `null` หรือ empty string แสดงว่าไม่มีข้อมูล

## Update Frequency
- ข้อมูลอัปเดตทุกชั่วโมง
- เวลาในข้อมูลเป็น local time (GMT+7)

## Coverage
- ครอบคลุมสถานีตรวจวัดอากาศทั่วประเทศไทย
- รวมทั้งสถานีหลักและสถานีย่อย
- พิกัดครอบคลุมจากเหนือสุดถึงใต้สุดของประเทศ

## Data Quality Notes
1. ข้อมูลผ่านการตรวจสอบคุณภาพจากกรมอุตุนิยมวิทยา
2. บางสถานีอาจมีข้อมูลไม่ครบถ้วนเนื่องจากการบำรุงรักษาอุปกรณ์
3. ค่าความดันอากาศปรับเป็นระดับน้ำทะเลเฉลี่ย (Mean Sea Level)
4. อุณหภูมิสูงสุด/ต่ำสุด อ้างอิงจากข้อมูล 24 ชั่วโมงก่อนหน้า

## Error Codes
| Status | Description |
|--------|-------------|
| 200 OK | สำเร็จ |
| 400 Bad Request | พารามิเตอร์ไม่ถูกต้อง |
| 500 Internal Server Error | ข้อผิดพลาดของเซิร์ฟเวอร์ |

## Example Usage

### cURL Request
```bash
curl "https://data.tmd.go.th/api/WeatherToday/V2/?uid=api&ukey=api12345"
```

### Python Request
```python
import requests

url = "https://data.tmd.go.th/api/WeatherToday/V2/"
params = {"uid": "api", "ukey": "api12345"}

response = requests.get(url, params=params)
if response.status_code == 200:
    xml_data = response.text
    print(xml_data)
```
