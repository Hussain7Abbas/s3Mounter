#!/bin/bash

# Remove an S3 mount configuration

source "$(dirname "$(readlink -f "$0")")/utils.sh"

echo "=== Remove S3 Mount Configuration ==="
echo ""

config_files=$(get_config_files)

if [ -z "$config_files" ]; then
    echo "[!] No configurations found."
    exit 0
fi

# Show available configurations
echo "Available configurations:"
count=0
declare -a config_array
while IFS= read -r config_file; do
    count=$((count + 1))
    config_name=$(get_config_name "$config_file")
    config_array[$count]="$config_file"
    
    if load_config "$config_file"; then
        mount_status="NOT MOUNTED"
        if mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
            mount_status="MOUNTED"
        fi
        echo "  [$count] $config_name (Bucket: $BUCKET_NAME, Status: $mount_status)"
    fi
done <<< "$config_files"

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

selected_config="${config_array[$selection]}"
config_name=$(get_config_name "$selected_config")

# Load config to get mount path
if load_config "$selected_config"; then
    # Check if mounted
    if mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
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
    
    # Remove fstab entry if exists
    if grep -q "$MOUNT_PATH.*fuse.s3fs" /etc/fstab 2>/dev/null; then
        echo "[+] Removing fstab entry..."
        sudo sed -i "\|$MOUNT_PATH.*fuse.s3fs|d" /etc/fstab
    fi
fi

# Remove config file
read -p "Remove configuration '$config_name'? (y/N): " confirm
if [ "$confirm" = "y" ] || [ "$confirm" = "Y" ]; then
    rm -f "$selected_config"
    echo "[SUCCESS] Configuration '$config_name' removed."
else
    echo "[!] Cancelled."
fi

