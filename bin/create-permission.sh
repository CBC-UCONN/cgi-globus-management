#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

[[ $# -eq 3 && -n "$1" && "$1" != -* && -n "$3" && "$3" != -* ]] || { echo "Usage: $0 <collection ID> <--identity|--group> <identity or group ID>" >&2; exit 1; }
case "$2" in
  --identity|--group) ;;
  *) echo "Principal type must be --identity or --group" >&2; exit 1 ;;
esac
timeout 60 "$GLOBUS" endpoint permission create "$1:/" --permissions r "$2" "$3"