#!/bin/bash

# TMD Weather MCP Server - Automated Deployment Script
# Usage: ./deploy.sh [target-host] [deploy-method]

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
PROJECT_NAME="tmd-weather-mcp"
DOCKER_IMAGE="tmd-weather-mcp"
GIT_REPO="https://github.com/yourusername/tmd-weather-mcp.git"  # Update this
DEPLOY_USER="deploy"
DEPLOY_PATH="/opt/tmd-weather-mcp"

# Functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

show_usage() {
    echo "TMD Weather MCP Server - Deployment Script"
    echo ""
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -h, --host HOST        Target host (IP or domain)"
    echo "  -u, --user USER        SSH user (default: deploy)"
    echo "  -k, --key KEY          SSH private key path"
    echo "  -m, --method METHOD    Deployment method (docker|git|files)"
    echo "  -p, --port PORT        SSH port (default: 22)"
    echo "  -r, --registry URL     Docker registry URL"
    echo "  --prod                 Use production configuration"
    echo "  --help                 Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 --host 192.168.1.100 --method git"
    echo "  $0 --host my-server.com --method docker --registry docker.io/myuser"
    echo "  $0 --host 10.0.0.50 --method files --prod"
    echo ""
}

# Parse command line arguments
TARGET_HOST=""
SSH_USER="deploy"
SSH_KEY=""
SSH_PORT="22"
DEPLOY_METHOD="git"
DOCKER_REGISTRY=""
USE_PROD="false"

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--host)
            TARGET_HOST="$2"
            shift 2
            ;;
        -u|--user)
            SSH_USER="$2"
            shift 2
            ;;
        -k|--key)
            SSH_KEY="$2"
            shift 2
            ;;
        -m|--method)
            DEPLOY_METHOD="$2"
            shift 2
            ;;
        -p|--port)
            SSH_PORT="$2"
            shift 2
            ;;
        -r|--registry)
            DOCKER_REGISTRY="$2"
            shift 2
            ;;
        --prod)
            USE_PROD="true"
            shift
            ;;
        --help)
            show_usage
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
    esac
done

# Validate required parameters
if [[ -z "$TARGET_HOST" ]]; then
    log_error "Target host is required. Use --host option."
    show_usage
    exit 1
fi

# Build SSH command
SSH_CMD="ssh"
if [[ -n "$SSH_KEY" ]]; then
    SSH_CMD="$SSH_CMD -i $SSH_KEY"
fi
SSH_CMD="$SSH_CMD -p $SSH_PORT $SSH_USER@$TARGET_HOST"

SCP_CMD="scp"
if [[ -n "$SSH_KEY" ]]; then
    SCP_CMD="$SCP_CMD -i $SSH_KEY"
fi
SCP_CMD="$SCP_CMD -P $SSH_PORT"

# Functions for different deployment methods

deploy_via_docker() {
    log_info "Deploying via Docker Registry..."
    
    # Build and push image
    if [[ -n "$DOCKER_REGISTRY" ]]; then
        FULL_IMAGE_NAME="$DOCKER_REGISTRY/$DOCKER_IMAGE:latest"
    else
        FULL_IMAGE_NAME="$DOCKER_IMAGE:latest"
    fi
    
    log_info "Building Docker image: $FULL_IMAGE_NAME"
    docker build -t $FULL_IMAGE_NAME .
    
    if [[ -n "$DOCKER_REGISTRY" ]]; then
        log_info "Pushing to registry..."
        docker push $FULL_IMAGE_NAME
    fi
    
    # Deploy on target host
    log_info "Deploying on target host..."
    $SSH_CMD << EOF
        # Create deployment directory
        sudo mkdir -p $DEPLOY_PATH
        cd $DEPLOY_PATH
        
        # Pull image
        sudo docker pull $FULL_IMAGE_NAME
        
        # Stop existing containers
        sudo docker-compose down || true
        
        # Create docker-compose.yml
        cat > docker-compose.yml << EOL
version: '3.8'
services:
  tmd-weather-mcp:
    image: $FULL_IMAGE_NAME
    container_name: tmd-weather-mcp-server
    restart: unless-stopped
    ports:
      - "8000:8000"
    environment:
      - MCP_TRANSPORT=http
      - HOST=0.0.0.0
      - PORT=8000
EOL
        
        # Start services
        sudo docker-compose up -d
        
        # Wait and check health
        sleep 10
        curl -f http://localhost:8000/health || echo "Health check failed"
EOF
    
    log_success "Docker deployment completed!"
}

