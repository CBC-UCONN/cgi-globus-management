#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

[[ $# -eq 1 ]] || { echo "Usage: $0 <directory name>" >&2; exit 1; }
DIR_NAME="${1%/}"
[[ -n "$DIR_NAME" && "$DIR_NAME" != . && "$DIR_NAME" != .. && "$DIR_NAME" != */* && "$DIR_NAME" != *,* ]] || { echo "Directory must be a single name without commas under GLOBUS_DATA_ROOT" >&2; exit 1; }

if timeout 60 "$PYTHON" "$REPO_DIR/lib/find_collections.py" "$GLOBUS_ENDPOINT_ID" "$GLOBUS_MAPPED_COLLECTION_ID" "$DIR_NAME"; then
	exit 0
else
	status=$?
	[[ "$status" -ne 124 ]] || echo "Collection lookup timed out after 60 seconds" >&2
	exit "$status"
fi