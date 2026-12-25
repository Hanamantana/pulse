<div align="center">
  <img src="assets/icon.png" alt="pulse" width="120" height="120" />
  <h1>pulse</h1>
  <p><strong>High-speed subscription gateway for Remnawave, written in Blood.</strong></p>

  <p>
    <img src="https://img.shields.io/badge/language-Blood-b91c1c?style=for-the-badge" alt="Blood" />
    <img src="https://img.shields.io/badge/throughput-69.8k%20RPS-dc2626?style=for-the-badge" alt="69.8k RPS" />
    <img src="https://img.shields.io/badge/RAM-6.5%20MB%20idle-991b1b?style=for-the-badge" alt="6.5 MB idle RAM" />
    <img src="https://img.shields.io/badge/failover-24h%20stale--while--down-7f1d1d?style=for-the-badge" alt="24h stale-while-down" />
  </p>
</div>

<p align="center">
  <img src="assets/comparison.svg" alt="pulse vs Remnawave Subscription Page" width="100%" />
</p>

## Why pulse?

- **Panel Outage Survival (Stale-while-Down):** Active subscriptions remain cached in memory and keep being served even when Remnawave Panel goes down or restarts (up to `24h` sliding TTI with a `10s` passive circuit breaker).
- **Request Storm & DDoS Protection:** A 1-minute fixed-TTL W-TinyLFU gzip-compressed response cache (`SUB_CACHE_TTL_SECS=60`) serves repeat client refreshes in `<1 ms` zero-copy without hitting the panel, shielding Remnawave from refresh storms and DDoS bursts.
- **Universal Config Injection:** Swap placeholder hosts or append external URI feeds, static URIs, raw WireGuard/custom outbounds, and partner subscriptions across Xray, Mihomo, sing-box, and Base64 URI clients — with a built-in Xray latency prober. See the **[Config Injection Guide](docs/injection.md)**.
- **RWP Shop Integration:** Native support for RWP Shop user metadata in Remnawave:
  - **Device HWID Blocking (`metadata.blocked_hwids`):** Blocked devices are rejected immediately with `403 Forbidden` and evicted from cache before serving.
  - **Trust Levels (`rwp_trust`, `rwp_trust_level`):** Route the same host to different node pools or hide it for untrusted/new users.
  - **Linked Subscriptions (`linked_subs`):** Merge linked user accounts across Xray, Mihomo (including inline `proxy-providers`), sing-box, and Base64 URI clients — configured and hot-reloaded in `injectors.yaml` (disabled by default). See **[Linked Subscriptions](docs/injection.md#linked-subscriptions-linked_subs)**.
- **Custom Subscription Page:** Zero-dependency SSR HTML page with strict CSP nonces, QR code, Happ TV pairing, and optional hot-reloaded `PAGE_TEMPLATE_FILE`.

## Install with an AI Agent

Paste this prompt into your coding agent (Claude Code, Codex, Cursor, etc.):

```text
Deploy pulse v1.3 (https://github.com/Hanamantana/pulse) on this server for my Remnawave Panel.
Do not clone the repo — use the prebuilt release artifacts.

First, ask me:
1. Whether I want to run it via Docker (recommended, image ghcr.io/hanamantana/pulse:1.3) or as a native systemd service (binary from GitHub Release v1.3).
2. My Remnawave Panel URL, API token, listen address/port, and whether I use injectors or a custom subscription page template.

Then:
- For Docker: download docker-compose.yml (or deploy/compose.host.yaml) and deploy/.env.example from https://raw.githubusercontent.com/Hanamantana/pulse/v1.3/, configure .env (and injectors.yaml if needed), and run `docker compose up -d`.
- For systemd: download pulse-linux-amd64 and SHA256SUMS.txt from https://github.com/Hanamantana/pulse/releases/tag/v1.3, verify the checksum, install deploy/pulse.service and .env, and start the service.
- Verify GET /healthz returns 200.
```

## Documentation

- **[Config Injection Guide](docs/injection.md)** — host-anchored injection (`replace_host` / `append`), source types, built-in Xray prober, per-core formatting, RWP Shop Trust Level routing, and **`linked_subs`** YAML configuration.
- **[`deploy/.env.example`](deploy/.env.example)** — example environment configuration.
- **[`deploy/injectors.yaml.example`](deploy/injectors.yaml.example)** — full annotated injector configuration.

## Environment Variables

| Variable | Default | Description |
|---|---|---|
| `REMNAWAVE_URL` | *(required)* | Remnawave Panel base URL (no trailing slash) |
| `REMNAWAVE_TOKEN` | `""` | Panel API bearer token (squads, `linked_subs`, `blocked_hwids`, `subpage_config`) |
| `LISTEN_ADDR` | `127.0.0.1:4000` | HTTP bind `host:port` |
| `TRUSTED_PROXIES` | `127.0.0.0/8,::1/128` | Comma-separated CIDRs trusted for `X-Real-IP` / `X-Forwarded-For` |
| `LOG_LEVEL` | `info` | `debug` \| `info` \| `warn` \| `error` |
| `EXPOSE_JSON` | `true` | Inline-expand `geosite:` / `geoip:` for non-Happ Xray JSON clients |
| `MERGE_LINKED_SUBS` | `false` | Legacy fallback to enable `metadata.linked_subs` merge when `linked_subs:` is not set in `injectors.yaml` |
| `INJECTORS_FILE` | `""` | Path to `injectors.yaml` (hot-reloaded every 5s) |
| `SUBPAGE_CONFIG_UUID` | `""` | Remnawave Subscription Page v1 config UUID |
| `PAGE_TEMPLATE_FILE` | `""` | Optional custom HTML template file (`{{PAGE_DATA_JSON}}`, `{{CSP_NONCE}}`, `{{QR_SVG}}`) |
| `PAGE_TITLE` | `Subscription` | Default subscription page title fallback |
| `TV_BASE_URL` | `https://check.happ.su/sendtv` | Happ TV pairing upstream base URL |
| `XRAY_BIN` | `/usr/local/bin/xray` | Path to Xray binary for built-in prober (`checker: builtin`) |
| `METRICS_LISTEN_ADDR` | `""` | Optional Prometheus `/metrics` listener (e.g. `127.0.0.1:2112`; empty = disabled) |
| `SUB_CACHE_MAX_BYTES` | `256MB` | Gzip-compressed subscription cache RAM budget (W-TinyLFU; `K`/`M`/`G` suffixes; `0` = off) |
| `SUB_CACHE_TTL_SECS` | `60` | Fixed fresh cache TTL in seconds (absorbs request storms / DDoS bursts) |
| `SUB_CACHE_STALE_TTI_SECS` | `86400` | Sliding idle TTI in seconds for stale-while-down fallback during panel outages |
| `SUB_CACHE_BREAKER_SECS` | `10` | Passive circuit-breaker open window in seconds after panel error/`5xx` |
