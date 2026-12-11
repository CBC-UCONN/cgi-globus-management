#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

[[ $# -eq 0 ]] || { echo "Usage: $0" >&2; exit 1; }
"$GLOBUS" ls "${GLOBUS_MAPPED_COLLECTION_ID}:/"