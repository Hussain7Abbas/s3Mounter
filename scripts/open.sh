#!/bin/bash

# Open a mounted bucket directory

source "$(dirname "$(readlink -f "$0")")/utils.sh"

CONFIG_NAME="$1"
MOUNT_PATH="$2"

if [ -z "$CONFIG_NAME" ] || [ -z "$MOUNT_PATH" ]; then
    echo "[ERROR] Missing parameters"
    exit 1
fi

# Check if mounted
if ! mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
    echo "[ERROR] Bucket is not mounted at $MOUNT_PATH"
    exit 1
fi

# Open the directory in file manager
if command -v xdg-open &> /dev/null; then
    echo "[+] Opening $MOUNT_PATH..."
    xdg-open "$MOUNT_PATH" 2>/dev/null &
elif command -v open &> /dev/null; then
    echo "[+] Opening $MOUNT_PATH..."
    open "$MOUNT_PATH" 2>/dev/null &
else
    echo "[!] Could not open directory automatically."
    echo "[!] Navigate to: $MOUNT_PATH"
fi

