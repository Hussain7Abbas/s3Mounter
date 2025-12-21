#!/bin/bash

# Check and install dependencies before showing the menu
# This script runs as the original user but installs packages as root

check_dependencies() {
    echo "=== Checking Dependencies ==="
    echo ""
    
    # Store original user info
    ORIGINAL_USER=$(whoami)
    ORIGINAL_UID=$(id -u)
    ORIGINAL_GID=$(id -g)
    
    # Check if s3fs-fuse is installed
    if rpm -q s3fs-fuse &> /dev/null; then
        echo "[+] s3fs-fuse is already installed"
        return 0
    fi
    
    echo "[!] s3fs-fuse is not installed"
    echo "[+] Installing s3fs-fuse as root..."
    
    # Install as root using sudo
    if sudo dnf install -y s3fs-fuse; then
        echo "[SUCCESS] s3fs-fuse installed successfully"
        
        # Verify we're back to the original user
        if [ "$(whoami)" = "$ORIGINAL_USER" ]; then
            echo "[+] Running as original user: $ORIGINAL_USER"
        fi
        
        return 0
    else
        echo "[ERROR] Failed to install s3fs-fuse"
        echo "[ERROR] Please install it manually: sudo dnf install -y s3fs-fuse"
        return 1
    fi
}

# If script is executed directly (not sourced), run the function
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    # Script is being executed directly
    check_dependencies
    exit $?
fi
# If sourced, just define the function (don't run it automatically)

