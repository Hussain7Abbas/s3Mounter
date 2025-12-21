#!/bin/bash

# Shared utilities for s3Mounter scripts

# Load configuration from buckets.conf by config name
load_config() {
    local config_name="$1"
    if [ -z "$config_name" ]; then
        echo "[ERROR] Configuration name is required"
        return 1
    fi
    
    if [ ! -f "$BUCKETS_CONF" ]; then
        echo "[ERROR] Configuration file not found: $BUCKETS_CONF"
        return 1
    fi
    
    # Extract section for this config
    local in_section=false
    while IFS= read -r line || [ -n "$line" ]; do
        # Trim whitespace
        line="${line#"${line%%[![:space:]]*}"}"
        line="${line%"${line##*[![:space:]]}"}"
        
        # Skip comments and empty lines
        [[ "$line" =~ ^# ]] && continue
        [[ -z "$line" ]] && continue
        
        # Check if this is the section we're looking for
        if [[ "$line" == "[$config_name]" ]]; then
            in_section=true
            continue
        fi
        
        # If we hit another section, stop reading
        if [[ "$line" =~ ^\[.*\]$ ]] && [ "$in_section" = true ]; then
            break
        fi
        
        # Read key=value pairs in the section
        if [ "$in_section" = true ]; then
            # Use IFS to split on =, but only split once
            IFS='=' read -r key value <<< "$line" || true
            if [ -n "$key" ] && [ -n "$value" ]; then
                # Remove leading/trailing whitespace
                key="${key%"${key##*[![:space:]]}"}"
                key="${key#"${key%%[![:space:]]*}"}"
                value="${value%"${value##*[![:space:]]}"}"
                value="${value#"${value%%[![:space:]]*}"}"
                # Validate key is a valid identifier
                if [[ "$key" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
                    # Set and export the variable
                    eval "$key=\"\$value\""
                    export "$key"
                fi
            fi
        fi
    done < "$BUCKETS_CONF"
    
    if [ "$in_section" != true ]; then
        echo "[ERROR] Configuration '$config_name' not found"
        return 1
    fi
    
    # Set CONFIG_NAME
    export CONFIG_NAME="$config_name"
    
    # Extract region from REGION_URL if not set
    if [ -z "$REGION" ] && [ -n "$REGION_URL" ]; then
        REGION=$(echo "$REGION_URL" | sed -n 's|https://\([^.]*\)\.your-objectstorage\.com|\1|p')
        export REGION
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

# Get list of all configuration names from buckets.conf
get_config_names() {
    if [ ! -f "$BUCKETS_CONF" ]; then
        return 1
    fi
    
    grep -E '^\[.*\]$' "$BUCKETS_CONF" 2>/dev/null | sed 's/\[\(.*\)\]/\1/'
}

# Get list of all configuration names (for compatibility)
get_config_files() {
    get_config_names
}

# Remove a configuration section from buckets.conf
remove_config_from_file() {
    local config_name="$1"
    if [ ! -f "$BUCKETS_CONF" ]; then
        return 1
    fi
    
    # Create temp file
    local temp_file=$(mktemp)
    local in_section=false
    local skip_section=false
    
    while IFS= read -r line || [ -n "$line" ]; do
        # Check if this is the section to remove
        if [[ "$line" =~ ^\[${config_name}\]$ ]]; then
            skip_section=true
            in_section=true
            continue
        fi
        
        # If we hit another section, stop skipping
        if [[ "$line" =~ ^\[.*\]$ ]]; then
            if [ "$skip_section" = true ]; then
                skip_section=false
            fi
            in_section=false
        fi
        
        # Write line if not in the section to skip
        if [ "$skip_section" != true ]; then
            echo "$line" >> "$temp_file"
        fi
    done < "$BUCKETS_CONF"
    
    mv "$temp_file" "$BUCKETS_CONF"
}

