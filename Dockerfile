# syntax=docker/dockerfile:1

FROM debian:trixie-slim AS builder

ARG BLOOD_VERSION=0.0.30
ARG BLOOD_SHA256_X86_64=634709a5df3dcea0b6922ad6d48c426cfe92987f1457c4a13e678ab4915cf1ab
ARG BLOOD_SHA256_ARM64=db755c912a1de54152ba1cb7bebcc0cf7266356416df4f29e650df3bae96a387
ARG TARGETARCH

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates clang-19 curl git libc6-dev lld-19 \
 && rm -rf /var/lib/apt/lists/*

# Official Blood installer verifies the pinned archive SHA-256 before extracting it.
RUN set -eu; \
    arch="${TARGETARCH:-$(dpkg --print-architecture)}"; \
    case "$arch" in \
      amd64) blood_arch="linux-x86_64"; blood_sha="${BLOOD_SHA256_X86_64}" ;; \
      arm64) blood_arch="linux-arm64"; blood_sha="${BLOOD_SHA256_ARM64}" ;; \
      *) echo "unsupported arch: $arch" >&2; exit 1 ;; \
    esac; \
    archive="blood-${BLOOD_VERSION}-${blood_arch}.tar.gz"; \
    curl -fsSL "https://raw.githubusercontent.com/anomalyco/blood/v${BLOOD_VERSION}/tools/install/install.sh" -o /tmp/install.sh; \
    curl -fsSL "https://github.com/anomalyco/blood/releases/download/v${BLOOD_VERSION}/${archive}" -o "/tmp/${archive}"; \
    printf '%s  %s\n' "$blood_sha" "$archive" > /tmp/SHA256SUMS.txt; \
    sh /tmp/install.sh --version "${BLOOD_VERSION}" --root /opt/blood --archive "/tmp/${archive}" --checksums /tmp/SHA256SUMS.txt; \
    rm -f /tmp/install.sh "/tmp/${archive}" /tmp/SHA256SUMS.txt

ENV PATH=/opt/blood/bin:/usr/lib/llvm-19/bin:$PATH \
    BLOOD_HOME=/opt/blood

WORKDIR /src

COPY package.blood package.lock ./
RUN blood pkg fetch

COPY src ./src

# BLOOD_CPU=generic keeps the binary portable across older x86-64 hosts.
RUN --mount=type=cache,id=pulse-blood-cache,target=/src/.blood \
    BLOOD_CPU=generic blood --frozen build --release --opt 3 --lto thin -o /out/pulse

COPY templates ./templates
RUN find templates -type d -exec chmod 0755 {} + \
 && find templates -type f -exec chmod 0644 {} +

# Minimal export stage for extracting the compiled binary in CI without pulling a runtime image.
FROM scratch AS binary

COPY --from=builder /out/pulse /pulse-linux-amd64

# Fetches Xray binary for the built-in prober (only built for the `full` target).
# Override XRAY_DOWNLOAD_URL to bundle a custom Xray-compatible core or fork.
FROM debian:trixie-slim AS xray-fetcher

ARG TARGETARCH
ARG XRAY_VERSION=v26.12.22
ARG XRAY_DOWNLOAD_URL=""

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl unzip \
 && rm -rf /var/lib/apt/lists/*

RUN set -eu; \
    arch="${TARGETARCH:-amd64}"; \
    case "$arch" in \
      amd64) asset="Xray-linux-64.zip" ;; \
      arm64) asset="Xray-linux-arm64-v8a.zip" ;; \
      *) echo "unsupported arch: $arch" >&2; exit 1 ;; \
    esac; \
    url="${XRAY_DOWNLOAD_URL:-https://github.com/XTLS/Xray-core/releases/download/${XRAY_VERSION}/${asset}}"; \
    curl -fsSL "$url" -o /tmp/xray.dl; \
    if head -c 2 /tmp/xray.dl | grep -q 'PK'; then \
      unzip -q -o /tmp/xray.dl xray -d /out; \
    else \
      mkdir -p /out && mv /tmp/xray.dl /out/xray; \
    fi; \
    chmod 0755 /out/xray; \
    rm -f /tmp/xray.dl

# Slim distroless runtime: pure pulse without Xray (~44 MB).
# Build with: docker build --target slim -t pulse:slim .
FROM gcr.io/distroless/base-debian13 AS slim

COPY --from=builder /out/pulse /app/pulse
COPY --from=builder /src/templates /app/templates

WORKDIR /app

ENV LISTEN_ADDR=0.0.0.0:4000

USER 1000

EXPOSE 4000

ENTRYPOINT ["/app/pulse"]

# Default full distroless runtime: pulse + bundled Xray for `checker: builtin`.
# Zero temp files on disk (config piped via `xray run -c stdin:`), keeps `read_only: true`.
FROM slim AS full

COPY --from=xray-fetcher /out/xray /usr/local/bin/xray

ENV XRAY_BIN=/usr/local/bin/xray
