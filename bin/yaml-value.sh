#!/usr/bin/env bash
set -euo pipefail

[[ $# -eq 2 ]] || { echo "Usage: $0 <key> <yaml file>" >&2; exit 1; }
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PYTHON="${GLOBUS_PYTHON:-$REPO_DIR/.venv/bin/python}"
[[ -x "$PYTHON" ]] || { echo "Run 'make install' first (no $PYTHON)" >&2; exit 1; }
"$PYTHON" - "$1" "$2" <<'EOF'
import sys

try:
    import yaml
except ImportError:
    print("PyYAML is not installed; run 'make install' first", file=sys.stderr)
    sys.exit(1)

key, path = sys.argv[1:]
try:
    with open(path, encoding="utf-8") as source:
        document = yaml.safe_load(source)
    if not isinstance(document, dict) or key not in document:
        raise ValueError(f"key not found: {key}")
    value = document[key]
    if isinstance(value, str):
        print(value)
    else:
        print(yaml.safe_dump(value, sort_keys=False).removesuffix("\n...\n").rstrip())
except (OSError, ValueError, yaml.YAMLError) as error:
    print(f"YAML lookup failed: {error}", file=sys.stderr)
    sys.exit(1)
EOF