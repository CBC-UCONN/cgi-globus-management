#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

[[ $# -eq 0 ]] || { echo "Usage: $0" >&2; exit 1; }
if timeout 60 "$PYTHON" "$REPO_DIR/lib/list_collections.py" "$GLOBUS_ENDPOINT_ID" "$GLOBUS_MAPPED_COLLECTION_ID"; then
  exit 0
else
  status=$?
  [[ "$status" -ne 124 ]] || echo "Collection listing timed out after 60 seconds" >&2
  exit "$status"
fi