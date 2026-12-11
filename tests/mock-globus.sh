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