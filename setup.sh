#!/bin/bash

# สคริปต์สำหรับติดตั้งและรัน TMD Weather MCP Server
# สำหรับ Linux/macOS

echo "🌤️  TMD Weather MCP Server - ติดตั้งและเรียกใช้งาน"
echo "============================================================"

# ตรวจสอบว่ามี Python 3.10+ หรือไม่
check_python() {
    if command -v python3 &> /dev/null; then
        python_version=$(python3 -V 2>&1 | grep -Po '(?<=Python )(.+)')
        echo "Python version: $python_version"
        
        # ตรวจสอบเวอร์ชัน (ต้อง 3.10+)
        major=$(echo $python_version | cut -d. -f1)
        minor=$(echo $python_version | cut -d. -f2)
        
        if [ "$major" -eq 3 ] && [ "$minor" -ge 10 ]; then
            echo "✅ Python version เหมาะสม"
            return 0
        else
            echo "❌ ต้องใช้ Python 3.10 หรือใหม่กว่า"
            return 1
        fi
    else
        echo "❌ ไม่พบ Python 3"
        return 1
    fi
}

# ติดตั้ง uv
install_uv() {
    if command -v uv &> /dev/null; then
        echo "✅ uv ติดตั้งแล้ว"
    else
        echo "📦 กำลังติดตั้ง uv..."
        curl -LsSf https://astral.sh/uv/install.sh | sh
        source ~/.bashrc
        echo "✅ ติดตั้ง uv เสร็จสิ้น"
    fi
}

# ติดตั้ง dependencies
install_dependencies() {
    echo "📦 กำลังติดตั้ง dependencies..."
    
    # สร้าง virtual environment
    uv venv
    
    # เปิดใช้งาน virtual environment
    source .venv/bin/activate
    
    # ติดตั้ง package
    uv pip install -e .
    
    echo "✅ ติดตั้ง dependencies เสร็จสิ้น"
}

# ทดสอบระบบ
run_tests() {
    echo "🧪 กำลังทดสอบระบบ..."
    source .venv/bin/activate
    python test_run.py
}

# รันเซิร์ฟเวอร์
run_server() {
    echo "🚀 กำลังเรียกใช้ TMD Weather MCP Server..."
    echo "กด Ctrl+C เพื่อหยุดเซิร์ฟเวอร์"
    source .venv/bin/activate
    uv run tmd_weather_server.py
}

# เมนูหลัก
show_menu() {
    echo ""
    echo "เลือกการดำเนินการ:"
    echo "1) ติดตั้งระบบ"
    echo "2) ทดสอบระบบ"
    echo "3) รันเซิร์ฟเวอร์"
    echo "4) แสดงคำแนะนำการใช้งาน"
    echo "5) ออก"
    echo ""
    read -p "เลือก (1-5): " choice
}

# แสดงคำแนะนำ
show_instructions() {
    echo ""
    echo "📋 คำแนะนำการใช้งาน:"
    echo ""
    echo "1. การกำหนดค่าใน Claude Desktop:"
    echo "   แก้ไขไฟล์ ~/Library/Application Support/Claude/claude_desktop_config.json"
    echo "   (Linux: ~/.config/claude/claude_desktop_config.json)"
    echo ""
    echo "   {"
    echo "       \"mcpServers\": {"
    echo "           \"tmd-weather\": {"
    echo "               \"command\": \"uv\","
    echo "               \"args\": ["
    echo "                   \"--directory\","
    echo "                   \"$(pwd)\","
    echo "                   \"run\","
    echo "                   \"tmd_weather_server.py\""
    echo "               ]"
    echo "           }"
    echo "       }"
    echo "   }"
    echo ""
    echo "2. รีสตาร์ท Claude Desktop"
    echo ""
    echo "3. ทดสอบด้วยคำสั่ง เช่น:"
    echo "   - 'แสดงสถานีตรวจวัดอากาศทั้งหมด'"
    echo "   - 'สภาพอากาศในจังหวัดเชียงใหม่'"
    echo "   - 'สรุปสภาพอากาศทั่วประเทศ'"
    echo ""
}

# ฟังก์ชันหลัก
main() {
    while true; do
        show_menu
        case $choice in
            1)
                if check_python; then
                    install_uv
                    install_dependencies
                    echo "🎉 ติดตั้งเสร็จสิ้น!"
                else
                    echo "กรุณาติดตั้ง Python 3.10+ ก่อน"
                fi
                ;;
            2)
                run_tests
                ;;
            3)
                run_server
                ;;
            4)
                show_instructions
                ;;
            5)
                echo "👋 ขออำลา!"
                exit 0
                ;;
            *)
                echo "❌ เลือกไม่ถูกต้อง กรุณาเลือก 1-5"
                ;;
        esac
        
        echo ""
        read -p "กด Enter เพื่อดำเนินการต่อ..."
    done
}

# เรียกใช้ฟังก์ชันหลัก
main
