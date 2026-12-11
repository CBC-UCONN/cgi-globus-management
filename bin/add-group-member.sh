#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

[[ $# -eq 3 && -n "$1" && "$1" != -* && -n "$2" && "$2" != -* ]] || { echo "Usage: $0 <group ID> <email> <member|manager|admin>" >&2; exit 1; }
case "$3" in
  member|manager|admin) ;;
  *) echo "Role must be member, manager, or admin" >&2; exit 1 ;;
esac

timeout 60 "$GLOBUS" group member add "$1" "$2" --role "$3"