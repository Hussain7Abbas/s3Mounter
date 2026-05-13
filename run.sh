#!/bin/bash

# Main menu for s3Mounter

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "[ERROR] s3Mounter supports macOS only."
    exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS_DIR="$ROOT_DIR/scripts"
BUCKETS_CONF="$ROOT_DIR/buckets.conf"

# Export so child scripts can access these
export ROOT_DIR
export SCRIPTS_DIR
export BUCKETS_CONF

source "$SCRIPTS_DIR/utils.sh"

# Check dependencies first (before showing menu)
if ! check_dependencies; then
    echo "[ERROR] Dependency check failed. Exiting."
    exit 1
fi

show_menu() {
    echo ""
    echo "=== S3 Mounter - Hetzner Object Storage Manager ==="
    echo ""

    # Load config names into array (bash 3.2 compatible — no readarray/declare -g)
    config_array=()
    while IFS= read -r line; do
        [[ -n "$line" ]] || continue
        config_array+=("$line")
    done < <(get_config_names | sed '/^[[:space:]]*$/d')

    # Show "Add New Bucket Connection" as index 0
    echo "0. Add New Bucket Connection"
    count=${#config_array[@]}
    for idx in "${!config_array[@]}"; do
        config_name="${config_array[$idx]}"
        display_index=$((idx + 1))
        if load_config "$config_name"; then
            MOUNT_PATH="$(mount_path_for_bucket "$BUCKET_NAME")"
            mount_status="NOT MOUNTED"
            if is_dir_mountpoint "$MOUNT_PATH"; then
                mount_status="MOUNTED"
            fi
            echo "$display_index. $config_name ($BUCKET_NAME) - $mount_status"
        fi
    done

    echo ""
}

while true; do
    show_menu
    max_choice=$count
    read -p "Select a bucket (0-$max_choice): " choice

    if [ "$choice" = "0" ]; then
        "$SCRIPTS_DIR/create.sh"
    elif [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "$count" ]; then
        selected_config="${config_array[$((choice - 1))]}"
        "$SCRIPTS_DIR/bucket_menu.sh" "$selected_config"
    else
        echo "[ERROR] Invalid selection. Please select 0-$max_choice."
    fi
done
