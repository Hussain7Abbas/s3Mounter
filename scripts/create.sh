#!/bin/bash

# Create a new S3 mount configuration

source "$(dirname "$(readlink -f "$0")")/utils.sh"

echo "=== Create New S3 Mount Configuration ==="
echo ""

# Collect configuration details
read -p "Enter configuration name (e.g., mybucket): " CONFIG_NAME
if [ -z "$CONFIG_NAME" ]; then
    echo "[ERROR] Configuration name cannot be empty"
    exit 1
fi

CONFIG_FILE="$CONFIGS_DIR/${CONFIG_NAME}.conf"

# Check if config already exists
if [ -f "$CONFIG_FILE" ]; then
    read -p "Configuration '$CONFIG_NAME' already exists. Overwrite? (y/N): " overwrite
    if [ "$overwrite" != "y" ] && [ "$overwrite" != "Y" ]; then
        echo "[!] Cancelled."
        exit 0
    fi
fi

read -p "Enter Hetzner Access Key: " ACCESS_KEY
read -p "Enter Hetzner Secret Key: " SECRET_KEY
read -p "Enter Bucket Name: " BUCKET_NAME
read -p "Enter Region (nbg1, fsn1, or hel1): " REGION
read -p "Enter Mount Path (e.g., /mnt/mybucket): " MOUNT_PATH

# Validate inputs
if [ -z "$ACCESS_KEY" ] || [ -z "$SECRET_KEY" ] || [ -z "$BUCKET_NAME" ] || [ -z "$REGION" ] || [ -z "$MOUNT_PATH" ]; then
    echo "[ERROR] All fields are required"
    exit 1
fi

# Validate region
if [[ ! "$REGION" =~ ^(nbg1|fsn1|hel1)$ ]]; then
    echo "[ERROR] Invalid region. Must be nbg1, fsn1, or hel1"
    exit 1
fi

# Save configuration
cat <<EOF > "$CONFIG_FILE"
# Hetzner S3 Configuration - $(date)
CONFIG_NAME=$CONFIG_NAME
ACCESS_KEY=$ACCESS_KEY
SECRET_KEY=$SECRET_KEY
BUCKET_NAME=$BUCKET_NAME
REGION=$REGION
REGION_URL=https://$REGION.your-objectstorage.com
MOUNT_PATH=$MOUNT_PATH
EOF

echo "[+] Configuration saved to $CONFIG_FILE"

# Check and install s3fs-fuse
if ! check_s3fs_installed; then
    exit 1
fi

# Setup password file
setup_passwd_file "$ACCESS_KEY" "$SECRET_KEY"
echo "[+] Updated s3fs password file"

# Create mount point
if [ ! -d "$MOUNT_PATH" ]; then
    sudo mkdir -p "$MOUNT_PATH"
    echo "[+] Created directory $MOUNT_PATH"
fi

CURRENT_USER=$(whoami)
sudo chown "$CURRENT_USER:$CURRENT_USER" "$MOUNT_PATH"
echo "[+] Set ownership of $MOUNT_PATH to $CURRENT_USER"

echo ""
echo "[SUCCESS] Configuration '$CONFIG_NAME' created successfully!"
echo "[!] Use option 4 (Mount) to mount this bucket."

