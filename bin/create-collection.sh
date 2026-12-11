#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

[[ $# -eq 2 ]] || { echo "Usage: $0 <directory name> <display name>" >&2; exit 1; }
DIR_NAME="${1%/}"
[[ -n "$DIR_NAME" && "$DIR_NAME" != . && "$DIR_NAME" != .. && "$DIR_NAME" != */* && "$DIR_NAME" != *,* ]] || { echo "Directory must be a single name without commas under GLOBUS_DATA_ROOT" >&2; exit 1; }
DISPLAY_NAME="$2"
[[ -n "$DISPLAY_NAME" ]] || { echo "Display name must not be empty" >&2; exit 1; }

OPTIONS=()
if [[ -n "${GLOBUS_IDENTITY_ID:-}" ]]; then
    OPTIONS+=(--identity-id "$GLOBUS_IDENTITY_ID")
fi
RESPONSE="$("$GLOBUS" gcs collection create guest "$GLOBUS_MAPPED_COLLECTION_ID" "${GLOBUS_MAPPED_DATA_ROOT%/}/$DIR_NAME" "$DISPLAY_NAME" --keywords "$DIR_NAME" "${OPTIONS[@]}" --format json)"
printf '%s' "$RESPONSE" | "$PYTHON" -c 'import json, sys; print(json.load(sys.stdin)["id"])'