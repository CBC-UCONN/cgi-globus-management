#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

if [[ $# -eq 3 && "$3" == --allow-sharing ]]; then
	echo "Cannot enable sharing with read-only access: Globus access managers also have read/write access." >&2
	exit 1
fi
[[ $# -eq 2 && -n "$1" && -n "$2" ]] || { echo "Usage: $0 <collection ID> <email> [--allow-sharing]" >&2; exit 1; }
[[ "$1" != -* ]] || { echo "Collection ID must not start with '-'" >&2; exit 1; }
timeout 60 "$PYTHON" "$REPO_DIR/lib/add_collection_admin.py" "$GLOBUS_ENDPOINT_ID" "$1" "$2"