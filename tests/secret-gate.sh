#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fixture="$(mktemp -d)"
trap 'rm -rf -- "$fixture"' EXIT
# Synthetic token, generated only inside the temporary test directory.
printf '%s%s\n' 'LAB_TOKEN_' 'ABCDEFGHIJKLMNOPQRSTUVWX' > "$fixture/leak.py"
set +e
bash "$root/scripts/scan.sh" source "$fixture"
rc=$?
set -e
if [ "$rc" -ne 42 ]; then
  echo "Expected policy exit 42, got $rc (scanner failure is not a pass)." >&2
  exit 1
fi
printf 'TOKEN = os.environ.get("SERVICE_TOKEN")\n' > "$fixture/leak.py"
bash "$root/scripts/scan.sh" source "$fixture"
echo 'Synthetic leak blocked; environment lookup accepted.'
