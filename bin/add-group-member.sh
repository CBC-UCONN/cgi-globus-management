#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"

[[ $# -eq 3 && -n "$1" && "$1" != -* && -n "$2" && "$2" != -* ]] || { echo "Usage: $0 <group ID> <Globus username> <member|manager|admin>" >&2; exit 1; }
case "$3" in
  member|manager|admin) ;;
  *) echo "Role must be member, manager, or admin" >&2; exit 1 ;;
esac

identity_response="$(timeout 60 "$GLOBUS" get-identities "$2" --format json)"
identity_id="$(printf '%s' "$identity_response" | "$PYTHON" -c '
import json
import sys

identities = json.load(sys.stdin).get("identities", [])
if len(identities) != 1 or not identities[0].get("id"):
    raise SystemExit("Expected exactly one matching Globus identity")
print(identities[0]["id"])
')"
timeout 60 "$GLOBUS" group member add "$1" "$identity_id" --role "$3"