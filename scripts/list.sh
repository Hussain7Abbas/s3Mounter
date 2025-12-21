#!/bin/bash

# List all configured S3 mounts

source "$(dirname "$(readlink -f "$0")")/utils.sh"

echo "=== Configured S3 Mounts ==="
echo ""

config_files=$(get_config_files)

if [ -z "$config_files" ]; then
    echo "[!] No configurations found."
    echo "[!] Use option 2 (Create) to add a new configuration."
    exit 0
fi

count=0
while IFS= read -r config_file; do
    count=$((count + 1))
    config_name=$(get_config_name "$config_file")
    
    if load_config "$config_file"; then
        MOUNT_PATH="/mnt/$BUCKET_NAME"
        echo "[$count] Configuration: $config_name"
        echo "    Bucket: $BUCKET_NAME"
        echo "    Mount Path: $MOUNT_PATH"
        echo "    Region: ${REGION:-$(echo $REGION_URL | sed 's|https://\([^.]*\)\.your-objectstorage\.com|\1|')}"
        
        # Check if currently mounted
        if mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
            echo "    Status: MOUNTED"
        else
            echo "    Status: NOT MOUNTED"
        fi
        echo ""
    fi
done <<< "$config_files"

echo "Total configurations: $count"

