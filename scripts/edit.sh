#!/bin/bash

# Edit an S3 mount configuration

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
export ROOT_DIR
BUCKETS_CONF="${BUCKETS_CONF:-$ROOT_DIR/buckets.conf}"
export BUCKETS_CONF

# shellcheck source=utils.sh
source "$SCRIPTS_DIR/utils.sh"

CONFIG_NAME="$1"

if [ -z "$CONFIG_NAME" ]; then
    echo "[ERROR] Missing configuration name parameter"
    exit 1
fi

# Load existing configuration
if ! load_config "$CONFIG_NAME"; then
    exit 1
fi

echo "=== Edit S3 Mount Configuration: $CONFIG_NAME ==="
echo ""
echo "Leave field empty to keep current value."
echo ""

# Get current values or prompt for new ones
read -p "Enter Hetzner Access Key [current: ${ACCESS_KEY:0:10}...]: " NEW_ACCESS_KEY
read -p "Enter Hetzner Secret Key [current: ${SECRET_KEY:0:10}...]: " NEW_SECRET_KEY
read -p "Enter Bucket Name [current: $BUCKET_NAME]: " NEW_BUCKET_NAME
read -p "Enter Region (nbg1, fsn1, or hel1) [current: $REGION]: " NEW_REGION

# Use new values if provided, otherwise keep old ones
ACCESS_KEY=${NEW_ACCESS_KEY:-$ACCESS_KEY}
SECRET_KEY=${NEW_SECRET_KEY:-$SECRET_KEY}
BUCKET_NAME=${NEW_BUCKET_NAME:-$BUCKET_NAME}
REGION=${NEW_REGION:-$REGION}

MOUNT_PATH="$(mount_path_for_bucket "$BUCKET_NAME")"

# Validate region if changed
if [ -n "$NEW_REGION" ] && [[ ! "$REGION" =~ ^(nbg1|fsn1|hel1)$ ]]; then
    echo "[ERROR] Invalid region. Must be nbg1, fsn1, or hel1"
    exit 1
fi

# Validate inputs
if [ -z "$ACCESS_KEY" ] || [ -z "$SECRET_KEY" ] || [ -z "$BUCKET_NAME" ] || [ -z "$REGION" ]; then
    echo "[ERROR] Access Key, Secret Key, Bucket Name, and Region are required"
    exit 1
fi

# Validate region if changed
if [[ ! "$REGION" =~ ^(nbg1|fsn1|hel1)$ ]]; then
    echo "[ERROR] Invalid region. Must be nbg1, fsn1, or hel1"
    exit 1
fi

# Remove old entry and add updated one
remove_config_from_file "$CONFIG_NAME"

# Append updated configuration
cat <<EOF >> "$BUCKETS_CONF"
[$CONFIG_NAME]
ACCESS_KEY=$ACCESS_KEY
SECRET_KEY=$SECRET_KEY
BUCKET_NAME=$BUCKET_NAME
REGION=$REGION
REGION_URL=https://$REGION.your-objectstorage.com
MOUNT_PATH=$MOUNT_PATH

EOF

echo "[+] Configuration updated in $BUCKETS_CONF"

# Update password file if credentials changed
if [ -n "$NEW_ACCESS_KEY" ] || [ -n "$NEW_SECRET_KEY" ]; then
    setup_passwd_file "$ACCESS_KEY" "$SECRET_KEY"
    echo "[+] Updated s3fs password file"
fi

echo ""
echo "[SUCCESS] Configuration '$CONFIG_NAME' updated successfully!"
