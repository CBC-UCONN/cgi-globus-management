#!/usr/bin/env bash
set -euo pipefail
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf -- "$TEMP_DIR"' EXIT
mkdir "$TEMP_DIR/config" "$TEMP_DIR/data"
export GLOBUS_TOOLS_CONFIG_DIR="$TEMP_DIR/config"
export GLOBUS_BIN="$REPO_DIR/tests/mock-globus.sh"
export MOCK_STATE="$TEMP_DIR/state"
export MOCK_ROLE_STATE="$TEMP_DIR/role-state"
export MOCK_GROUP_STATE="$TEMP_DIR/group-state"
export PYTHONPATH="$REPO_DIR/tests/mock_modules${PYTHONPATH:+:$PYTHONPATH}"
printf 'GLOBUS_ENDPOINT_ID=00000000-0000-0000-0000-000000000001\nGLOBUS_MAPPED_COLLECTION_ID=test\nGLOBUS_DATA_ROOT=%q\n' "$TEMP_DIR/data" > "$TEMP_DIR/config/config.env"
chmod 600 "$TEMP_DIR/config/config.env"
export MOCK_AUTH_MODE=interactive
export GLOBUS_CLI_CLIENT_ID=inherited GLOBUS_CLI_CLIENT_SECRET=inherited
export GLOBUS_CLIENT_ID=inherited GLOBUS_CLIENT_SECRET=inherited
mkdir "$TEMP_DIR/data/example"
cp "$REPO_DIR/tests/fixtures/project_metadata.yml" "$TEMP_DIR/data/example/"
[[ "$("$REPO_DIR/bin/list.sh")" == $'directory/\nfile.txt' ]]
if "$REPO_DIR/bin/list.sh" unexpected; then
  echo 'FAIL: listing accepted an argument' >&2
  exit 1
fi
status=0
MOCK_LS_FAIL=1 "$REPO_DIR/bin/list.sh" || status=$?
[[ "$status" -eq 42 ]]
[[ "$(MOCK_EXPECT_PATH="$TEMP_DIR/data/example" MOCK_EXPECT_NAME='Example display name' "$REPO_DIR/bin/create-collection.sh" example 'Example display name')" == mock-id ]]
if "$REPO_DIR/bin/create-collection.sh" example; then
  echo 'FAIL: creation accepted a missing display name' >&2
  exit 1
fi
if "$REPO_DIR/bin/create-collection.sh" example ''; then
  echo 'FAIL: creation accepted an empty display name' >&2
  exit 1
fi
[[ "$("$REPO_DIR/bin/yaml-value.sh" project_name "$REPO_DIR/tests/fixtures/project_metadata.yml")" == 'Globus tools smoke test' ]]
printf 'title: "A # title: quoted"\n' > "$TEMP_DIR/value.yml"
[[ "$("$REPO_DIR/bin/yaml-value.sh" title "$TEMP_DIR/value.yml")" == 'A # title: quoted' ]]
if "$REPO_DIR/bin/yaml-value.sh" missing "$TEMP_DIR/value.yml"; then
  echo 'FAIL: YAML lookup accepted a missing key' >&2
  exit 1
fi
printf 'title: [invalid\n' > "$TEMP_DIR/invalid.yml"
if "$REPO_DIR/bin/yaml-value.sh" title "$TEMP_DIR/invalid.yml"; then
  echo 'FAIL: YAML lookup accepted invalid YAML' >&2
  exit 1
fi
if "$REPO_DIR/bin/yaml-value.sh" title "$TEMP_DIR/nonexistent.yml"; then
  echo 'FAIL: YAML lookup accepted a missing file' >&2
  exit 1
