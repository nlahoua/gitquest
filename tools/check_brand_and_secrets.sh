#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if command -v python3 >/dev/null 2>&1; then
  exec python3 "${SCRIPT_DIR}/check_brand_and_secrets.py" "$@"
elif command -v python >/dev/null 2>&1; then
  exec python "${SCRIPT_DIR}/check_brand_and_secrets.py" "$@"
else
  echo "Error: Python 3 is required to run check_brand_and_secrets.py" >&2
  exit 127
fi
