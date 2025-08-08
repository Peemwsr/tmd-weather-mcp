#!/bin/bash

# TMD Weather MCP Server - Git Repository Setup and Push Script
# This script initializes git repo and pushes to GitHub

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Project info
PROJECT_NAME="tmd-weather-mcp"
PROJECT_DESCRIPTION="🌤️ Model Context Protocol Server for Thai Meteorological Department Weather API"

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
    echo "TMD Weather MCP Server - Git Setup Script"
    echo ""
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -r, --repo REPO_URL    GitHub repository URL"
    echo "  -u, --username USER    GitHub username"  
    echo "  -b, --branch BRANCH    Branch name (default: main)"
    echo "  --private              Create private repository"
    echo "  --push-only            Only push to existing repo"
    echo "  --help                 Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 --username myuser"
    echo "  $0 --repo https://github.com/myuser/tmd-weather-mcp.git"
    echo "  $0 --username myuser --private"
    echo ""
}

# Default values
GITHUB_USERNAME=""
REPO_URL=""
BRANCH_NAME="main"
IS_PRIVATE="false"
PUSH_ONLY="false"

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -r|--repo)
            REPO_URL="$2"
            shift 2
            ;;
        -u|--username)
            GITHUB_USERNAME="$2"
            shift 2
            ;;
        -b|--branch)
            BRANCH_NAME="$2"
            shift 2
            ;;
        --private)
            IS_PRIVATE="true"
            shift
            ;;
        --push-only)
            PUSH_ONLY="true"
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

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check git
    if ! command -v git &> /dev/null; then
        log_error "Git is not installed. Please install git first."
        exit 1
    fi
    
    # Check gh CLI (optional)
    if command -v gh &> /dev/null; then
        HAS_GH_CLI=true
        log_info "GitHub CLI detected - can create repository automatically"
    else
        HAS_GH_CLI=false
        log_warning "GitHub CLI not found - you'll need to create repository manually"
    fi
    
    # Check if we're in the right directory
    if [[ ! -f "tmd_weather_server.py" ]]; then
        log_error "Please run this script from the tmd-weather-mcp-server directory"
        exit 1
    fi
    
    log_success "Prerequisites check passed!"
}

# Initialize git repository
init_git_repo() {
    log_info "Initializing git repository..."
    
    if [[ -d ".git" ]]; then
        log_info "Git repository already exists"
    else
        git init
        log_success "Git repository initialized"
    fi
    
    # Configure git if needed
    if [[ -z $(git config --get user.email) ]]; then
        log_warning "Git email not configured. Please run:"
        echo "  git config --global user.email 'your-email@example.com'"
        echo "  git config --global user.name 'Your Name'"
        read -p "Press Enter to continue anyway..."
    fi
}

# Create .gitkeep for empty directories
create_gitkeep_files() {
    log_info "Creating .gitkeep files for empty directories..."
    
    # Create .gitkeep in logs directory
    if [[ -d "logs" && -z "$(ls -A logs)" ]]; then
        touch logs/.gitkeep
        log_info "Created logs/.gitkeep"
    fi
    
    # Create monitoring directory if needed
    if [[ ! -d "monitoring" ]]; then
        mkdir -p monitoring
        touch monitoring/.gitkeep
        log_info "Created monitoring/.gitkeep"
    fi
}

# Determine repository URL
determine_repo_url() {
    if [[ -n "$REPO_URL" ]]; then
        log_info "Using provided repository URL: $REPO_URL"
        return
    fi
    
    if [[ -z "$GITHUB_USERNAME" ]]; then
        log_error "Either --repo or --username must be provided"
        exit 1
    fi
    
    REPO_URL="https://github.com/$GITHUB_USERNAME/$PROJECT_NAME.git"
    log_info "Using repository URL: $REPO_URL"
}

# Create GitHub repository using gh CLI
create_github_repo() {
    if [[ "$PUSH_ONLY" == "true" ]]; then
        log_info "Skipping repository creation (push-only mode)"
        return
    fi
    
    if [[ "$HAS_GH_CLI" == "false" ]]; then
        log_warning "GitHub CLI not available. Please create repository manually:"
        echo "  1. Go to https://github.com/new"
        echo "  2. Repository name: $PROJECT_NAME"
        echo "  3. Description: $PROJECT_DESCRIPTION"
        if [[ "$IS_PRIVATE" == "true" ]]; then
            echo "  4. Set as Private"
        else
            echo "  4. Set as Public"
        fi
        echo "  5. Don't initialize with README (we have our own)"
        echo ""
        read -p "Press Enter after creating the repository..."
        return
    fi
    
    log_info "Creating GitHub repository..."
    
    # Check if already logged in
    if ! gh auth status &> /dev/null; then
        log_info "Please login to GitHub CLI:"
        gh auth login
    fi
    
    # Create repository
    PRIVACY_FLAG="--public"
    if [[ "$IS_PRIVATE" == "true" ]]; then
        PRIVACY_FLAG="--private"
    fi
    
    if gh repo create "$PROJECT_NAME" $PRIVACY_FLAG --description "$PROJECT_DESCRIPTION" --source . --push; then
        log_success "GitHub repository created and pushed!"
        REPO_CREATED=true
    else
        log_warning "Repository might already exist, continuing with push..."
        REPO_CREATED=false
    fi
}