fi
[[ "$("$REPO_DIR/bin/find-collections.sh" example)" == mock-id ]]
[[ "$("$REPO_DIR/bin/create-group.sh" 'Research Project Collaborators')" == 00000000-0000-0000-0000-000000000003 ]]
for invalid_case in missing empty option extra; do
  case "$invalid_case" in
    missing) args=() ;;
    empty) args=('') ;;
    option) args=(--help) ;;
    extra) args=('Research Project Collaborators' extra) ;;
  esac
  if "$REPO_DIR/bin/create-group.sh" "${args[@]}" 2> "$TEMP_DIR/group-error"; then
    echo "FAIL: group creation accepted $invalid_case arguments" >&2; exit 1
  fi
  grep -q '^Usage:' "$TEMP_DIR/group-error"
done
for role in member manager admin; do
  "$REPO_DIR/bin/add-group-member.sh" group-id person@example.test "$role"
  [[ "$(<"$MOCK_GROUP_STATE")" == "$role" ]]
done
rm -- "$MOCK_GROUP_STATE"
if MOCK_IDENTITY_RESPONSE='{"identities":[]}' "$REPO_DIR/bin/add-group-member.sh" group-id person@example.test member; then
  echo 'FAIL: missing identity was accepted' >&2; exit 1
fi
if MOCK_IDENTITY_RESPONSE='{"identities":[{"id":"00000000-0000-0000-0000-000000000004"},{"id":"00000000-0000-0000-0000-000000000005"}]}' "$REPO_DIR/bin/add-group-member.sh" group-id person@example.test member; then
  echo 'FAIL: multiple identities were accepted' >&2; exit 1
fi
if MOCK_LOOKUP_FAIL=1 "$REPO_DIR/bin/add-group-member.sh" group-id person@example.test member; then
  echo 'FAIL: failed identity lookup was accepted' >&2; exit 1
fi
if "$REPO_DIR/bin/add-group-member.sh" group-id person@example.test owner; then
  echo 'FAIL: invalid group role was accepted' >&2; exit 1
fi
test ! -e "$MOCK_GROUP_STATE"
"$REPO_DIR/bin/create-permission.sh" collection-id --group group-id
[[ "$(<"$MOCK_GROUP_STATE")" == --group:group-id ]]
"$REPO_DIR/bin/create-permission.sh" collection-id --identity person@example.test
[[ "$(<"$MOCK_GROUP_STATE")" == --identity:person@example.test ]]
rm -- "$MOCK_GROUP_STATE"
if "$REPO_DIR/bin/create-permission.sh" collection-id --other group-id; then
  echo 'FAIL: invalid principal type was accepted' >&2; exit 1
fi
if "$REPO_DIR/bin/create-permission.sh" collection-id --group group-id rw; then
  echo 'FAIL: custom permission was accepted' >&2; exit 1
fi
if "$REPO_DIR/bin/create-permission.sh" collection-id --identity ''; then
  echo 'FAIL: empty identity was accepted' >&2; exit 1
fi
test ! -e "$MOCK_GROUP_STATE"
for role in administrator access_manager activity_manager activity_monitor; do
  MOCK_EXPECT_ROLE="$role" "$REPO_DIR/bin/add-collection-role.sh" 00000000-0000-0000-0000-000000000002 person@example.test "$role"
  test -s "$MOCK_ROLE_STATE"
  rm -- "$MOCK_ROLE_STATE"
done
if "$REPO_DIR/bin/add-collection-role.sh" 00000000-0000-0000-0000-000000000002 person@example.test invalid 2> "$TEMP_DIR/role-error"; then
  echo 'FAIL: invalid collection role was accepted' >&2
  exit 1
fi
grep -q 'Invalid collection role' "$TEMP_DIR/role-error"
test ! -e "$MOCK_ROLE_STATE"
if "$REPO_DIR/bin/add-collection-role.sh" 00000000-0000-0000-0000-000000000002 person@example.test 2> "$TEMP_DIR/role-error"; then
  echo 'FAIL: missing collection role was accepted' >&2
  exit 1
fi
test ! -e "$MOCK_ROLE_STATE"
if MOCK_WRONG_ENDPOINT=1 "$REPO_DIR/bin/add-collection-role.sh" 00000000-0000-0000-0000-000000000002 person@example.test administrator 2> "$TEMP_DIR/endpoint-error"; then
  echo 'FAIL: collection outside the configured endpoint was accepted' >&2
  exit 1
