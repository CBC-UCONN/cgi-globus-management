#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

[[ $# -eq 2 && -n "$1" && -n "$2" ]] || { echo "Usage: $0 <collection ID> <email>" >&2; exit 1; }
[[ "$1" != -* ]] || { echo "Collection ID must not start with '-'" >&2; exit 1; }
timeout 60 "$PYTHON" "$REPO_DIR/lib/add_collection_admin.py" "$GLOBUS_ENDPOINT_ID" "$1" "$2"