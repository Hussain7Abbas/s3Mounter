#!/bin/bash

# Check and install dependencies before showing the menu (macOS / Homebrew).
# When run directly, sets project paths and runs the same check as run.sh.

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
export ROOT_DIR
export SCRIPTS_DIR
export BUCKETS_CONF="$ROOT_DIR/buckets.conf"

# shellcheck source=utils.sh
source "$SCRIPTS_DIR/utils.sh"

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    if [[ "$(uname -s)" != "Darwin" ]]; then
        echo "[ERROR] s3Mounter supports macOS only."
        exit 1
    fi
    check_dependencies
    exit $?
fi
