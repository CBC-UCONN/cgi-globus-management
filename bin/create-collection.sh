#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

[[ $# -eq 1 ]] || { echo "Usage: $0 <directory name>" >&2; exit 1; }
DIR_NAME="${1%/}"
[[ -n "$DIR_NAME" && "$DIR_NAME" != . && "$DIR_NAME" != .. && "$DIR_NAME" != */* && "$DIR_NAME" != *,* ]] || { echo "Directory must be a single name without commas under GLOBUS_DATA_ROOT" >&2; exit 1; }
META_FILE="$GLOBUS_DATA_ROOT/$DIR_NAME/project_metadata.yml"
[[ -f "$META_FILE" ]] || { echo "Metadata file not found: $META_FILE" >&2; exit 1; }

DISPLAY_NAME="$("$PYTHON" - "$META_FILE" <<'EOF'
import re, sys

with open(sys.argv[1]) as fh:
    for line in fh:
        match = re.match(r'^project_name\s*:\s*(.*?)\s*$', line)
        if not match:
            continue
        value = match.group(1)
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
            value = value[1:-1]
        else:
            value = re.sub(r'\s+#.*$', '', value)
        print(value.strip())
        break
EOF
)"
[[ -n "$DISPLAY_NAME" ]] || { echo "project_name not found (or empty) in $META_FILE" >&2; exit 1; }

OPTIONS=()
if [[ -n "${GLOBUS_IDENTITY_ID:-}" ]]; then
    OPTIONS+=(--identity-id "$GLOBUS_IDENTITY_ID")
fi
"$GLOBUS" gcs collection create guest "$GLOBUS_MAPPED_COLLECTION_ID" "${GLOBUS_MAPPED_DATA_ROOT%/}/$DIR_NAME" "$DISPLAY_NAME" --keywords "$DIR_NAME" "${OPTIONS[@]}"