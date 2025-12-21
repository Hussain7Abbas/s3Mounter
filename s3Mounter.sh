#!/bin/bash

# Define local config file path
CONFIG_FILE="s3_mount_config.conf"

echo "--- Fedora: Hetzner Object Storage Setup ---"

# 1. Collect Credentials and Configuration
read -p "Enter Hetzner Access Key: " ACCESS_KEY
read -p "Enter Hetzner Secret Key: " SECRET_KEY
read -p "Enter Bucket Name: " BUCKET_NAME
read -p "Enter Region (nbg1, fsn1, or hel1): " REGION
read -p "Enter Mount Path (e.g., /mnt/mybucket): " MOUNT_PATH

# 2. Save to local config file for future use
cat <<EOF > "$CONFIG_FILE"
# Hetzner S3 Configuration - $(date)
ACCESS_KEY=$ACCESS_KEY
SECRET_KEY=$SECRET_KEY
BUCKET_NAME=$BUCKET_NAME
REGION_URL=https://$REGION.your-objectstorage.com
MOUNT_PATH=$MOUNT_PATH
EOF

echo "[+] Configuration saved to $CONFIG_FILE"

# 3. Install s3fs-fuse on Fedora
if ! rpm -q s3fs-fuse &> /dev/null; then
    echo "[!] s3fs-fuse not found. Installing via DNF..."
    sudo dnf install -y s3fs-fuse
fi

# 4. Create s3fs password file
echo "$ACCESS_KEY:$SECRET_KEY" | sudo tee /etc/passwd-s3fs > /dev/null
sudo chmod 600 /etc/passwd-s3fs

# 5. Get current user UID and GID for permissions
CURRENT_UID=$(id -u)
CURRENT_GID=$(id -g)
CURRENT_USER=$(whoami)

# 6. Create Mount Point with current user ownership
if [ ! -d "$MOUNT_PATH" ]; then
    sudo mkdir -p "$MOUNT_PATH"
    echo "[+] Created directory $MOUNT_PATH"
fi
sudo chown "$CURRENT_USER:$CURRENT_USER" "$MOUNT_PATH"
echo "[+] Set ownership of $MOUNT_PATH to $CURRENT_USER"

# 7. Mount the Bucket with current user permissions
echo "[+] Mounting $BUCKET_NAME to $MOUNT_PATH..."
sudo s3fs "$BUCKET_NAME" "$MOUNT_PATH" \
  -o url="https://$REGION.your-objectstorage.com" \
  -o passwd_file=/etc/passwd-s3fs \
  -o uid="$CURRENT_UID" \
  -o gid="$CURRENT_GID" \
  -o allow_other \
  -o use_path_request_style \
  -o use_cache=/tmp/s3fs_cache \
  -o nonempty

if [ $? -eq 0 ]; then
    echo "[SUCCESS] Bucket mounted at $MOUNT_PATH"
    
    # 8. Add to /etc/fstab for automatic mounting on boot
    FSTAB_ENTRY="$BUCKET_NAME $MOUNT_PATH fuse.s3fs _netdev,url=https://$REGION.your-objectstorage.com,passwd_file=/etc/passwd-s3fs,uid=$CURRENT_UID,gid=$CURRENT_GID,allow_other,use_path_request_style,use_cache=/tmp/s3fs_cache,nonempty 0 0"
    
    # Check if entry already exists
    if grep -q "$MOUNT_PATH.*fuse.s3fs" /etc/fstab 2>/dev/null; then
        echo "[!] fstab entry for $MOUNT_PATH already exists. Skipping fstab update."
    else
        echo "[+] Adding entry to /etc/fstab for automatic mounting..."
        echo "$FSTAB_ENTRY" | sudo tee -a /etc/fstab > /dev/null
        echo "[SUCCESS] Added to /etc/fstab. The mount will be available on system boot."
    fi
else
    echo "[ERROR] Mounting failed. Check credentials/endpoint."
    exit 1
fi
