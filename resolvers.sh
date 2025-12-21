#!/bin/bash

# Resolver Manager v1.0
# Smart self-managing resolver update system

VERSION="1.0"
INSTALL_PATH="/bin/resolvers"
CONFIG_DIR="$HOME/.config/resolvers"
TEMP_FILE="$CONFIG_DIR/resolver_tmp.txt"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

# Function to check if running as root for /bin installation
check_permissions() {
    if [[ $EUID -ne 0 ]] && [[ ! -w "/bin" ]]; then
        print_error "Need write permission to /bin. Run with sudo or as root."
        exit 1
    fi
}

# Function to self-install to /bin
self_install() {
    local current_script="$0"
    local script_name=$(basename "$current_script")
    
    # Check if already installed
    if [[ -f "$INSTALL_PATH" ]] && [[ "$current_script" != "$INSTALL_PATH" ]]; then
        print_status "Checking installed version..."
        local installed_version=$($INSTALL_PATH --version 2>/dev/null)
        
        if [[ "$installed_version" == "$VERSION" ]]; then
            print_success "Version $VERSION already installed at $INSTALL_PATH"
            return 0
        else
            print_warning "Updating from version $installed_version to $VERSION"
            rm -f "$INSTALL_PATH"
        fi
    fi
    
    # Install to /bin if not already there
    if [[ "$current_script" != "$INSTALL_PATH" ]]; then
        print_status "Installing to $INSTALL_PATH..."
        check_permissions
        
        # Copy script to /bin with proper permissions
        cp "$current_script" "$INSTALL_PATH"
        chmod +x "$INSTALL_PATH"
        
        if [[ -f "$INSTALL_PATH" ]]; then
            print_success "Successfully installed to $INSTALL_PATH"
            print_status "You can now run 'resolvers' from anywhere"
            
            # Clean up old versions if they exist
            if [[ -f "$HOME/$script_name" ]] && [[ "$current_script" == "$HOME/$script_name" ]]; then
                rm -f "$HOME/$script_name"
                print_success "Cleaned up old version from $HOME"
            fi
            
            return 0
        else
            print_error "Installation failed"
            exit 1
        fi
    fi
    
    return 0
}

# Function to check network connectivity
check_network() {
    if ! ping -c 1 github.com &>/dev/null; then
        print_error "No internet connection. Cannot download resolvers."
        exit 1
    fi
}

# Function to download resolvers
download_resolvers() {
    local urls=(
        "https://raw.githubusercontent.com/trickest/resolvers/refs/heads/main/resolvers.txt"
        "https://raw.githubusercontent.com/trickest/resolvers/refs/heads/main/resolvers-trusted.txt"
    )
    
    local files=(
        "$CONFIG_DIR/resolvers.txt"
        "$CONFIG_DIR/resolvers-trusted.txt"
    )
    
    print_status "Downloading resolver lists..."
    
    for i in "${!urls[@]}"; do
        local url="${urls[$i]}"
        local file="${files[$i]}"
        
        if wget -q --show-progress "$url" -O "$file"; then
            print_success "Downloaded: $(basename "$file")"
        else
            print_error "Failed to download: $(basename "$file")"
            return 1
        fi
    done
    
    return 0
}

# Function to merge and deduplicate resolvers
merge_resolvers() {
    print_status "Merging and deduplicating resolver lists..."
    
    # Create temporary merge file
    > "$TEMP_FILE"
    
    # Process each file
    for file in "$CONFIG_DIR"/resolvers*.txt; do
        if [[ -f "$file" ]]; then
            print_status "Processing $(basename "$file")..."
            cat "$file" | grep -v '^#' | grep -v '^$' | sort -u >> "$TEMP_FILE"
        fi
    done
    
    # Final deduplication and sorting
    if [[ -f "$TEMP_FILE" ]]; then
        sort -u "$TEMP_FILE" > "$CONFIG_DIR/resolver.txt"
        rm -f "$TEMP_FILE"
        
        local count=$(wc -l < "$CONFIG_DIR/resolver.txt")
        print_success "Merged $count unique resolvers into resolver.txt"
        return 0
    else
        print_error "Failed to create merged resolver file"
        return 1
    fi
}

# Function to verify downloads
verify_downloads() {
    local files=(
        "$CONFIG_DIR/resolvers.txt"
        "$CONFIG_DIR/resolvers-trusted.txt"
        "$CONFIG_DIR/resolver.txt"
    )
    
    print_status "Verifying downloads..."
    
    for file in "${files[@]}"; do
        if [[ -f "$file" ]]; then
            local count=$(wc -l < "$file")
            if [[ $count -gt 0 ]]; then
                print_success "$(basename "$file"): $count entries"
            else
                print_error "$(basename "$file"): Empty file"
                return 1
            fi
        else
            print_error "$(basename "$file"): File not found"
            return 1
        fi
    done
    
    return 0
}

# Function to show usage
show_usage() {
    echo "Resolver Manager v$VERSION"
    echo "Usage: $0 [OPTIONS]"
    echo
    echo "Options:"
    echo "  --install     Install to /bin (requires sudo)"
    echo "  --version     Show version"
    echo "  --help        Show this help"
    echo
    echo "No options: Update resolver lists"
}

# Function to show status
show_status() {
    echo "Resolver Manager v$VERSION"
    echo "Install Path: $INSTALL_PATH"
    echo "Config Directory: $CONFIG_DIR"
    echo
    if [[ -d "$CONFIG_DIR" ]]; then
        echo "Current Resolver Files:"
        ls -lh "$CONFIG_DIR"/*.txt 2>/dev/null | awk '{print "  " $9 ": " $5}'
    fi
}

# Main function
main() {
    # Parse command line arguments
    case "$1" in
        --version)
            echo "$VERSION"
            exit 0
            ;;
        --help)
            show_usage
            exit 0
            ;;
        --install)
            self_install
            exit 0
            ;;
        --status)
            show_status
            exit 0
            ;;
        "")
            # Normal operation - update resolvers
            ;;
        *)
            print_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
    esac
    
    # Self-install if not already in /bin
    if [[ "$0" != "$INSTALL_PATH" ]]; then
        print_status "Checking installation status..."
        if [[ ! -f "$INSTALL_PATH" ]]; then
            print_warning "Not installed system-wide. Installing..."
            self_install
        fi
    fi
    
    print_status "Starting Resolver Manager v$VERSION"
    
    # Check network connectivity
    check_network
    
    # Create config directory
    mkdir -p "$CONFIG_DIR"
    
    # Clean old files
    rm -f "$CONFIG_DIR"/*.txt
    
    # Download resolver lists
    if download_resolvers; then
        # Merge and deduplicate
        if merge_resolvers; then
            # Verify downloads
            if verify_downloads; then
                print_success "All operations completed successfully!"
                echo
                print_status "Resolvers downloaded and configured:"
                print_status "~/.config/resolvers/resolvers.txt"
                print_status "~/.config/resolvers/resolvers-trusted.txt"
                print_status "~/.config/resolvers/resolver.txt"
                echo
                print_success "Total unique resolvers: $(wc -l < "$CONFIG_DIR/resolver.txt")"
            else
                print_error "Verification failed"
                exit 1
            fi
        else
            print_error "Merge failed"
            exit 1
        fi
    else
        print_error "Download failed"
        exit 1
    fi
}

# Run main function
main "$@"
