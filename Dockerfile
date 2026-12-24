# --- Download jujutsu. The checksum pins the archive, so BuildKit can cache
# the download. Update JJ_VERSION and both checksums together.
ARG JJ_VERSION=0.48.0
ARG TARGETARCH
ARG UV_IMAGE=ghcr.io/astral-sh/uv:0.14.0-trixie-slim@sha256:0b87012c8205662b20c0bd21ac93d06455e7b1d44a2c9a07ff41c02c397ce7c8

FROM scratch AS jj-archive-amd64
ARG JJ_VERSION
ADD --checksum=sha256:8b9f6a597d9c06a6e12cc4462438ce0b19c8bf493344423f8d66a099601ffd2e \
    https://github.com/jj-vcs/jj/releases/download/v${JJ_VERSION}/jj-v${JJ_VERSION}-x86_64-unknown-linux-musl.tar.gz /jj.tar.gz

FROM scratch AS jj-archive-arm64
ARG JJ_VERSION
ADD --checksum=sha256:70e76772b37f5ef6bab8f896958b9bff9c9ace880b7219f7ca22a31887603dd9 \
    https://github.com/jj-vcs/jj/releases/download/v${JJ_VERSION}/jj-v${JJ_VERSION}-aarch64-unknown-linux-musl.tar.gz /jj.tar.gz

FROM jj-archive-${TARGETARCH} AS jj-archive

FROM ${UV_IMAGE} AS jj-extract
RUN --mount=from=jj-archive,target=/archive \
    tar -xzf /archive/jj.tar.gz -C / ./jj

FROM ${UV_IMAGE}

RUN <<EOF
    set -eu
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y --no-install-recommends curl git-core ca-certificates libatomic1
    rm -rf /var/lib/apt/lists/*
EOF

# --- Install jujutsu
COPY --from=jj-extract /jj /usr/local/bin/jj

# --- Install repoactive
RUN --mount=type=bind,target=/app <<EOF
    set -eu
    uv --no-cache tool install --compile-bytecode /app
EOF

WORKDIR /src

ENTRYPOINT ["repoactive"]
