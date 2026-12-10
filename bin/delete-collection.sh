#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

[[ $# -eq 1 && -n "$1" && "$1" != -* ]] || { echo "Usage: $0 <collection ID>" >&2; exit 1; }
"$GLOBUS" gcs collection delete "$1"