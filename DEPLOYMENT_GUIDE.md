# TMD Weather MCP Server - Deployment Guide

## 🚀 การ Deploy ไปยังเครื่องอื่น

### วิธีที่ 1: Copy Project Files

#### 1.1 เตรียม Project Files
```bash
# สร้าง deployment package
cd C:\Users\NT\Desktop\BootcampFile\tmd-weather-mcp-server

# สร้าง archive (Linux/macOS)
tar -czf tmd-weather-mcp-deployment.tar.gz \
  --exclude='.git' \
  --exclude='__pycache__' \
  --exclude='.venv' \
  --exclude='logs/*' \
  .

# สร้าง zip (Windows)
powershell Compress-Archive -Path * -DestinationPath tmd-weather-mcp-deployment.zip
```

#### 1.2 Transfer และ Deploy
```bash
# บนเครื่องปลายทาง
# 1. Extract files
tar -xzf tmd-weather-mcp-deployment.tar.gz
cd tmd-weather-mcp-server

# 2. Run deployment
./docker-manage.sh up
# หรือ
docker-compose up --build -d
```

### วิธีที่ 2: Docker Registry (แนะนำ)

#### 2.1 Build และ Push Image
```bash
# Build image พร้อม tag
docker build -t your-registry/tmd-weather-mcp:latest .

# Push ไป Docker Hub
docker login
docker push your-registry/tmd-weather-mcp:latest

# หรือ Private Registry
docker tag tmd-weather-mcp:latest your-private-registry.com/tmd-weather-mcp:latest
docker push your-private-registry.com/tmd-weather-mcp:latest
```

#### 2.2 Deploy บนเครื่องอื่น
```bash
# Pull และ run
docker pull your-registry/tmd-weather-mcp:latest
docker run -d -p 8000:8000 your-registry/tmd-weather-mcp:latest
```

### วิธีที่ 3: Git Repository (Best Practice)

#### 3.1 เตรียม Repository
```bash
# สร้าง git repo
git init
git add .
git commit -m "Initial commit: TMD Weather MCP Server"

# Push ไป remote repository
git remote add origin https://github.com/yourusername/tmd-weather-mcp.git
git push -u origin main
```

#### 3.2 Deploy จาก Git
```bash
# บนเครื่องปลายทาง
git clone https://github.com/yourusername/tmd-weather-mcp.git
cd tmd-weather-mcp
./docker-manage.sh up-prod
```

## 🔧 Production Deployment Checklist

### เครื่องปลายทางต้องมี:
- [ ] Docker Engine (20.10+)
- [ ] Docker Compose (2.0+)
- [ ] curl (สำหรับ health checks)
- [ ] 2GB+ RAM available
- [ ] 5GB+ Disk space
- [ ] Network access to internet (สำหรับ TMD API)

### Network Configuration:
- [ ] Port 80 (HTTP)
- [ ] Port 443 (HTTPS) - optional
- [ ] Port 8000 (Direct API access) - optional
- [ ] Port 9090 (Prometheus) - optional

### Security Considerations:
- [ ] Firewall rules configured
- [ ] SSL certificates (production)
- [ ] Environment variables secured
- [ ] Rate limiting configured
- [ ] Monitoring enabled

## 🌐 Cloud Deployment Options

### AWS EC2
```bash
# Launch EC2 instance (t3.small minimum)
# Install Docker
sudo yum update -y
sudo yum install -y docker
sudo service docker start
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Deploy
git clone https://github.com/yourusername/tmd-weather-mcp.git
cd tmd-weather-mcp
sudo docker-compose up -d
```

### Google Cloud Run
```bash
# Build for Cloud Run
docker build -t gcr.io/PROJECT_ID/tmd-weather-mcp .
docker push gcr.io/PROJECT_ID/tmd-weather-mcp

# Deploy
gcloud run deploy tmd-weather-mcp \
  --image gcr.io/PROJECT_ID/tmd-weather-mcp \
  --platform managed \
  --port 8000 \
  --allow-unauthenticated
```

### Azure Container Instances
```bash
# Create resource group
az group create --name tmd-weather-rg --location eastus

# Deploy container
az container create \
  --resource-group tmd-weather-rg \
  --name tmd-weather-mcp \
  --image your-registry/tmd-weather-mcp:latest \
  --ports 8000 \
  --dns-name-label tmd-weather-mcp \
  --environment-variables MCP_TRANSPORT=http
```

