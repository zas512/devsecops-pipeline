# DevSecOps pipeline

A security gate that scans source files, dependencies, infrastructure definitions and the image you actually build. Run the same commands locally and in GitHub Actions. The small Python example is a URL parser API; it never fetches the URL it receives.

## Quick start

You need Docker Engine or Docker Desktop with Linux containers, Bash (WSL on Windows), and access to GHCR, Docker Hub and the Trivy advisory feeds. No cloud credentials or paid scanner are required.

```bash
bash scripts/scan.sh all
docker run --rm -p 127.0.0.1:8080:8080 devsecops-example:local
# In another terminal:
curl http://localhost:8080/health
curl 'http://localhost:8080/hostname?url=https://example.org'
```

Stop the API with Ctrl+C. GitHub Actions uses the same scan script; enable required status checks on the protected branch for enforcement.

## What runs

| Gate | Input | Policy |
|---|---|---|
| Secret detection | Repository files | Any detected secret blocks |
| Dependency scan | Lockfiles and pinned requirements | HIGH/CRITICAL CVEs block |
| IaC scan | Dockerfile, Kubernetes and other supported IaC | HIGH/CRITICAL findings block |
| Image scan | Docker image saved to a temporary tar archive | HIGH/CRITICAL findings or end-of-life OS block |

Exit code 42 means a policy finding. Any other nonzero code is also a failed gate (including database download, engine and build failures). CVE feeds change; a previously clean image may fail. Update and retest the affected package or base image rather than suppressing findings by default. Trivy is pinned by the official multi-platform image digest; the default advisory database is refreshed by the scanner. The runtime uses maintained Alpine 3.24, refreshes OS packages, and copies only the pinned application dependency from its separate build stage. pip and its vendored build packages are not shipped. A build pulls the current base image; review its digest before promoting a release.

## Use this in your project

Copy `scripts/scan.sh`, `policy/trivy-secret.yaml`, `policy/empty.ignore` and `.github/workflows/security.yml` into the corresponding folders in your repository. Remove the example-specific test and leak lab steps (or copy and keep the lab). Commit a supported lockfile and replace the image build step or supply your own already-built image:

```bash
bash scripts/scan.sh source
docker build -t my-api:ci .
IMAGE=my-api:ci bash scripts/scan.sh image
```

The optional second argument to `scan.sh` is a different project directory. The scanner policy remains the copy adjacent to the script. Add project-specific token formats in the YAML file; the custom lab rule extends built-in rules. A sample Kubernetes Deployment in `policy/deployment.yaml` demonstrates non-root execution, restricted capabilities, resources and health probes. It is not applied automatically.

For real deployments, protect the gate and policy files with CODEOWNERS and branch protections (or an organization-required workflow), pin approved base image digests, scan Git history separately, and restrict artifact/log access. This is a working-tree scanner, not an exhaustive history scan or a substitute for application review. Never put production secrets in the test fixture. Do not enable privileged pull-request workflows.

## Failure and repair lab

```bash
bash tests/secret-gate.sh
```

The lab writes a deliberately nonfunctional token to a temporary file. The first scan must reject it with code 42; the second replaces it with an environment lookup and must pass. A scanner crash does not count as successful detection. The temporary directory is removed on exit. The lab needs a functioning Docker engine and may need Trivy feeds on its clean pass.

When a real CVE is reported, inspect its affected package, installed version and fixed version. Bump the version, rebuild, run application tests, and rescan the built image. A real credential finding needs revocation/rotation and history cleanup as appropriate, not just deletion from the current file.

## Cleanup

```bash
docker image rm devsecops-example:local
docker volume rm devsecops-trivy-cache  # optional: removes downloaded scanner data
```

References: [Trivy filesystem flags](https://trivy.dev/docs/latest/guide/references/configuration/cli/trivy_filesystem/), [secret rules](https://trivy.dev/docs/latest/guide/scanner/secret/), [image scanning](https://trivy.dev/docs/latest/guide/target/container_image/), [pinned Trivy package](https://github.com/aquasecurity/trivy/pkgs/container/trivy/1321934415?tag=0.75.0).

### Verification status

`tests/gate-contract.sh` exercises the gate's command and exit-code handling without Docker; it does not test Trivy's real findings. The shell syntax, YAML parsing and example URL parser tests were checked during development (the available system interpreter supplied urllib3 2.3.0, not the pinned container version). The container build and live Trivy runs still need a Docker-capable host; the development runner did not have Docker.

The first CI run correctly blocked HIGH findings in the original Debian/Python image (OS libraries and pip-bundled dependencies). The image was changed to a minimal Alpine runtime with no pip, setuptools or msgpack in the runtime layer. urllib3 remains pinned to 2.8.0. No findings are excluded; a clean image scan is not assumed until the new CI run passes.
