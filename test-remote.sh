#!/bin/bash

# TMD Weather MCP Server - Quick Test Script for Remote Server
# Usage: ./test-remote.sh [server-ip]

SERVER_IP=${1:-localhost}
BASE_URL="http://$SERVER_IP"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${YELLOW}[TEST]${NC} $1"; }
log_success() { echo -e "${GREEN}[PASS]${NC} $1"; }
log_error() { echo -e "${RED}[FAIL]${NC} $1"; }

echo "🧪 Testing TMD Weather MCP Server at $BASE_URL"
echo "=============================================="

# Test 1: Health Check
log_info "Testing health endpoint..."
if curl -f -s "$BASE_URL/health" > /dev/null; then
    log_success "Health check passed"
    curl -s "$BASE_URL/health" | python3 -m json.tool 2>/dev/null || echo "Health check OK"
else
    log_error "Health check failed"
    echo "Trying direct port 8000..."
    if curl -f -s "$BASE_URL:8000/health" > /dev/null; then
        log_success "Health check on port 8000 passed"
    else
        log_error "Health check on both ports failed"
    fi
fi

echo ""

# Test 2: API Documentation
log_info "Testing API documentation..."
if curl -f -s "$BASE_URL/docs" > /dev/null; then
    log_success "API docs accessible at $BASE_URL/docs"
else
    log_error "API docs not accessible"
fi

echo ""

# Test 3: MCP Tools List
log_info "Testing MCP tools list..."
if curl -f -s "$BASE_URL/mcp/tools" > /dev/null; then
    log_success "MCP tools list accessible"
    echo "Available tools:"
    curl -s "$BASE_URL/mcp/tools" | python3 -c "
import sys, json
try:
    data = json.load(sys.stdin)
    for tool in data.get('tools', []):
        print(f'  • {tool[\"name\"]}: {tool[\"description\"]}')
except:
    print('  Could not parse tools list')
"
else
    log_error "MCP tools list not accessible"
fi

echo ""

# Test 4: Sample API Call (if supported)
log_info "Testing sample weather summary..."
if command -v python3 &> /dev/null; then
    RESPONSE=$(curl -s -X POST "$BASE_URL/api/weather/summary" -H "Content-Type: application/json" -d '{}' 2>/dev/null)
    if [ $? -eq 0 ] && [ -n "$RESPONSE" ]; then
        log_success "Weather summary API working"
        echo "$RESPONSE" | python3 -m json.tool 2>/dev/null | head -20
    else
        log_info "Weather summary API not available (normal for MCP-only mode)"
    fi
else
    log_info "Python3 not available for JSON parsing"
fi

echo ""

# Test 5: Response Time
log_info "Testing response time..."
TIME_RESULT=$(curl -w "%{time_total}" -s -o /dev/null "$BASE_URL/health")
if (( $(echo "$TIME_RESULT < 2.0" | bc -l) )); then
    log_success "Response time: ${TIME_RESULT}s (good)"
elif (( $(echo "$TIME_RESULT < 5.0" | bc -l) )); then
    log_info "Response time: ${TIME_RESULT}s (acceptable)"
else
    log_error "Response time: ${TIME_RESULT}s (slow)"
fi

echo ""

# Summary
echo "=============================================="
log_info "Test Summary:"
echo "• Server: $BASE_URL"
echo "• Health: $BASE_URL/health"
echo "• Docs: $BASE_URL/docs"
echo "• Tools: $BASE_URL/mcp/tools"
echo ""
echo "For Claude Desktop, use this configuration:"
echo "{
  \"mcpServers\": {
    \"tmd-weather-remote\": {
      \"command\": \"curl\",
      \"args\": [\"-s\", \"$BASE_URL/mcp/tools\"]
    }
  }
}"
