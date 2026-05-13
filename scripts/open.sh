#!/bin/bash

# Open a mounted bucket directory

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
export ROOT_DIR
BUCKETS_CONF="${BUCKETS_CONF:-$ROOT_DIR/buckets.conf}"
export BUCKETS_CONF

# shellcheck source=utils.sh
source "$SCRIPTS_DIR/utils.sh"

CONFIG_NAME="$1"
MOUNT_PATH="$2"

if [ -z "$CONFIG_NAME" ] || [ -z "$MOUNT_PATH" ]; then
    echo "[ERROR] Missing parameters"
    exit 1
fi

# Check if mounted
if ! is_dir_mountpoint "$MOUNT_PATH"; then
    echo "[ERROR] Bucket is not mounted at $MOUNT_PATH"
    exit 1
fi

echo "[+] Opening $MOUNT_PATH..."
open "$MOUNT_PATH" 2>/dev/null &
