#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
export TRACE="$tmp/trace"
cat > "$tmp/docker" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$TRACE"
case "$*" in
  *'fs --scanners secret'*) exit "${RESULT:-0}" ;;
esac
MOCK
chmod +x "$tmp/docker"
export PATH="$tmp:$PATH"
for code in 42 17; do
  : > "$TRACE"
  set +e
  RESULT="$code" bash "$root/scripts/scan.sh" all
  actual=$?
  set -e
  test "$actual" -eq "$code"
  ! grep -q '^build ' "$TRACE"
done
: > "$TRACE"
RESULT=0 bash "$root/scripts/scan.sh" source
grep -q 'fs --scanners secret' "$TRACE"
grep -q 'fs --scanners vuln' "$TRACE"
grep -q 'config --severity HIGH,CRITICAL' "$TRACE"
echo 'Gate orchestration passed with a fake Docker command (not a scanner integration test).'
