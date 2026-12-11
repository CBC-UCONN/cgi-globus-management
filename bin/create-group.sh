#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

[[ $# -eq 1 && -n "$1" && "$1" != -* ]] || { echo "Usage: $0 <group name>" >&2; exit 1; }

timeout 60 "$GLOBUS" group create "$1" --format json | "$PYTHON" -c 'import json, sys; print(json.load(sys.stdin)["id"])'