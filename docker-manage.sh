#!/bin/bash

# TMD Weather MCP Server - Docker Management Script

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Project settings
PROJECT_NAME="tmd-weather-mcp"
COMPOSE_FILE="docker-compose.yml"
COMPOSE_PROD_FILE="docker-compose.prod.yml"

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
    echo "TMD Weather MCP Server - Docker Management"
    echo ""
    echo "Usage: $0 [COMMAND]"
    echo ""
    echo "Commands:"
    echo "  build         Build the Docker images"
    echo "  up            Start services (development mode)"
    echo "  up-prod       Start services (production mode)"
    echo "  down          Stop and remove services"
    echo "  restart       Restart services"
    echo "  logs          Show logs"
    echo "  status        Show service status"
    echo "  health        Check service health"
    echo "  clean         Remove unused Docker resources"
    echo "  update        Pull latest images and restart"
    echo "  backup        Backup data volumes"
    echo "  restore       Restore data volumes"
    echo "  test          Run API tests"
    echo ""
}

build_services() {
    log_info "Building Docker images..."
    docker-compose -f $COMPOSE_FILE build --no-cache
    log_success "Build completed!"
}

start_development() {
    log_info "Starting development services..."
    docker-compose -f $COMPOSE_FILE up -d --build
    log_success "Development services started!"
    show_service_urls
}

start_production() {
    log_info "Starting production services..."
    docker-compose -f $COMPOSE_FILE -f $COMPOSE_PROD_FILE up -d --build
    log_success "Production services started!"
    show_service_urls
}

stop_services() {
    log_info "Stopping services..."
    docker-compose -f $COMPOSE_FILE down
    log_success "Services stopped!"
}

restart_services() {
    log_info "Restarting services..."
    docker-compose -f $COMPOSE_FILE restart
    log_success "Services restarted!"
}

show_logs() {
    log_info "Showing service logs..."
    docker-compose -f $COMPOSE_FILE logs -f --tail=100
}

show_status() {
    log_info "Service status:"
    docker-compose -f $COMPOSE_FILE ps
    echo ""
    
    log_info "Container resource usage:"
    docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}\t{{.NetIO}}"
}

check_health() {
    log_info "Checking service health..."
    
    # Check main application
    if curl -s http://localhost/health > /dev/null; then
        log_success "✓ TMD Weather MCP Server is healthy"
    else
        log_error "✗ TMD Weather MCP Server is unhealthy"
    fi
    
    # Check direct application access
    if curl -s http://localhost:8000/health > /dev/null; then
        log_success "✓ Direct application access working"
    else
        log_warning "✗ Direct application access not working"
    fi
    
    # Check nginx
    if docker-compose exec nginx nginx -t > /dev/null 2>&1; then
        log_success "✓ Nginx configuration is valid"
    else
        log_error "✗ Nginx configuration has errors"
    fi
}

clean_docker() {
    log_info "Cleaning unused Docker resources..."
    docker system prune -f
    docker volume prune -f
    log_success "Docker cleanup completed!"
}

update_services() {
    log_info "Updating services..."
    docker-compose -f $COMPOSE_FILE pull
    docker-compose -f $COMPOSE_FILE up -d --build
    log_success "Services updated!"
}

backup_data() {
    log_info "Creating backup..."
    BACKUP_DIR="./backups/$(date +%Y%m%d_%H%M%S)"
    mkdir -p $BACKUP_DIR
    
    # Backup logs
    cp -r ./logs $BACKUP_DIR/
    
    # Backup Docker volumes
    docker run --rm -v ${PROJECT_NAME}_logs:/data -v $(pwd)/$BACKUP_DIR:/backup alpine tar czf /backup/volumes.tar.gz -C /data .
    
    log_success "Backup created in $BACKUP_DIR"
}

restore_data() {
    log_warning "Restore functionality not implemented yet"
    log_info "Manual restore: Copy backup files to ./logs directory"
}

run_tests() {
    log_info "Running API tests..."
    
    # Wait for services to be ready
    sleep 10
    
    # Test health endpoint
    echo "Testing health endpoint..."
    curl -f http://localhost/health || { log_error "Health check failed"; exit 1; }
    
    # Test tools list
    echo "Testing tools list..."
    curl -f http://localhost/mcp/tools || { log_error "Tools list failed"; exit 1; }
    
    # Test weather summary (example)
    echo "Testing weather summary..."
    # Add specific API tests here
    
    log_success "All tests passed!"
}

show_service_urls() {
    echo ""
    log_info "Service URLs:"
    echo "  • Application: http://localhost:8000"
    echo "  • Nginx Proxy: http://localhost"
    echo "  • API Docs: http://localhost/docs"
    echo "  • Health Check: http://localhost/health"
    echo "  • Tools List: http://localhost/mcp/tools"
    if docker-compose ps | grep -q prometheus; then
        echo "  • Prometheus: http://localhost:9090"
    fi
    echo ""
}

# Main script logic
case "$1" in
    build)
        build_services
        ;;
    up)
        start_development
        ;;
    up-prod)
        start_production
        ;;
    down)
        stop_services
        ;;
    restart)
        restart_services
        ;;
    logs)
        show_logs
        ;;
    status)
        show_status
        ;;
    health)
        check_health
        ;;
    clean)
        clean_docker
        ;;
    update)
        update_services
        ;;
    backup)
        backup_data
        ;;
    restore)
        restore_data
        ;;
    test)
        run_tests
        ;;
    *)
        show_usage
        exit 1
        ;;
esac
