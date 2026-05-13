#!/bin/bash

# Create a new S3 mount configuration

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
export ROOT_DIR
BUCKETS_CONF="${BUCKETS_CONF:-$ROOT_DIR/buckets.conf}"
export BUCKETS_CONF

# shellcheck source=utils.sh
source "$SCRIPTS_DIR/utils.sh"

echo "=== Create New S3 Mount Configuration ==="
echo ""

# Collect configuration details
read -p "Enter configuration name (e.g., mybucket): " CONFIG_NAME
if [ -z "$CONFIG_NAME" ]; then
    echo "[ERROR] Configuration name cannot be empty"
    exit 1
fi

# Check if config already exists
if [ -f "$BUCKETS_CONF" ] && grep -q "^\[${CONFIG_NAME}\]$" "$BUCKETS_CONF"; then
    read -p "Configuration '$CONFIG_NAME' already exists. Overwrite? (y/N): " overwrite
    if [ "$overwrite" != "y" ] && [ "$overwrite" != "Y" ]; then
        echo "[!] Cancelled."
        exit 0
    fi
    # Remove existing entry
    remove_config_from_file "$CONFIG_NAME"
fi

read -p "Enter Hetzner Access Key: " ACCESS_KEY
read -p "Enter Hetzner Secret Key: " SECRET_KEY
read -p "Enter Bucket Name: " BUCKET_NAME
read -p "Enter Region (nbg1, fsn1, or hel1): " REGION

# Validate inputs
if [ -z "$ACCESS_KEY" ] || [ -z "$SECRET_KEY" ] || [ -z "$BUCKET_NAME" ] || [ -z "$REGION" ]; then
    echo "[ERROR] All fields are required"
    exit 1
fi

MOUNT_PATH="$(mount_path_for_bucket "$BUCKET_NAME")"

# Validate region
if [[ ! "$REGION" =~ ^(nbg1|fsn1|hel1)$ ]]; then
    echo "[ERROR] Invalid region. Must be nbg1, fsn1, or hel1"
    exit 1
fi

# Append configuration to buckets.conf
if [ ! -f "$BUCKETS_CONF" ]; then
    touch "$BUCKETS_CONF"
fi

cat <<EOF >> "$BUCKETS_CONF"
[$CONFIG_NAME]
ACCESS_KEY=$ACCESS_KEY
SECRET_KEY=$SECRET_KEY
BUCKET_NAME=$BUCKET_NAME
REGION=$REGION
REGION_URL=https://$REGION.your-objectstorage.com
MOUNT_PATH=$MOUNT_PATH

EOF

echo "[+] Configuration saved to $BUCKETS_CONF"

# Check and install s3fs stack
if ! check_s3fs_installed; then
    exit 1
fi

# Setup password file
setup_passwd_file "$ACCESS_KEY" "$SECRET_KEY"
echo "[+] Updated s3fs password file"

echo ""
echo "[SUCCESS] Configuration '$CONFIG_NAME' created successfully!"
echo "[!] You can now mount this bucket from the main menu."
