#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=lib/common.sh
source "$(dirname "$0")/../lib/common.sh"
[[ $# -eq 1 && "$1" == --confirm ]] || { echo "Smoke test creates and deletes a collection on the configured endpoint. Verify it is a scratch endpoint, then run make test." >&2; exit 1; }

BIN="$REPO_DIR/bin"
TEST_DIR="$(mktemp -d "$GLOBUS_DATA_ROOT/globus-tools-smoke-XXXXXXXX")"
DIR_NAME="${TEST_DIR##*/}"
CREATE_ATTEMPTED=0

cleanup() {
  local status=$? ids id cleanup_failed=0
  trap - EXIT
  if ids="$("$BIN/find_collections.sh" "$DIR_NAME")"; then
    if (( CREATE_ATTEMPTED )) && [[ -z "$ids" ]]; then
      echo "No collection found after creation was attempted" >&2
      cleanup_failed=1
    fi
    while IFS= read -r id; do
      [[ -z "$id" ]] && continue
      "$BIN/delete-collection.sh" "$id" || cleanup_failed=1
    done <<< "$ids"
  else
    cleanup_failed=1
  fi
  if (( cleanup_failed )); then
    echo "Cleanup failed; inspect collections and $TEST_DIR manually" >&2
    exit 1
  fi
  rm -rf -- "$TEST_DIR"
  exit "$status"
}
trap cleanup EXIT

cp "$REPO_DIR/tests/fixtures/project_metadata.yml" "$TEST_DIR/"
CREATE_ATTEMPTED=1
"$BIN/create-collection.sh" "$DIR_NAME"
[[ -n "$("$BIN/find_collections.sh" "$DIR_NAME")" ]] || { echo "FAIL: collection not found by keyword" >&2; exit 1; }
echo "PASS"