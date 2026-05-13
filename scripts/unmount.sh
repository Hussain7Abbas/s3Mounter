#!/bin/bash

# Unmount an S3 bucket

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
    echo "=== Unmount S3 Bucket ==="
    echo ""

    config_names=$(get_config_names)

    if [ -z "$config_names" ]; then
        echo "[!] No configurations found."
        exit 0
    fi

    # Show mounted configurations
    echo "Mounted configurations:"
    count=0
    declare -a config_array
    while IFS= read -r config_name; do
        if load_config "$config_name"; then
            MOUNT_PATH="$(mount_path_for_bucket "$BUCKET_NAME")"
            if is_dir_mountpoint "$MOUNT_PATH"; then
                count=$((count + 1))
                config_array[$count]="$config_name"
                echo "  [$count] $config_name (Bucket: $BUCKET_NAME, Path: $MOUNT_PATH)"
            fi
        fi
    done <<< "$config_names"

    if [ $count -eq 0 ]; then
        echo "[!] No mounted configurations found."
        exit 0
    fi

    echo ""
    read -p "Enter configuration number to unmount (1-$count): " selection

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

# Unmount
echo "[+] Unmounting $MOUNT_PATH..."
sudo umount "$MOUNT_PATH"

if [ $? -eq 0 ]; then
    echo "[SUCCESS] Bucket unmounted from $MOUNT_PATH"

    # Remove the mount directory
    if [ -d "$MOUNT_PATH" ]; then
        echo "[+] Removing directory $MOUNT_PATH..."
        sudo rmdir "$MOUNT_PATH" 2>/dev/null
        if [ $? -eq 0 ]; then
            echo "[+] Directory removed"
        else
            echo "[!] Could not remove directory (may not be empty or in use)"
        fi
    fi
else
    echo "[ERROR] Failed to unmount. It may already be unmounted or in use."
    exit 1
fi
