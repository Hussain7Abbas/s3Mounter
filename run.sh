#!/bin/bash

# Main menu for s3Mounter

ROOT_SCRIPTS_DIR="$(dirname "$(readlink -f "$0")")/scripts"

echo $ROOT_SCRIPTS_DIR

# Check dependencies first (before showing menu)
source "$ROOT_SCRIPTS_DIR/check_dependencies.sh"
if ! check_dependencies; then
    echo "[ERROR] Dependency check failed. Exiting."
    exit 1
fi

# Source utilities
source "$ROOT_SCRIPTS_DIR/utils.sh"

show_menu() {
    echo ""
    echo $ROOT_SCRIPTS_DIR
    echo "=== S3 Mounter - Hetzner Object Storage Manager ==="
    echo ""
    echo "1. List configurations"
    echo "2. Create new configuration"
    echo "3. Remove configuration"
    echo "4. Mount bucket"
    echo "5. Unmount bucket"
    echo "6. Exit"
    echo ""
}

while true; do
    show_menu
    read -p "Select an option (1-6): " choice
    
    case $choice in
        1)
            "$ROOT_SCRIPTS_DIR/list.sh"
            ;;
        2)
            "$ROOT_SCRIPTS_DIR/create.sh"
            ;;
        3)
            "$ROOT_SCRIPTS_DIR/remove.sh"
            ;;
        4)
            "$ROOT_SCRIPTS_DIR/mount.sh"
            ;;
        5)
            "$ROOT_SCRIPTS_DIR/unmount.sh"
            ;;
        6)
            echo "Goodbye!"
            exit 0
            ;;
        *)
            echo "[ERROR] Invalid option. Please select 1-6."
            ;;
    esac
    
    echo ""
    read -p "Press Enter to continue..."
done
