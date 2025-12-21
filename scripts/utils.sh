#!/bin/bash

# Shared utilities for s3Mounter scripts

CONFIGS_DIR="$(dirname "$(dirname "$(readlink -f "$0")")")/configs"
SCRIPTS_DIR="$(dirname "$(readlink -f "$0")")"

# Load configuration from a config file
load_config() {
    local config_file="$1"
    if [ ! -f "$config_file" ]; then
        echo "[ERROR] Configuration file not found: $config_file"
        return 1
    fi
    
    source "$config_file"
    
    # Extract region from REGION_URL if not set
    if [ -z "$REGION" ] && [ -n "$REGION_URL" ]; then
        REGION=$(echo "$REGION_URL" | sed -n 's|https://\([^.]*\)\.your-objectstorage\.com|\1|p')
    fi
    
    return 0
}

# Check if s3fs-fuse is installed
check_s3fs_installed() {
    if ! rpm -q s3fs-fuse &> /dev/null; then
        echo "[!] s3fs-fuse not found. Installing via DNF..."
        sudo dnf install -y s3fs-fuse
        if [ $? -ne 0 ]; then
            echo "[ERROR] Failed to install s3fs-fuse"
            return 1
        fi
    fi
    return 0
}

# Setup s3fs password file
setup_passwd_file() {
    local access_key="$1"
    local secret_key="$2"
    
    echo "$access_key:$secret_key" | sudo tee /etc/passwd-s3fs > /dev/null
    sudo chmod 600 /etc/passwd-s3fs
}

# Get list of all configuration files
get_config_files() {
    if [ ! -d "$CONFIGS_DIR" ]; then
        return 1
    fi
    find "$CONFIGS_DIR" -name "*.conf" -type f 2>/dev/null
}

# Get configuration name from file path
get_config_name() {
    local config_file="$1"
    basename "$config_file" .conf
}

