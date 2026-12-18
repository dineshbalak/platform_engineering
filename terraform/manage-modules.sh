#!/bin/bash
# Terraform Module Management CLI
# Usage: ./terraform/manage-modules.sh [command] [module_name]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
MODULES_DIR="$SCRIPT_DIR/modules"
CONFIG_FILE="$SCRIPT_DIR/modules-config.yaml"
API_URL="${API_URL:-http://localhost:8000}"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Helper functions
print_header() {
    echo -e "${BLUE}=== $1 ===${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

# Commands
cmd_help() {
    cat << EOF
Terraform Module Manager

Usage: ./manage-modules.sh [command] [options]

Commands:
  help              Show this help message
  
  list              List all configured modules
  
  fetch-all         Fetch all enabled modules
  fetch <name>      Fetch specific module
  
  status            Show status of all modules
  status <name>     Show status of specific module
  
  update <name>     Update specific module to latest version
  
  validate          Validate all modules are correctly fetched
  
  clean             Remove all downloaded modules
  
  init              Initialize modules directory structure

Examples:
  ./manage-modules.sh list
  ./manage-modules.sh fetch networking
  ./manage-modules.sh status identity
  ./manage-modules.sh validate
EOF
}

cmd_init() {
    print_header "Initializing Modules Directory"
    
    mkdir -p "$MODULES_DIR"
    mkdir -p "$MODULES_DIR"/.gitignore
    
    # Create .gitignore for modules
    cat > "$MODULES_DIR"/.gitignore << 'EOF'
# Terraform modules (downloaded from external sources)
*
!.gitignore
!*.tf
!*.json

# Keep custom local modules
!custom/
!local/
EOF
    
    print_success "Modules directory initialized at $MODULES_DIR"
    
    # Show configuration file
    if [ -f "$CONFIG_FILE" ]; then
        print_success "Configuration file found: $CONFIG_FILE"
    else
        print_warning "Configuration file not found: $CONFIG_FILE"
    fi
}

cmd_list() {
    print_header "Available Modules"
    
    if command -v curl &> /dev/null; then
        curl -s "$API_URL/api/v1/modules/list" | python3 -m json.tool || echo "API not available"
    else
        print_warning "curl not found, cannot fetch from API"
    fi
}

cmd_fetch_all() {
    print_header "Fetching All Modules"
    
    if command -v curl &> /dev/null; then
        response=$(curl -s -X POST "$API_URL/api/v1/modules/fetch-all")
        echo "$response" | python3 -m json.tool
        
        if echo "$response" | grep -q '"success".*true'; then
            print_success "All modules fetched successfully"
        else
            print_error "Some modules failed to fetch"
        fi
    else
        print_warning "curl not found, cannot fetch modules"
    fi
}

cmd_fetch() {
    local module_name=$1
    
    if [ -z "$module_name" ]; then
        print_error "Module name required"
        echo "Usage: ./manage-modules.sh fetch <module_name>"
        exit 1
    fi
    
    print_header "Fetching Module: $module_name"
    
    if command -v curl &> /dev/null; then
        response=$(curl -s -X POST "$API_URL/api/v1/modules/fetch/$module_name")
        echo "$response" | python3 -m json.tool
        
        if echo "$response" | grep -q '"success".*true'; then
            print_success "Module $module_name fetched successfully"
        else
            print_error "Failed to fetch module $module_name"
        fi
    else
        print_warning "curl not found, cannot fetch module"
    fi
}

cmd_status() {
    local module_name=$1
    
    print_header "Module Status"
    
    if [ -z "$module_name" ]; then
        # Show status for all modules
        if [ -f "$CONFIG_FILE" ]; then
            echo "Modules configured in $CONFIG_FILE:"
            echo ""
            
            # Extract module names from YAML
            grep "^  - name:" "$CONFIG_FILE" | sed 's/^  - name: /  - /' | sort
            
            echo ""
            print_warning "Use 'status <module_name>' for detailed info"
        fi
    else
        # Show status for specific module
        if command -v curl &> /dev/null; then
            response=$(curl -s "$API_URL/api/v1/modules/status/$module_name")
            echo "$response" | python3 -m json.tool
        else
            print_warning "curl not found, cannot get status"
        fi
    fi
}

cmd_update() {
    local module_name=$1
    
    if [ -z "$module_name" ]; then
        print_error "Module name required"
        echo "Usage: ./manage-modules.sh update <module_name>"
        exit 1
    fi
    
    print_header "Updating Module: $module_name"
    
    if command -v curl &> /dev/null; then
        response=$(curl -s -X PUT "$API_URL/api/v1/modules/update/$module_name")
        echo "$response" | python3 -m json.tool
        
        if echo "$response" | grep -q '"success".*true'; then
            print_success "Module $module_name updated successfully"
        else
            print_error "Failed to update module $module_name"
        fi
    else
        print_warning "curl not found, cannot update module"
    fi
}

cmd_validate() {
    print_header "Validating Modules"
    
    if command -v curl &> /dev/null; then
        response=$(curl -s -X POST "$API_URL/api/v1/modules/validate")
        echo "$response" | python3 -m json.tool
        
        if echo "$response" | grep -q '"all_valid".*true'; then
            print_success "All modules validated successfully"
        else
            print_warning "Some modules failed validation"
        fi
    else
        print_warning "curl not found, cannot validate modules"
    fi
}

cmd_clean() {
    print_header "Cleaning Modules"
    
    read -p "Are you sure you want to remove all downloaded modules? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if command -v curl &> /dev/null; then
            response=$(curl -s -X DELETE "$API_URL/api/v1/modules/cleanup")
            echo "$response" | python3 -m json.tool
            print_success "Modules cleaned up"
        else
            # Manual cleanup
            if [ -d "$MODULES_DIR" ]; then
                find "$MODULES_DIR" -mindepth 1 -maxdepth 1 -type d -exec rm -rf {} + 2>/dev/null || true
                print_success "Modules cleaned up locally"
            else
                print_warning "Modules directory does not exist"
            fi
        fi
    else
        print_warning "Cleanup cancelled"
    fi
}

# Main script logic
main() {
    local command=${1:-help}
    
    case "$command" in
        help)
            cmd_help
            ;;
        init)
            cmd_init
            ;;
        list)
            cmd_list
            ;;
        fetch-all)
            cmd_fetch_all
            ;;
        fetch)
            cmd_fetch "$2"
            ;;
        status)
            cmd_status "$2"
            ;;
        update)
            cmd_update "$2"
            ;;
        validate)
            cmd_validate
            ;;
        clean)
            cmd_clean
            ;;
        *)
            print_error "Unknown command: $command"
            echo ""
            cmd_help
            exit 1
            ;;
    esac
}

# Run main
main "$@"
