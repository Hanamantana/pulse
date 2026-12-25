# Agent Development Guidelines

## Toolchain PATH
Blood is installed under `$HOME/.blood/bin` and may not be on the default non-interactive shell `PATH`. Prefix Blood commands with:

```bash
export PATH="$HOME/.blood/bin:$PATH"
```

Do not search the filesystem for `blood` or probe alternate paths.

## Fast Feedback Loop
Pick the lightest command that answers your question:

- **Typecheck (default during edits):** `blood check --all-errors` (~3.6s cold, <0.5s warm).
- **Unit tests:** `blood test` (~0.2s warm).
- **Local smoke tests:** `blood build --dev -o /tmp/pulse-dev`.
- **Release build (benchmarks & final verification only):**
  `BLOOD_CPU=generic blood build --release --opt 3 --lto thin -o /tmp/pulse-release`
  (26–66s wall time, ~1.5 GiB peak RSS — avoid running this on every edit).

## CI Release Workflow
- Do not run local `docker build` to produce release images or binaries; pushing a `v*` tag triggers `.github/workflows/release.yml`, which builds and publishes both `full` and `slim` GHCR images and attaches the `pulse-linux-amd64` binary to the GitHub Release.
