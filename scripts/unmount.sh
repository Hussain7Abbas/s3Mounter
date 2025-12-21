#!/bin/bash

# Unmount an S3 bucket

source "$(dirname "$(readlink -f "$0")")/utils.sh"

echo "=== Unmount S3 Bucket ==="
echo ""

config_files=$(get_config_files)

if [ -z "$config_files" ]; then
    echo "[!] No configurations found."
    exit 0
fi

# Show mounted configurations
echo "Mounted configurations:"
count=0
declare -a config_array
while IFS= read -r config_file; do
    config_name=$(get_config_name "$config_file")
    
    if load_config "$config_file"; then
        MOUNT_PATH="/mnt/$BUCKET_NAME"
        if mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
            count=$((count + 1))
            config_array[$count]="$config_file"
            echo "  [$count] $config_name (Bucket: $BUCKET_NAME, Path: $MOUNT_PATH)"
        fi
    fi
done <<< "$config_files"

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

selected_config="${config_array[$selection]}"

# Load configuration
if ! load_config "$selected_config"; then
    exit 1
fi

# Set mount path to /mnt/[bucket-name]
MOUNT_PATH="/mnt/$BUCKET_NAME"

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

