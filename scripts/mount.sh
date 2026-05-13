#!/bin/bash

# Mount an S3 bucket

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
export ROOT_DIR
BUCKETS_CONF="${BUCKETS_CONF:-$ROOT_DIR/buckets.conf}"
export BUCKETS_CONF

# shellcheck source=utils.sh
source "$SCRIPTS_DIR/utils.sh"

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
            MOUNT_PATH="$(mount_path_for_bucket "$BUCKET_NAME")"
            mount_status="NOT MOUNTED"
            if is_dir_mountpoint "$MOUNT_PATH"; then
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

    MOUNT_PATH="$(mount_path_for_bucket "$BUCKET_NAME")"
fi

# Check if already mounted
if is_dir_mountpoint "$MOUNT_PATH"; then
    echo "[!] Bucket is already mounted at $MOUNT_PATH"
    exit 0
fi

# Check and install s3fs stack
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
CURRENT_USER=$(whoami)
sudo chown "$CURRENT_USER:$CURRENT_USER" "$MOUNT_PATH"

# Mount the bucket (no allow_other — not supported cleanly on typical macFUSE setups)
MOUNT_OPTIONS="url=$REGION_URL,passwd_file=/etc/passwd-s3fs,uid=$CURRENT_UID,gid=$CURRENT_GID,use_path_request_style,use_cache=/tmp/s3fs_cache,nonempty"

echo "[+] Mounting $BUCKET_NAME to $MOUNT_PATH..."
sudo s3fs "$BUCKET_NAME" "$MOUNT_PATH" -o "$MOUNT_OPTIONS"

if [ $? -eq 0 ]; then
    echo "[SUCCESS] Bucket mounted at $MOUNT_PATH (temporary mount)"

    echo "[+] Opening directory..."
    open "$MOUNT_PATH" 2>/dev/null &
else
    echo "[ERROR] Mounting failed. Check credentials/endpoint."
    exit 1
fi