fi
test ! -e "$MOCK_ROLE_STATE"
if MOCK_MISSING_AUTH=1 "$REPO_DIR/bin/add-collection-role.sh" 00000000-0000-0000-0000-000000000002 person@example.test administrator 2> "$TEMP_DIR/auth-error"; then
  echo 'FAIL: missing Auth login was accepted' >&2
  exit 1
fi
grep -q 'globus session update --scope urn:globus:auth:scope:auth.globus.org:view_identities' "$TEMP_DIR/auth-error"
if grep -q 'Traceback' "$TEMP_DIR/auth-error"; then
  echo 'FAIL: missing Auth login produced a traceback' >&2
  exit 1
fi
"$REPO_DIR/bin/delete-collection.sh" mock-id
[[ -z "$("$REPO_DIR/bin/find-collections.sh" example)" ]]
printf 'GLOBUS_MAPPED_DATA_ROOT=/home/FCAM/kcobb/\n' >> "$TEMP_DIR/config/config.env"
MOCK_EXPECT_PATH=/home/FCAM/kcobb/example "$REPO_DIR/bin/create-collection.sh" example 'Example display name'
"$REPO_DIR/bin/delete-collection.sh" mock-id
printf 'GLOBUS_MAPPED_DATA_ROOT=relative\n' >> "$TEMP_DIR/config/config.env"
if "$REPO_DIR/bin/create-collection.sh" example 'Example display name'; then
  echo 'FAIL: relative mapped data root was accepted' >&2
  exit 1
fi
printf 'GLOBUS_MAPPED_DATA_ROOT=/\n' >> "$TEMP_DIR/config/config.env"
printf 'GLOBUS_IDENTITY_ID=linked-identity\n' >> "$TEMP_DIR/config/config.env"
MOCK_EXPECT_PATH=/example MOCK_EXPECT_IDENTITY=linked-identity "$REPO_DIR/bin/create-collection.sh" example 'Example display name'
"$REPO_DIR/bin/delete-collection.sh" mock-id
printf 'GLOBUS_IDENTITY_ID=\n' >> "$TEMP_DIR/config/config.env"
[[ "$(MOCK_FULL_LIST=1 "$REPO_DIR/bin/find-collections.sh" example)" == later-id ]]
if MOCK_REPEAT_MARKER=1 "$REPO_DIR/bin/find-collections.sh" example; then
  echo 'FAIL: repeated marker was accepted' >&2
  exit 1
fi
chmod 644 "$TEMP_DIR/config/config.env"
if "$REPO_DIR/bin/find-collections.sh" example; then
  echo 'FAIL: insecure config was accepted' >&2
  exit 1
fi
chmod 600 "$TEMP_DIR/config/config.env"
if "$REPO_DIR/tests/smoke.sh"; then
  echo 'FAIL: smoke test ran without confirmation' >&2
  exit 1
fi
make -C "$REPO_DIR" test
[[ ! -e "$MOCK_STATE" ]]
printf 'GLOBUS_CLI_CLIENT_ID=legacy\n' >> "$TEMP_DIR/config/config.env"
if "$REPO_DIR/bin/find-collections.sh" example; then
  echo 'FAIL: legacy client credentials were accepted' >&2
  exit 1
fi
printf 'GLOBUS_CLI_CLIENT_ID=\n' >> "$TEMP_DIR/config/config.env"
printf 'GLOBUS_CLIENT_ID=test-client\n' >> "$TEMP_DIR/config/config.env"
if "$REPO_DIR/bin/find-collections.sh" example; then
  echo 'FAIL: incomplete client credentials were accepted' >&2
  exit 1
fi
printf 'GLOBUS_CLIENT_SECRET=test-secret\n' >> "$TEMP_DIR/config/config.env"
export MOCK_AUTH_MODE=client
"$REPO_DIR/bin/find-collections.sh" example
echo 'Local tests passed'