# Add and commit files
add_and_commit() {
    log_info "Adding files to git..."
    
    # Add all files
    git add .
    
    # Check if there are changes to commit
    if git diff --staged --quiet; then
        log_info "No changes to commit"
        return
    fi
    
    # Create initial commit
    log_info "Creating initial commit..."
    git commit -m "🌤️ Initial commit: TMD Weather MCP Server

Features:
- 5 MCP tools for Thai weather data
- HTTP API with FastAPI
- Docker deployment support
- Production-ready configuration
- Automated deployment scripts
- Comprehensive documentation

Data source: กรมอุตุนิยมวิทยา (TMD)
MCP Version: 2025-06-18"
    
    log_success "Initial commit created!"
}

# Set up remote and push
setup_remote_and_push() {
    log_info "Setting up remote repository..."
    
    # Check if remote already exists
    if git remote get-url origin &> /dev/null; then
        EXISTING_REMOTE=$(git remote get-url origin)
        if [[ "$EXISTING_REMOTE" != "$REPO_URL" ]]; then
            log_warning "Existing remote differs from target URL"
            log_info "Existing: $EXISTING_REMOTE"
            log_info "Target: $REPO_URL"
            read -p "Update remote URL? (y/N): " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                git remote set-url origin "$REPO_URL"
                log_info "Remote URL updated"
            fi
        else
            log_info "Remote origin already set correctly"
        fi
    else
        git remote add origin "$REPO_URL"
        log_success "Remote origin added"
    fi
    
    # Push to repository
    log_info "Pushing to repository..."
    
    if git push -u origin "$BRANCH_NAME"; then
        log_success "Successfully pushed to $REPO_URL"
    else
        log_error "Failed to push to repository"
        log_info "This might be due to:"
        echo "  1. Repository doesn't exist"
        echo "  2. Authentication issues"
        echo "  3. Permission denied"
        echo ""
        log_info "Please check the repository exists and you have push access"
        exit 1
    fi
}

# Update deployment scripts with correct repo URL
update_deployment_scripts() {
    log_info "Updating deployment scripts with repository URL..."
    
    # Update deploy.sh
    if [[ -f "deploy.sh" ]]; then
        sed -i.bak "s|GIT_REPO=\"https://github.com/yourusername/tmd-weather-mcp.git\"|GIT_REPO=\"$REPO_URL\"|g" deploy.sh
        rm -f deploy.sh.bak
        log_info "Updated deploy.sh"
    fi
    
    # Update setup-target-server.sh (if it references git repo)
    if [[ -f "setup-target-server.sh" ]] && grep -q "yourusername" setup-target-server.sh; then
        sed -i.bak "s|yourusername|$GITHUB_USERNAME|g" setup-target-server.sh
        rm -f setup-target-server.sh.bak
        log_info "Updated setup-target-server.sh"
    fi
    
    # Update README.md
    if [[ -f "README.md" ]] && [[ -n "$GITHUB_USERNAME" ]]; then
        sed -i.bak "s|yourusername|$GITHUB_USERNAME|g" README.md
        rm -f README.md.bak
        log_info "Updated README.md"
    fi
    
    # Commit updates if any
    if ! git diff --quiet; then
        git add .
        git commit -m "📝 Update repository URLs in deployment scripts"
        git push origin "$BRANCH_NAME"
        log_success "Repository URLs updated and pushed"
    fi
}

# Show final information
show_final_info() {
    echo ""
    echo "🎉 Repository setup completed!"
    echo "================================"
    log_info "Repository: $REPO_URL"
    log_info "Branch: $BRANCH_NAME"
    echo ""
    
    echo "📋 Next steps:"
    echo "1. View your repository: ${REPO_URL/.git/}"
    echo "2. Clone on other machines:"
    echo "   git clone $REPO_URL"
    echo ""
    
    echo "🚀 Deployment commands:"
    echo "# Deploy to remote server"
    echo "./deploy.sh --host YOUR_SERVER_IP --method git --prod"
    echo ""
    echo "# Deploy via Docker"
    echo "./deploy.sh --host YOUR_SERVER_IP --method docker --registry $GITHUB_USERNAME"
    echo ""
    
    echo "📚 Documentation:"
    echo "• README.md - Project overview"  
    echo "• DEPLOYMENT_GUIDE.md - Deployment instructions"
    echo "• DOCKER_README.md - Docker setup guide"
    echo ""
    
    echo "🌐 After deployment, access at:"
    echo "• http://your-server/docs - API documentation"
    echo "• http://your-server/health - Health check"
    echo "• http://your-server/mcp/tools - MCP tools list"
    echo ""
}

# Main execution
main() {
    echo "🌤️ TMD Weather MCP Server - Git Repository Setup"
    echo "=================================================="
    
    check_prerequisites
    determine_repo_url
    init_git_repo
    create_gitkeep_files
    
    if [[ "$REPO_CREATED" != "true" ]]; then
        create_github_repo
    fi
    
    add_and_commit
    setup_remote_and_push
    update_deployment_scripts
    show_final_info
}

# Run main function
main "$@"
