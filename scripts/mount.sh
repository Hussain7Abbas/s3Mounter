#!/bin/bash

# Mount an S3 bucket

source "$(dirname "$(readlink -f "$0")")/utils.sh"

# Check if called with parameters
if [ -n "$1" ] && [ -n "$2" ]; then
    CONFIG_NAME="$1"
    MOUNT_PATH="$2"
    
    if ! load_config "$CONFIG_NAME"; then
        exit 1
    fi
else
    # Interactive mode
    echo "=== Mount S3 Bucket ==="
    echo ""
    
    config_names=$(get_config_names)
    
    if [ -z "$config_names" ]; then
        echo "[!] No configurations found."
        exit 0
    fi
    
    # Show available configurations
    echo "Available configurations:"
    count=0
    declare -a config_array
    while IFS= read -r config_name; do
        count=$((count + 1))
        config_array[$count]="$config_name"
        
        if load_config "$config_name"; then
            MOUNT_PATH="/mnt/$BUCKET_NAME"
            mount_status="NOT MOUNTED"
            if mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
                mount_status="MOUNTED"
            fi
            echo "  [$count] $config_name (Bucket: $BUCKET_NAME, Path: $MOUNT_PATH, Status: $mount_status)"
        fi
    done <<< "$config_names"
    
    if [ $count -eq 0 ]; then
        echo "[!] No configurations available."
        exit 0
    fi
    
    echo ""
    read -p "Enter configuration number to mount (1-$count): " selection
    
    if ! [[ "$selection" =~ ^[0-9]+$ ]] || [ "$selection" -lt 1 ] || [ "$selection" -gt $count ]; then
        echo "[ERROR] Invalid selection"
        exit 1
    fi
    
    CONFIG_NAME="${config_array[$selection]}"
    
    # Load configuration
    if ! load_config "$CONFIG_NAME"; then
        exit 1
    fi
    
    # Set mount path to /mnt/[bucket-name]
    MOUNT_PATH="/mnt/$BUCKET_NAME"
fi

# Check if already mounted
if mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
    echo "[!] Bucket is already mounted at $MOUNT_PATH"
    exit 0
fi

# Check and install s3fs-fuse
if ! check_s3fs_installed; then
    exit 1
fi

# Setup password file
setup_passwd_file "$ACCESS_KEY" "$SECRET_KEY"

# Ensure mount point exists and has correct ownership
if [ ! -d "$MOUNT_PATH" ]; then
    sudo mkdir -p "$MOUNT_PATH"
    echo "[+] Created directory $MOUNT_PATH"
fi

CURRENT_UID=$(id -u)
CURRENT_GID=$(id -g)
CURRENT_USER=$(whoami)
sudo chown "$CURRENT_USER:$CURRENT_USER" "$MOUNT_PATH"

# Mount the bucket
MOUNT_OPTIONS="url=$REGION_URL,passwd_file=/etc/passwd-s3fs,uid=$CURRENT_UID,gid=$CURRENT_GID,allow_other,use_path_request_style,use_cache=/tmp/s3fs_cache,nonempty"

echo "[+] Mounting $BUCKET_NAME to $MOUNT_PATH..."
sudo s3fs "$BUCKET_NAME" "$MOUNT_PATH" -o "$MOUNT_OPTIONS"

if [ $? -eq 0 ]; then
    echo "[SUCCESS] Bucket mounted at $MOUNT_PATH (temporary mount)"
    
    # Open the directory in file manager
    if command -v xdg-open &> /dev/null; then
        echo "[+] Opening directory..."
        xdg-open "$MOUNT_PATH" 2>/dev/null &
    elif command -v open &> /dev/null; then
        echo "[+] Opening directory..."
        open "$MOUNT_PATH" 2>/dev/null &
    else
        echo "[!] Could not open directory automatically. Navigate to: $MOUNT_PATH"
    fi
else
    echo "[ERROR] Mounting failed. Check credentials/endpoint."
    exit 1
fi

