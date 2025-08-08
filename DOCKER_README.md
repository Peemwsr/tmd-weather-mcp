# TMD Weather MCP Server - Docker Deployment

## 🐳 Docker Compose Setup

Complete containerized deployment ของ TMD Weather MCP Server พร้อม HTTP API และ Nginx reverse proxy

## 📁 Files Structure

```
tmd-weather-mcp-server/
├── docker-compose.yml          # Main Docker Compose configuration
├── Dockerfile                  # Application container
├── requirements.txt           # Python dependencies
├── nginx.conf                 # Nginx configuration
├── tmd_weather_http_server.py # HTTP server version
├── logs/                      # Logs directory
└── .dockerignore             # Docker ignore rules
```

## 🚀 การใช้งาน

### 1. Build และ Run

```bash
# Build และ start services
docker-compose up --build

# Run ในพื้นหลัง
docker-compose up -d --build

# ดู logs
docker-compose logs -f

# ดู logs ของ service เดียว
docker-compose logs -f tmd-weather-mcp
```

### 2. การเข้าถึงบริการ

- **API Documentation**: http://localhost/docs
- **Health Check**: http://localhost/health
- **MCP Tools List**: http://localhost/mcp/tools
- **Direct Access**: http://localhost:8000 (bypass nginx)

### 3. Testing APIs

```bash
# Health check
curl http://localhost/health

# List tools
curl http://localhost/mcp/tools

# Test weather data (example)
curl -X POST http://localhost/api/tools/get_weather_summary
```

## ⚙️ Configuration

### Environment Variables

```bash
# Application
MCP_SERVER_NAME=tmd-weather
MCP_TRANSPORT=http
HOST=0.0.0.0
PORT=8000

# Docker Compose overrides
COMPOSE_PROJECT_NAME=tmd-weather-mcp
```

### Service Configuration

#### TMD Weather MCP Server
- **Port**: 8000 (internal), 8000 (external)
- **Health Check**: `/health` endpoint
- **Restart Policy**: unless-stopped
- **Logs**: `./logs/app.log`

#### Nginx Reverse Proxy
- **Port**: 80 (HTTP)
- **Features**:
  - Rate limiting (10 req/s)
  - Security headers
  - Load balancing
  - Access logs
- **Logs**: `./logs/nginx/`

## 🔧 การปรับแต่ง

### 1. แก้ไข Docker Compose

```yaml
# เพิ่ม environment variables
environment:
  - CACHE_DURATION=600  # 10 minutes
  - API_TIMEOUT=30
  - LOG_LEVEL=INFO
```

### 2. Nginx Configuration

```nginx
# แก้ไข rate limiting
limit_req_zone $binary_remote_addr zone=api:10m rate=5r/s;

# เพิ่ม SSL support
server {
    listen 443 ssl;
    ssl_certificate /etc/ssl/cert.pem;
    ssl_certificate_key /etc/ssl/key.pem;
}
```

### 3. Docker Resource Limits

```yaml
deploy:
  resources:
    limits:
      cpus: '1.0'
      memory: 512M
    reservations:
      memory: 256M
```

## 📊 Monitoring

### Health Checks

```bash
# Container health
docker-compose ps

# Application health
curl http://localhost/health

# Nginx status
docker-compose exec nginx nginx -t
```

### Logs

```bash
# All services
docker-compose logs --tail=100

# Application only
docker-compose logs tmd-weather-mcp

# Nginx only  
docker-compose logs nginx

# Follow logs
docker-compose logs -f
```

## 🔐 Production Considerations

### Security

1. **Environment Variables**
   ```bash
   # Use .env file
   echo "API_KEY=your_secret_key" > .env
   ```

2. **Network Security**
   ```yaml
   networks:
     mcp-network:
       driver: bridge
       internal: true  # No external access
   ```

3. **SSL/TLS**
   ```nginx
   # Add SSL configuration
   listen 443 ssl http2;
   ssl_protocols TLSv1.2 TLSv1.3;
   ```

### Performance

1. **Caching**
   - Redis for distributed caching
   - Nginx response caching
   - Application-level caching

2. **Scaling**
   ```yaml
   deploy:
     replicas: 3
     update_config:
       parallelism: 1
       delay: 10s
   ```

## 🛠️ Troubleshooting

### Common Issues

1. **Container won't start**
   ```bash
   docker-compose logs tmd-weather-mcp
   # Check for port conflicts
   netstat -tulpn | grep :8000
   ```

2. **API not responding**
   ```bash
   # Check container status
   docker-compose ps
   
   # Test internal connectivity
   docker-compose exec tmd-weather-mcp curl localhost:8000/health
   ```

3. **Nginx errors**
   ```bash
   # Check nginx config
   docker-compose exec nginx nginx -t
   
   # Reload nginx
   docker-compose exec nginx nginx -s reload
   ```

### Performance Tuning

```bash
# Monitor resource usage
docker stats

# Check logs for errors
docker-compose logs | grep -i error

# Monitor API response times
time curl http://localhost/health
```

## 📝 การใช้งานกับ Claude Desktop

สำหรับใช้งานกับ Claude Desktop ผ่าน HTTP:

```json
{
  "mcpServers": {
    "tmd-weather-http": {
      "command": "curl",
      "args": [
        "-X", "POST",
        "http://localhost/mcp/tools/execute",
        "-H", "Content-Type: application/json",
        "-d", "{\"tool\": \"get_weather_summary\"}"
      ]
    }
  }
}
```

## 🚢 Deployment Commands

```bash
# Development
docker-compose up --build

# Production
docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d

# Cleanup
docker-compose down
docker system prune -f
```