deploy_via_git() {
    log_info "Deploying via Git..."
    
    $SSH_CMD << EOF
        # Install dependencies if needed
        command -v docker >/dev/null 2>&1 || {
            echo "Installing Docker..."
            curl -fsSL https://get.docker.com -o get-docker.sh
            sudo sh get-docker.sh
        }
        
        command -v docker-compose >/dev/null 2>&1 || {
            echo "Installing Docker Compose..."
            sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-\$(uname -s)-\$(uname -m)" -o /usr/local/bin/docker-compose
            sudo chmod +x /usr/local/bin/docker-compose
        }
        
        # Clone or update repository
        if [ -d "$DEPLOY_PATH" ]; then
            cd $DEPLOY_PATH
            git pull origin main
        else
            sudo git clone $GIT_REPO $DEPLOY_PATH
            sudo chown -R $USER:$USER $DEPLOY_PATH
            cd $DEPLOY_PATH
        fi
        
        # Deploy
        if [ "$USE_PROD" = "true" ]; then
            ./docker-manage.sh up-prod
        else
            ./docker-manage.sh up
        fi
        
        # Health check
        sleep 15
        ./docker-manage.sh health
EOF
    
    log_success "Git deployment completed!"
}

deploy_via_files() {
    log_info "Deploying via file transfer..."
    
    # Create deployment package
    TEMP_DIR=$(mktemp -d)
    PACKAGE_NAME="tmd-weather-mcp-$(date +%Y%m%d_%H%M%S).tar.gz"
    
    log_info "Creating deployment package..."
    tar -czf "$TEMP_DIR/$PACKAGE_NAME" \
        --exclude='.git' \
        --exclude='__pycache__' \
        --exclude='.venv' \
        --exclude='logs/*' \
        --exclude='*.pyc' \
        .
    
    # Transfer package
    log_info "Transferring package to target host..."
    $SCP_CMD "$TEMP_DIR/$PACKAGE_NAME" "$SSH_USER@$TARGET_HOST:/tmp/"
    
    # Deploy on target host
    $SSH_CMD << EOF
        # Create deployment directory
        sudo mkdir -p $DEPLOY_PATH
        cd $DEPLOY_PATH
        
        # Stop existing services
        sudo docker-compose down || true
        
        # Extract new version
        sudo tar -xzf /tmp/$PACKAGE_NAME --strip-components=0
        sudo chown -R $USER:$USER $DEPLOY_PATH
        
        # Make scripts executable
        chmod +x docker-manage.sh
        
        # Deploy
        if [ "$USE_PROD" = "true" ]; then
            ./docker-manage.sh up-prod
        else
            ./docker-manage.sh up
        fi
        
        # Cleanup
        rm /tmp/$PACKAGE_NAME
        
        # Health check
        sleep 15
        ./docker-manage.sh health
EOF
    
    # Cleanup local temp files
    rm -rf "$TEMP_DIR"
    
    log_success "File transfer deployment completed!"
}

# Pre-deployment checks
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check local docker if using docker method
    if [[ "$DEPLOY_METHOD" == "docker" ]]; then
        if ! command -v docker &> /dev/null; then
            log_error "Docker not found locally. Required for docker deployment method."
            exit 1
        fi
    fi
    
    # Check SSH connectivity
    if ! $SSH_CMD "echo 'SSH connection test'" &> /dev/null; then
        log_error "Cannot connect to target host: $TARGET_HOST"
        exit 1
    fi
    
    log_success "Prerequisites check passed!"
}

# Main deployment logic
main() {
    log_info "Starting deployment to $TARGET_HOST using $DEPLOY_METHOD method..."
    
    # Run pre-checks
    check_prerequisites
    
    # Deploy based on method
    case "$DEPLOY_METHOD" in
        docker)
            deploy_via_docker
            ;;
        git)
            deploy_via_git
            ;;
        files)
            deploy_via_files
            ;;
        *)
            log_error "Unknown deployment method: $DEPLOY_METHOD"
            log_info "Supported methods: docker, git, files"
            exit 1
            ;;
    esac
    
    # Final verification
    log_info "Verifying deployment..."
    sleep 5
    
    if $SSH_CMD "curl -f http://localhost/health" &> /dev/null; then
        log_success "🎉 Deployment successful! Service is healthy."
        log_info "Access your TMD Weather MCP Server at: http://$TARGET_HOST"
    else
        log_warning "⚠️ Deployment completed but health check failed."
        log_info "Check logs with: ssh $SSH_USER@$TARGET_HOST 'cd $DEPLOY_PATH && ./docker-manage.sh logs'"
    fi
}

# Run main function
main
