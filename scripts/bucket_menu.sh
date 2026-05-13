#!/bin/bash

# Show bucket-specific action menu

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

if ! load_config "$CONFIG_NAME"; then
    exit 1
fi
MOUNT_PATH="$(mount_path_for_bucket "$BUCKET_NAME")"
IS_MOUNTED=false

if is_dir_mountpoint "$MOUNT_PATH"; then
    IS_MOUNTED=true
fi

while true; do
    echo ""
    echo "=== Bucket: $CONFIG_NAME ==="
    echo "Bucket: $BUCKET_NAME"
    echo "Mount Path: $MOUNT_PATH"
    echo "Status: $([ "$IS_MOUNTED" = true ] && echo "MOUNTED" || echo "NOT MOUNTED")"
    echo ""

    if [ "$IS_MOUNTED" = true ]; then
        echo "1. Open"
        echo "2. Unmount"
        echo "3. Edit"
        echo "4. Delete"
        echo "5. Back to main menu"
        echo ""
        read -p "Select an option (1-5): " choice

        case $choice in
            1)
                "$SCRIPTS_DIR/open.sh" "$CONFIG_NAME" "$MOUNT_PATH"
                ;;
            2)
                "$SCRIPTS_DIR/unmount.sh" "$CONFIG_NAME" "$MOUNT_PATH"
                IS_MOUNTED=false
                ;;
            3)
                "$SCRIPTS_DIR/edit.sh" "$CONFIG_NAME"
                # Reload config after edit
                load_config "$CONFIG_NAME"
                MOUNT_PATH="$(mount_path_for_bucket "$BUCKET_NAME")"
                ;;
            4)
                "$SCRIPTS_DIR/remove.sh" "$CONFIG_NAME"
                exit 0
                ;;
            5)
                exit 0
                ;;
            *)
                echo "[ERROR] Invalid option. Please select 1-5."
                ;;
        esac
    else
        echo "1. Mount"
        echo "2. Edit"
        echo "3. Delete"
        echo "4. Back to main menu"
        echo ""
        read -p "Select an option (1-4): " choice

        case $choice in
            1)
                "$SCRIPTS_DIR/mount.sh" "$CONFIG_NAME" "$MOUNT_PATH"
                # Check if mount was successful
                if is_dir_mountpoint "$MOUNT_PATH"; then
                    IS_MOUNTED=true
                fi
                ;;
            2)
                "$SCRIPTS_DIR/edit.sh" "$CONFIG_NAME"
                # Reload config after edit
                load_config "$CONFIG_NAME"
                MOUNT_PATH="$(mount_path_for_bucket "$BUCKET_NAME")"
                ;;
            3)
                "$SCRIPTS_DIR/remove.sh" "$CONFIG_NAME"
                exit 0
                ;;
            4)
                exit 0
                ;;
            *)
                echo "[ERROR] Invalid option. Please select 1-4."
                ;;
        esac
    fi

    # Update mount status
    if is_dir_mountpoint "$MOUNT_PATH"; then
        IS_MOUNTED=true
    else
        IS_MOUNTED=false
    fi
done
