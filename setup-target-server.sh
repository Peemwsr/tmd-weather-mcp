# Quick Setup Script for Target Server
# Run this on the target server before deployment

#!/bin/bash

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${YELLOW}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

echo "🚀 TMD Weather MCP Server - Target Server Setup"
echo "================================================"

# Detect OS
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    OS="linux"
    if [ -f /etc/debian_version ]; then
        DISTRO="debian"
    elif [ -f /etc/redhat-release ]; then
        DISTRO="redhat"
    fi
elif [[ "$OSTYPE" == "darwin"* ]]; then
    OS="macos"
fi

log_info "Detected OS: $OS"

# Update system
log_info "Updating system packages..."
case $DISTRO in
    debian)
        sudo apt update && sudo apt upgrade -y
        sudo apt install -y curl wget unzip git
        ;;
    redhat)
        sudo yum update -y
        sudo yum install -y curl wget unzip git
        ;;
    *)
        log_info "Please install curl, wget, unzip, git manually"
        ;;
esac

# Install Docker
log_info "Installing Docker..."
if ! command -v docker &> /dev/null; then
    case $DISTRO in
        debian)
            curl -fsSL https://get.docker.com -o get-docker.sh
            sudo sh get-docker.sh
            sudo usermod -aG docker $USER
            ;;
        redhat)
            sudo yum install -y docker
            sudo systemctl start docker
            sudo systemctl enable docker
            sudo usermod -aG docker $USER
            ;;
        *)
            curl -fsSL https://get.docker.com -o get-docker.sh
            sudo sh get-docker.sh
            ;;
    esac
    log_success "Docker installed"
else
    log_info "Docker already installed"
fi

# Install Docker Compose
log_info "Installing Docker Compose..."
if ! command -v docker-compose &> /dev/null; then
    sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
    log_success "Docker Compose installed"
else
    log_info "Docker Compose already installed"
fi

# Configure firewall
log_info "Configuring firewall..."
if command -v ufw &> /dev/null; then
    sudo ufw allow 80/tcp
    sudo ufw allow 443/tcp
    sudo ufw allow 8000/tcp
    log_success "UFW rules added"
elif command -v firewall-cmd &> /dev/null; then
    sudo firewall-cmd --permanent --add-port=80/tcp
    sudo firewall-cmd --permanent --add-port=443/tcp
    sudo firewall-cmd --permanent --add-port=8000/tcp
    sudo firewall-cmd --reload
    log_success "Firewall rules added"
else
    log_info "Please configure firewall manually: ports 80, 443, 8000"
fi

# Create deployment directory
DEPLOY_PATH="/opt/tmd-weather-mcp"
log_info "Creating deployment directory: $DEPLOY_PATH"
sudo mkdir -p $DEPLOY_PATH
sudo chown $USER:$USER $DEPLOY_PATH

# Create log directories
mkdir -p $DEPLOY_PATH/logs
mkdir -p $DEPLOY_PATH/logs/nginx

log_success "✅ Target server setup completed!"
echo ""
log_info "Next steps:"
echo "1. Logout and login again (for Docker group membership)"
echo "2. Run deployment from source machine:"
echo "   ./deploy.sh --host $(hostname -I | awk '{print $1}') --method files"
echo ""
log_info "Server is ready for deployment! 🎉"
