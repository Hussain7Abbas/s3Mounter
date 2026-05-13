#!/bin/bash

# Shared utilities for s3Mounter scripts (macOS only)

# Default filesystem mount directory for Finder-visible volumes
mount_path_for_bucket() {
    local bucket_name="$1"
    printf '%s\n' "/Volumes/$bucket_name"
}

# True if PATH is its own filesystem root (different st_dev vs parent).
# Used on macOS where util-linux mountpoint is unavailable.
is_dir_mountpoint() {
    local path="$1"
    local parent_dir
    local path_dev parent_dev

    [[ -n "$path" && -d "$path" ]] || return 1
    parent_dir="$(dirname "$path")"
    path_dev="$(stat -f '%d' "$path" 2>/dev/null)" || return 1
    parent_dev="$(stat -f '%d' "$parent_dir" 2>/dev/null)" || return 1
    [[ "$path_dev" != "$parent_dev" ]]
}

_macfuse_installed() {
    brew list --cask macfuse &>/dev/null || [[ -e /Library/Filesystems/macfuse.fs ]]
}

_s3fs_on_path() {
    command -v s3fs &>/dev/null
}

# Install macFUSE and s3fs via Homebrew; print hints if unattended install fails.
ensure_s3fs_stack() {
    if ! _s3fs_on_path && ! _macfuse_installed; then
        echo "[+] s3fs and macFUSE are required."
    elif ! _s3fs_on_path; then
        echo "[+] s3fs is not on PATH."
    elif ! _macfuse_installed; then
        echo "[+] macFUSE is required for s3fs on macOS."
    fi

    if ! command -v brew &>/dev/null; then
        echo "[ERROR] Homebrew not found."
        echo "[ERROR] Install from https://brew.sh then rerun."
        return 1
    fi

    if ! _macfuse_installed; then
        echo "[+] Installing macFUSE (cask — may prompt for password)..."
        if ! brew install --cask macfuse; then
            echo "[ERROR] Could not install macFUSE automatically."
            echo "[ERROR] Run: brew install --cask macfuse"
            echo "[ERROR] Then approve Benjamin Fleischer/macFUSE in System Settings → Privacy & Security → allow system extension."
            return 1
        fi
        echo "[SUCCESS] macFUSE installed."
        echo "[!] If this is new: System Settings → Privacy & Security → allow the macFUSE system extension; then reboot if prompted."
    fi

    if ! _s3fs_on_path; then
        echo "[+] Installing s3fs (gromgit/fuse tap)..."
        if ! brew tap gromgit/fuse; then
            echo "[ERROR] Could not add tap gromgit/fuse."
            echo "[ERROR] Try: brew tap gromgit/fuse && brew install gromgit/fuse/s3fs-mac"
            return 1
        fi
        if ! brew install gromgit/fuse/s3fs-mac; then
            echo "[ERROR] Could not install s3fs."
            echo "[ERROR] Try: brew tap gromgit/fuse && brew install gromgit/fuse/s3fs-mac"
            return 1
        fi
        echo "[SUCCESS] s3fs installed."
    fi

    if ! _s3fs_on_path; then
        echo "[ERROR] s3fs not found on PATH after install."
        return 1
    fi

    if ! _macfuse_installed; then
        echo "[ERROR] macFUSE not detected after install."
        return 1
    fi

    return 0
}

check_dependencies() {
    echo "=== Checking Dependencies ==="
    echo ""
    ensure_s3fs_stack
}

# Check if s3fs (and stack) is available; install when missing
check_s3fs_installed() {
    if _s3fs_on_path && _macfuse_installed; then
        return 0
    fi
    echo "[!] s3fs or macFUSE missing; installing via Homebrew..."
    if ! ensure_s3fs_stack; then
        return 1
    fi
    return 0
}

# Load configuration from buckets.conf by config name
load_config() {
    local config_name="$1"
    if [ -z "$config_name" ]; then
        echo "[ERROR] Configuration name is required"
        return 1
    fi

    if [ ! -f "$BUCKETS_CONF" ]; then
        echo "[ERROR] Configuration file not found: $BUCKETS_CONF"
        return 1
    fi

    # Extract section for this config
    local in_section=false
    while IFS= read -r line || [ -n "$line" ]; do
        # Trim whitespace
        line="${line#"${line%%[![:space:]]*}"}"
        line="${line%"${line##*[![:space:]]}"}"

        # Skip comments and empty lines
        [[ "$line" =~ ^# ]] && continue
        [[ -z "$line" ]] && continue

        # Check if this is the section we're looking for
        if [[ "$line" == "[$config_name]" ]]; then
            in_section=true
            continue
        fi

        # If we hit another section, stop reading
        if [[ "$line" =~ ^\[.*\]$ ]] && [ "$in_section" = true ]; then
            break
        fi

        # Read key=value pairs in the section
        if [ "$in_section" = true ]; then
            # Use IFS to split on =, but only split once
            IFS='=' read -r key value <<< "$line" || true
            if [ -n "$key" ] && [ -n "$value" ]; then
                # Remove leading/trailing whitespace
                key="${key%"${key##*[![:space:]]}"}"
                key="${key#"${key%%[![:space:]]*}"}"
                value="${value%"${value##*[![:space:]]}"}"
                value="${value#"${value%%[![:space:]]*}"}"
                # Validate key is a valid identifier
                if [[ "$key" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
                    # Set and export the variable
                    eval "$key=\"\$value\""
                    export "$key"
                fi
            fi
        fi
    done < "$BUCKETS_CONF"

    if [ "$in_section" != true ]; then
        echo "[ERROR] Configuration '$config_name' not found"
        return 1
    fi

    # Set CONFIG_NAME
    export CONFIG_NAME="$config_name"

    # Extract region from REGION_URL if not set
    if [ -z "$REGION" ] && [ -n "$REGION_URL" ]; then
        REGION=$(echo "$REGION_URL" | sed -n 's|https://\([^.]*\)\.your-objectstorage\.com|\1|p')
        export REGION
    fi

    return 0
}

# Setup s3fs password file
setup_passwd_file() {
    local access_key="$1"
    local secret_key="$2"

    echo "$access_key:$secret_key" | sudo tee /etc/passwd-s3fs > /dev/null
    sudo chmod 600 /etc/passwd-s3fs
}

# Get list of all configuration names from buckets.conf
get_config_names() {
    if [ ! -f "$BUCKETS_CONF" ]; then
        return 1
    fi

    grep -E '^\[.*\]$' "$BUCKETS_CONF" 2>/dev/null | sed 's/\[\(.*\)\]/\1/'
}

# Get list of all configuration names (for compatibility)
get_config_files() {
    get_config_names
}

# Remove a configuration section from buckets.conf
remove_config_from_file() {
    local config_name="$1"
    if [ ! -f "$BUCKETS_CONF" ]; then
        return 1
    fi

    # Create temp file
    local temp_file
    temp_file=$(mktemp)
    local in_section=false
    local skip_section=false

    while IFS= read -r line || [ -n "$line" ]; do
        # Check if this is the section to remove
        if [[ "$line" =~ ^\[${config_name}\]$ ]]; then
            skip_section=true
            in_section=true
            continue
        fi

        # If we hit another section, stop skipping
        if [[ "$line" =~ ^\[.*\]$ ]]; then
            if [ "$skip_section" = true ]; then
                skip_section=false
            fi
            in_section=false
        fi

        # Write line if not in the section to skip
        if [ "$skip_section" != true ]; then
            echo "$line" >> "$temp_file"
        fi
    done < "$BUCKETS_CONF"

    mv "$temp_file" "$BUCKETS_CONF"
}
