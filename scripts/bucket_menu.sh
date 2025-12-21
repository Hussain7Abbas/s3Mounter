#!/bin/bash

# Show bucket-specific action menu

source "$(dirname "$(readlink -f "$0")")/utils.sh"

CONFIG_NAME="$1"

if [ -z "$CONFIG_NAME" ]; then
    echo "[ERROR] Missing configuration name parameter"
    exit 1
fi

if ! load_config "$CONFIG_NAME"; then
    exit 1
fi
MOUNT_PATH="/mnt/$BUCKET_NAME"
IS_MOUNTED=false

if mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
    IS_MOUNTED=true
fi

SCRIPTS_DIR="$(dirname "$(readlink -f "$0")")"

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
                MOUNT_PATH="/mnt/$BUCKET_NAME"
                ;;
            4)
                "$SCRIPTS_DIR/remove.sh" "$CONFIG_NAME"
                return 0
                ;;
            5)
                return 0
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
                if mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
                    IS_MOUNTED=true
                fi
                ;;
            2)
                "$SCRIPTS_DIR/edit.sh" "$CONFIG_NAME"
                # Reload config after edit
                load_config "$CONFIG_NAME"
                MOUNT_PATH="/mnt/$BUCKET_NAME"
                ;;
            3)
                "$SCRIPTS_DIR/remove.sh" "$CONFIG_NAME"
                return 0
                ;;
            4)
                return 0
                ;;
            *)
                echo "[ERROR] Invalid option. Please select 1-4."
                ;;
        esac
    fi
    
    # Update mount status
    if mountpoint -q "$MOUNT_PATH" 2>/dev/null; then
        IS_MOUNTED=true
    else
        IS_MOUNTED=false
    fi
done

