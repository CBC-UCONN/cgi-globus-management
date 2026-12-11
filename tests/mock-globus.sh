#!/usr/bin/env bash
set -euo pipefail
if [[ "${MOCK_AUTH_MODE:-}" == interactive ]]; then
  [[ -z "${GLOBUS_CLI_CLIENT_ID:-}" && -z "${GLOBUS_CLI_CLIENT_SECRET:-}" ]]
elif [[ "${MOCK_AUTH_MODE:-}" == client ]]; then
  [[ "${GLOBUS_CLI_CLIENT_ID:-}" == test-client && "${GLOBUS_CLI_CLIENT_SECRET:-}" == test-secret ]]
fi
if [[ "${1:-}" == ls ]]; then
  [[ $# -eq 2 && "$2" == test:/ ]]
  [[ "${MOCK_LS_FAIL:-0}" != 1 ]] || exit 42
  printf 'directory/\nfile.txt\n'
  exit 0
fi
if [[ "${1:-}" == group && "${2:-}" == create ]]; then
  [[ "$3" == 'Research Project Collaborators' ]]
  if [[ $# -eq 7 ]]; then
    [[ "$4" == --description && "$5" == 'Research data' && "$6" == --format && "$7" == json ]]
  else
    [[ $# -eq 5 && "$4" == --format && "$5" == json ]]
  fi
  printf '{"id":"00000000-0000-0000-0000-000000000003","name":"Research Project Collaborators"}\n'
  exit 0
fi
if [[ "${1:-}" == get-identities ]]; then
  [[ "$2" == person@example.test && "$3" == --format && "$4" == json && $# -eq 4 ]]
  [[ "${MOCK_LOOKUP_FAIL:-0}" != 1 ]] || exit 42
  if [[ -n "${MOCK_IDENTITY_RESPONSE:-}" ]]; then
    printf '%s\n' "$MOCK_IDENTITY_RESPONSE"
  else
    printf '%s\n' '{"identities":[{"id":"00000000-0000-0000-0000-000000000004"}]}'
  fi
  exit 0
fi
if [[ "${1:-}" == group && "${2:-}" == member && "${3:-}" == add ]]; then
  [[ "$4" == group-id && "$5" == 00000000-0000-0000-0000-000000000004 && "$6" == --role && $# -eq 7 ]]
  printf '%s\n' "$7" > "$MOCK_GROUP_STATE"
  exit 0
fi
if [[ "${1:-}" == endpoint && "${2:-}" == permission && "${3:-}" == create ]]; then
  [[ "$4" == collection-id:/ && "$5" == --permissions && "$6" == r && $# -eq 8 ]]
  case "$7:$8" in
    --group:group-id|--identity:person@example.test) ;;
    *) exit 1 ;;
  esac
  printf '%s\n' "$7:$8" > "$MOCK_GROUP_STATE"
  exit 0
fi
case "$3" in
  create)
    if [[ -n "${MOCK_EXPECT_PATH:-}" ]]; then
      [[ "$6" == "$MOCK_EXPECT_PATH" ]]
    fi
    if [[ -n "${MOCK_EXPECT_NAME:-}" ]]; then
      [[ "$7" == "$MOCK_EXPECT_NAME" ]]
    fi
    if [[ -n "${MOCK_EXPECT_IDENTITY:-}" ]]; then
      [[ "${10:-}" == --identity-id && "${11:-}" == "$MOCK_EXPECT_IDENTITY" && "${12:-}" == --format && "${13:-}" == json && $# -eq 13 ]]
    else
      [[ "${10:-}" == --format && "${11:-}" == json && $# -eq 11 ]]
    fi
    printf '%s' "$9" > "$MOCK_STATE"
    printf '{"id":"mock-id","display_name":"mock"}\n' ;;
  list)
    if [[ "${MOCK_FULL_LIST:-0}" == 1 ]]; then
      limit=25
      for ((arg=1; arg<=$#; arg++)); do
        if [[ "${!arg}" == --limit ]]; then
          next_arg=$((arg + 1))
          limit="${!next_arg}"
          break
        fi
      done
      printf '{"DATA":['
      for ((index=0; index<25; index++)); do
        (( index == 0 )) || printf ','
        printf '{"id":"mock-%s","keywords":[]}' "$index"
      done
      if (( limit > 25 )); then
        printf ',{"id":"later-id","keywords":["example"]}'
      fi
      printf ']}'
    elif [[ -f "$MOCK_STATE" ]]; then
      printf '{"DATA":[{"id":"mock-id","keywords":["%s"]}]}' "$(<"$MOCK_STATE")"
    else
      printf '{"DATA":[]}'
    fi ;;
  delete) [[ "$4" == mock-id ]]; rm -f -- "$MOCK_STATE" ;;
  *) exit 1 ;;
esac