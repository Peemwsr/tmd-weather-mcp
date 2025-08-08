#!/usr/bin/env python3
"""
Setup script สำหรับติดตั้ง dependencies แบบง่าย
ไม่ต้องพึ่งพา package installation
"""

import subprocess
import sys
import os
from pathlib import Path

def run_command(cmd, cwd=None):
    """รันคำสั่งและแสดงผล"""
    try:
        result = subprocess.run(
            cmd,
            cwd=cwd,
            shell=True,
            check=True,
            capture_output=True,
            text=True
        )
        print(f"✅ {cmd}")
        if result.stdout:
            print(f"   {result.stdout.strip()}")
        return True
    except subprocess.CalledProcessError as e:
        print(f"❌ {cmd}")
        print(f"   Error: {e.stderr.strip()}")
        return False

def main():
    print("🌤️  TMD Weather MCP Server - Quick Setup")
    print("=" * 50)
    
    # ตรวจสอบ Python version
    python_version = sys.version_info
    if python_version.major < 3 or python_version.minor < 10:
        print(f"❌ ต้องใช้ Python 3.10+ (ปัจจุบัน: {python_version.major}.{python_version.minor})")
        return False
    
    print(f"✅ Python {python_version.major}.{python_version.minor}.{python_version.micro}")
    
    # Current directory
    current_dir = Path(__file__).parent
    print(f"📁 Working directory: {current_dir}")
    
    print("\n📦 กำลังติดตั้ง dependencies...")
    
    # ติดตั้ง dependencies แบบตรง
    dependencies = [
        "mcp[cli]>=1.2.0",
        "httpx>=0.25.0", 
        "python-dateutil>=2.8.2",
        "typing-extensions>=4.8.0"
    ]
    
    for dep in dependencies:
        success = run_command(f'pip install "{dep}"', current_dir)
        if not success:
            print(f"⚠️  ไม่สามารถติดตั้ง {dep} ได้ ลองต่อไป...")
    
    print("\n🧪 ทดสอบการ import...")
    
    # ทดสอบ imports
    imports_to_test = [
        "mcp.server.fastmcp",
        "httpx",
        "xml.etree.ElementTree",
        "datetime",
        "json"
    ]
    
    for module in imports_to_test:
        try:
            __import__(module)
            print(f"✅ {module}")
        except ImportError as e:
            print(f"❌ {module}: {e}")
    
    print("\n🔍 ทดสอบ server...")
    
    # ทดสอบรัน server (timeout 5 วินาที)
    try:
        server_file = current_dir / "tmd_weather_server.py"
        if server_file.exists():
            # เพิ่ม import test ไปใน server file เพื่อทดสอบ
            result = subprocess.run([
                sys.executable, "-c",
                """
import sys
sys.path.append('.')
try:
    from weather_models import TMDWeatherParser
    from weather_api import TMDWeatherAPI
    print("✅ All modules imported successfully")
except Exception as e:
    print(f"❌ Import error: {e}")
"""
            ], cwd=current_dir, capture_output=True, text=True, timeout=10)
            
            print(result.stdout)
            if result.stderr:
                print(f"Warnings: {result.stderr}")
                
        else:
            print("❌ ไม่พบไฟล์ tmd_weather_server.py")
    except Exception as e:
        print(f"⚠️  ไม่สามารถทดสอบ server ได้: {e}")
    
    print("\n" + "=" * 50)
    print("🎯 การกำหนดค่า Claude Desktop:")
    print()
    print("1. แก้ไขไฟล์: %APPDATA%\\Claude\\claude_desktop_config.json")
    print("2. คัดลอกเนื้อหาจาก: claude_desktop_config_fixed.json")
    print("3. Restart Claude Desktop")
    print("4. หา hammer icon 🔨 และทดสอบคำสั่ง:")
    print("   - 'แสดงสถานีตรวจวัดอากาศ'")
    print("   - 'สภาพอากาศกรุงเทพ'")
    print()
    print("🐛 หากมีปัญหา:")
    print(f"   - รัน: python {current_dir}/tmd_weather_server.py")
    print("   - ดู logs: %APPDATA%\\Claude\\logs\\mcp-server-tmd-weather.log")
    
    return True

if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\n👋 ยกเลิกการติดตั้ง")
    except Exception as e:
        print(f"\n❌ เกิดข้อผิดพลาด: {e}")
    finally:
        print("\nกด Enter เพื่อออก...")
        try:
            input()
        except:
            pass