### DigitalOcean Droplet
```bash
# Create droplet with Docker pre-installed
# SSH to droplet
ssh root@your-droplet-ip

# Deploy
git clone https://github.com/yourusername/tmd-weather-mcp.git
cd tmd-weather-mcp
./docker-manage.sh up-prod
```

## 🔐 Environment Configuration

### Production Environment Variables
```bash
# Create .env file
cat > .env << EOF
# Application
MCP_SERVER_NAME=tmd-weather
MCP_TRANSPORT=http
HOST=0.0.0.0
PORT=8000
LOG_LEVEL=WARNING

# Security
ALLOWED_HOSTS=your-domain.com,localhost
CORS_ORIGINS=https://your-domain.com

# Performance
CACHE_DURATION=600
API_TIMEOUT=30
WORKERS=4

# Monitoring
ENABLE_METRICS=true
PROMETHEUS_PORT=9090
EOF
```

### SSL Configuration
```bash
# Generate SSL certificates (Let's Encrypt)
sudo apt install certbot
sudo certbot certonly --standalone -d your-domain.com

# Copy certificates
sudo cp /etc/letsencrypt/live/your-domain.com/fullchain.pem ./ssl/cert.pem
sudo cp /etc/letsencrypt/live/your-domain.com/privkey.pem ./ssl/key.pem
```

## 📊 Monitoring Setup

### Health Check Script
```bash
#!/bin/bash
# health-check.sh
ENDPOINT="http://localhost/health"
TIMEOUT=10

if curl -f -s --max-time $TIMEOUT $ENDPOINT > /dev/null; then
    echo "✅ Service is healthy"
    exit 0
else
    echo "❌ Service is unhealthy"
    exit 1
fi
```

### Log Rotation
```bash
# Setup logrotate
sudo cat > /etc/logrotate.d/tmd-weather-mcp << EOF
/path/to/tmd-weather-mcp/logs/*.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    copytruncate
}
EOF
```

## 🔄 Update Strategy

### Blue-Green Deployment
```bash
# deployment-script.sh
#!/bin/bash

# Pull latest image
docker-compose pull

# Start new containers
docker-compose up -d --scale tmd-weather-mcp=2

# Health check new containers
sleep 30
./health-check.sh

# Stop old containers
docker-compose up -d --scale tmd-weather-mcp=1
```

### Rolling Updates
```bash
# rolling-update.sh
#!/bin/bash

echo "Starting rolling update..."

# Pull latest
docker-compose pull

# Update with zero downtime
docker-compose up -d --no-deps --build tmd-weather-mcp

echo "Update completed!"
```

## 🛡️ Security Hardening

### Docker Security
```yaml
# docker-compose.prod.yml additions
services:
  tmd-weather-mcp:
    security_opt:
      - no-new-privileges:true
    cap_drop:
      - ALL
    cap_add:
      - NET_BIND_SERVICE
    read_only: true
    tmpfs:
      - /tmp
    user: "1001:1001"
```

### Network Security
```bash
# Firewall configuration (Ubuntu/Debian)
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw deny 8000/tcp  # Block direct access
sudo ufw enable
```

## 📋 Deployment Checklist

### Pre-deployment:
- [ ] Docker and Docker Compose installed
- [ ] Network ports configured
- [ ] SSL certificates ready (production)
- [ ] Environment variables configured
- [ ] Backup strategy planned

### Deployment:
- [ ] Clone/copy source code
- [ ] Build images
- [ ] Start services
- [ ] Verify health checks
- [ ] Test API endpoints
- [ ] Configure monitoring

### Post-deployment:
- [ ] Setup log rotation
- [ ] Configure alerts
- [ ] Document access URLs
- [ ] Setup backup schedule
- [ ] Plan update strategy

## 🚨 Troubleshooting

### Common Issues:
1. **Port conflicts**: Change ports in docker-compose.yml
2. **Memory issues**: Increase Docker memory limits
3. **Network issues**: Check firewall and DNS
4. **API timeouts**: Adjust timeout values
5. **SSL issues**: Verify certificate paths

### Debug Commands:
```bash
# Check container logs
docker-compose logs tmd-weather-mcp

# Check container status
docker-compose ps

# Debug inside container
docker-compose exec tmd-weather-mcp bash

# Check network connectivity
curl -I http://localhost/health
```
