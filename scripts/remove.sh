#!/bin/bash

# Remove an S3 mount configuration

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
export ROOT_DIR
BUCKETS_CONF="${BUCKETS_CONF:-$ROOT_DIR/buckets.conf}"
export BUCKETS_CONF

# shellcheck source=utils.sh
source "$SCRIPTS_DIR/utils.sh"

# Check if called with parameter
if [ -n "$1" ]; then
    config_name="$1"
    if ! load_config "$config_name" 2>/dev/null; then
        echo "[ERROR] Configuration '$config_name' not found"
        exit 1
    fi
else
    # Interactive mode
    echo "=== Remove S3 Mount Configuration ==="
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
    while IFS= read -r config_name_item; do
        count=$((count + 1))
        config_array[$count]="$config_name_item"

        if load_config "$config_name_item"; then
            MOUNT_PATH="$(mount_path_for_bucket "$BUCKET_NAME")"
            mount_status="NOT MOUNTED"
            if is_dir_mountpoint "$MOUNT_PATH"; then
                mount_status="MOUNTED"
            fi
            echo "  [$count] $config_name_item (Bucket: $BUCKET_NAME, Status: $mount_status)"
        fi
    done <<< "$config_names"

    if [ $count -eq 0 ]; then
        echo "[!] No configurations available."
        exit 0
    fi

    echo ""
    read -p "Enter configuration number to remove (1-$count): " selection

    if ! [[ "$selection" =~ ^[0-9]+$ ]] || [ "$selection" -lt 1 ] || [ "$selection" -gt $count ]; then
        echo "[ERROR] Invalid selection"
        exit 1
    fi

    config_name="${config_array[$selection]}"
fi

# Load config to get mount path
if load_config "$config_name"; then
    MOUNT_PATH="$(mount_path_for_bucket "$BUCKET_NAME")"

    # Check if mounted
    if is_dir_mountpoint "$MOUNT_PATH"; then
        echo "[!] Configuration is currently mounted at $MOUNT_PATH"
        read -p "Unmount before removing? (y/N): " unmount_choice
        if [ "$unmount_choice" = "y" ] || [ "$unmount_choice" = "Y" ]; then
            sudo umount "$MOUNT_PATH" 2>/dev/null
            if [ $? -eq 0 ]; then
                echo "[+] Unmounted $MOUNT_PATH"
            else
                echo "[ERROR] Failed to unmount. Remove anyway? (y/N): "
                read force_remove
                if [ "$force_remove" != "y" ] && [ "$force_remove" != "Y" ]; then
                    echo "[!] Cancelled."
                    exit 0
                fi
            fi
        else
            echo "[!] Cannot remove mounted configuration. Please unmount first."
            exit 1
        fi
    fi
fi

# Remove config from buckets.conf
read -p "Remove configuration '$config_name'? (y/N): " confirm
if [ "$confirm" = "y" ] || [ "$confirm" = "Y" ]; then
    remove_config_from_file "$config_name"
    echo "[SUCCESS] Configuration '$config_name' removed."
else
    echo "[!] Cancelled."
fi
