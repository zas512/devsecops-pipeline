#!/usr/bin/env bash
# Same gate in CI and on a workstation. Never mount the Docker socket into Trivy.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
scanner='ghcr.io/aquasecurity/trivy:0.75.0@sha256:af6acf9a6b85dfe389a1941505c0ce9efef52a4719635e1a962f022a3d855daa'
command -v docker >/dev/null || { echo 'Docker is required.' >&2; exit 1; }
mode="${1:-all}"
target="${2:-$root}"
target="$(cd "$target" && pwd)"
image="${IMAGE:-devsecops-example:local}"
cache=devsecops-trivy-cache

run() {
  docker run --rm -v "$cache:/root/.cache" -v "$root/policy:/policy:ro" "$@"
}
scan_files() {
  run -v "$target:/src:ro" "$scanner" fs --scanners secret \
    --secret-config /policy/trivy-secret.yaml --ignorefile /policy/empty.ignore \
    --exit-code 42 --skip-dirs /src/.git --skip-dirs /src/.venv --skip-dirs /src/reports /src
  run -v "$target:/src:ro" "$scanner" fs --scanners vuln \
    --severity HIGH,CRITICAL --ignorefile /policy/empty.ignore --exit-code 42 \
    --skip-dirs /src/.git --skip-dirs /src/.venv --skip-dirs /src/reports /src
  run -v "$target:/src:ro" "$scanner" config \
    --severity HIGH,CRITICAL --ignorefile /policy/empty.ignore --exit-code 42 /src
}
scan_image() {
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' EXIT
  docker image save "$image" -o "$tmp/image.tar"
  run -v "$tmp:/archive:ro" "$scanner" image --input /archive/image.tar \
    --scanners vuln,secret --severity HIGH,CRITICAL \
    --ignorefile /policy/empty.ignore --secret-config /policy/trivy-secret.yaml \
    --exit-on-eol 42 --exit-code 42
}
case "$mode" in
  source) scan_files ;;
  image) scan_image ;;
  all)
    scan_files
    docker build --pull -t "$image" -f "$target/Dockerfile" "$target"
    scan_image ;;
  *) echo 'Usage: scan.sh [source|image|all] [project-directory]' >&2; exit 2 ;;
esac
