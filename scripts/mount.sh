#!/bin/bash

# Mount an S3 bucket

source "$(dirname "$(readlink -f "$0")")/utils.sh"

echo "=== Mount S3 Bucket ==="
echo ""

config_files=$(get_config_files)

if [ -z "$config_files" ]; then
    echo "[!] No configurations found."
    echo "[!] Use option 2 (Create) to add a new configuration first."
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
        echo "  [$count] $config_name (Bucket: $BUCKET_NAME, Path: $MOUNT_PATH, Status: $mount_status)"
    fi
done <<< "$config_files"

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

selected_config="${config_array[$selection]}"

# Load configuration
if ! load_config "$selected_config"; then
    exit 1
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
echo "[+] Mounting $BUCKET_NAME to $MOUNT_PATH..."
sudo s3fs "$BUCKET_NAME" "$MOUNT_PATH" \
  -o url="$REGION_URL" \
  -o passwd_file=/etc/passwd-s3fs \
  -o uid="$CURRENT_UID" \
  -o gid="$CURRENT_GID" \
  -o allow_other \
  -o use_path_request_style \
  -o use_cache=/tmp/s3fs_cache \
  -o nonempty

if [ $? -eq 0 ]; then
    echo "[SUCCESS] Bucket mounted at $MOUNT_PATH"
    
    # Add to /etc/fstab for automatic mounting on boot
    FSTAB_ENTRY="$BUCKET_NAME $MOUNT_PATH fuse.s3fs _netdev,url=$REGION_URL,passwd_file=/etc/passwd-s3fs,uid=$CURRENT_UID,gid=$CURRENT_GID,allow_other,use_path_request_style,use_cache=/tmp/s3fs_cache,nonempty 0 0"
    
    # Check if entry already exists
    if grep -q "$MOUNT_PATH.*fuse.s3fs" /etc/fstab 2>/dev/null; then
        echo "[!] fstab entry for $MOUNT_PATH already exists."
    else
        echo "[+] Adding entry to /etc/fstab for automatic mounting..."
        echo "$FSTAB_ENTRY" | sudo tee -a /etc/fstab > /dev/null
        echo "[SUCCESS] Added to /etc/fstab. The mount will be available on system boot."
    fi
else
    echo "[ERROR] Mounting failed. Check credentials/endpoint."
    exit 1
fi

