# Agent Development Guidelines

## Toolchain PATH
Pulse uses Blood 0.0.30. On DevBox, select the installed compiler before running Blood commands:

```bash
export PATH="$HOME/.blood/toolchains/v0.0.30:$PATH"
export BLOOD_TOOLCHAIN=local
```

Do not search the filesystem for `blood` or probe alternate paths.
Linux arm64 requires Clang 18+ and macOS arm64 requires upstream Clang 18+
or Apple Clang 17+. The Docker builder uses Clang and LLD 19.

## Fast Feedback Loop
Pick the lightest command that answers your question:

- **Typecheck (default during edits):** `blood check --all-errors` (~3.6s cold, <0.5s warm).
- **Lint:** `blood lint`.
- **Unit tests:** `pool-run --local -c 4 -- blood test` (~0.2s warm, excluding queue time).
- **Local smoke tests:** use a dev binary in this worktree (see below).
- **Release build (benchmarks & final verification only):**
  `mkdir -p bin && BLOOD_CPU=generic pool-run --local -c 4 -- blood --frozen build --release --opt 3 --lto thin -o bin/pulse-release`
  (26–66s wall time, ~1.5 GiB peak RSS — avoid running this on every edit).

## Local smoke check
From the repository root, match Blood to the image and lockfile. Check the
compiler and sources before waiting for a build slot:

```bash
set -e
version=$(sed -n 's/^ARG BLOOD_VERSION=//p' Dockerfile)
export PATH="$HOME/.blood/toolchains/v$version:$PATH"
export BLOOD_TOOLCHAIN=local
blood --version
blood check --all-errors
mkdir -p bin
pool-run --local -c 4 -- blood build --dev -o bin/pulse-dev
```

On standalone machines without `pool-run`, run Blood directly. On shared
hosts, queue full builds and test suites once. Don't wrap the queue in a short
`timeout` or mask the exit status with `| tail`.

For a running local binary or a container published on loopback, use
`scripts/wait-healthz [port]` instead of `sleep` followed by `curl`. It checks
`GET /healthz` immediately, retries connection failures for about five seconds
and requires HTTP 200 with `{"status":"ok"}`. The default port is 4000.

## CI Release Workflow
- Do not run local `docker build` to produce release images or binaries; pushing a `v*` tag triggers `.github/workflows/release.yml`, which builds and publishes both `full` and `slim` GHCR images and attaches the `pulse-linux-amd64` binary to the GitHub Release.
