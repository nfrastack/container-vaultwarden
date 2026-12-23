# SPDX-FileCopyrightText: © 2026 Nfrastack <code@nfrastack.com>
#
# SPDX-License-Identifier: MIT

ARG \
    BASE_IMAGE

FROM ${BASE_IMAGE}

LABEL \
        org.opencontainers.image.title="Vaultwarden" \
        org.opencontainers.image.description="Containerized password manager" \
        org.opencontainers.image.url="https://hub.docker.com/r/nfrastack/vaultwarden" \
        org.opencontainers.image.documentation="https://github.com/nfrastack/container-vaultwarden/blob/main/README.md" \
        org.opencontainers.image.source="https://github.com/nfrastack/container-vaultwarden.git" \
        org.opencontainers.image.authors="Nfrastack <code@nfrastack.com>" \
        org.opencontainers.image.vendor="Nfrastack <https://www.nfrastack.com>" \
        org.opencontainers.image.licenses="MIT"

ARG \
    VAULTWARDEN_VERSION="1.38.0" \
    VAULTWARDEN_REPO_URL="https://github.com/dani-garcia/vaultwarden" \
    VAULTWARDEN_WEBVAULT_VERSION="v2026.11.5+0" \
    VAULTWARDEN_WEBVAULT_REPO_URL="https://github.com/vaultwarden/vw_web_builds" \
    RUST_VERSION="stable" \
 \
    GIT_SHA
COPY CHANGELOG.md /usr/src/container/CHANGELOG.md
COPY LICENSE /usr/src/container/LICENSE
COPY README.md /usr/src/container/README.md

ENV \
    IMAGE_NAME="nfrastack/vaultwarden" \
    IMAGE_REPO_URL="https://github.com/nfrastack/container-vaultwarden/"

COPY build-assets /build-assets

RUN echo "" && \
    set -a && \
    BUILD_ENV=" \
                ENABLE_NGINX=FALSE \
                NGINX_SITE_ENABLED=vaultwarden \
                NGINX_CREATE_SAMPLE_HTML=FALSE \
              " \
              && \
    VAULTWARDEN_BUILD_DEPS_ALPINE=" \
                                    build-base \
                                    git \
                                    libpq-dev \
                                    mariadb-connector-c-dev \
                                    openssl-dev \
                                  " \
                                  && \
    VAULTWARDEN_WEBVAULT_BUILD_DEPS_ALPINE=" \
                                               nodejs \
                                               npm \
                                               python3-dev \
                                           " \
                                           && \
    VAULTWARDEN_RUN_DEPS_ALPINE=" \
                                    libpq \
                                    mariadb-connector-c \
                                  " \
                                  && \
    \

    nfx build log image && \
    nfx user add --uid 1000 --gid 1000 --group vaultwarden --home /dev/null --shell /sbin/nologin vaultwarden && \
    nfx package update && \
    nfx package upgrade && \
    nfx package install \
                        VAULTWARDEN_BUILD_DEPS \
                        VAULTWARDEN_WEBVAULT_BUILD_DEPS \
                        VAULTWARDEN_RUN_DEPS \
                        && \
    eval "$(nfx build repo clone "${VAULTWARDEN_REPO_URL}" "${VAULTWARDEN_VERSION}")" && \
    cd "${GIT_REPO_SRC_VAULTWARDEN}" && \
    nfx package build rust "${RUST_VERSION}" buildtime && \
    export PATH="/root/.cargo/bin:${PATH}" && \
    nfx build assets /build-assets/vaultwarden/src "${GIT_REPO_SRC_VAULTWARDEN}" && \
    nfx build assets scripts /build-assets/vaultwarden/scripts && \
    touch \
            build.rs \
            src/main.rs \
            && \
    export RUSTFLAGS="-C target-feature=-crt-static" && \
    cargo build \
                --features "mysql,postgresql,sqlite,enable_mimalloc" \
                --profile "release" \
                && \
    mkdir -p /app && \
    cp -aR /usr/src/vaultwarden/target/release/vaultwarden /app && \
    mkdir -p /container/data/vaultwarden/ && \
    cp -aR .env.template /container/data/vaultwarden/env.options && \
    nfx build log add "Vaultwarden" "${VAULTWARDEN_VERSION}" "${VAULTWARDEN_REPO_URL}" && \
    nfx build repo clone "${VAULTWARDEN_WEBVAULT_REPO_URL}" "${VAULTWARDEN_WEBVAULT_VERSION}" /usr/src/vaultwarden_webvault && \
    cd /usr/src/vaultwarden_webvault && \
    nfx build assets /build-assets/vaultwarden_webvault/src /usr/src/vaultwarden_webvault && \
    nfx build assets scripts /build-assets/vaultwarden_webvault/scripts && \
    npm ci && \
    cd /usr/src/vaultwarden_webvault/apps/web && \
    npm run dist:oss:selfhost && \
    cp -aR /usr/src/vaultwarden_webvault/apps/web/build /app/web-vault && \
    nfx build log add "Vaultwarden Web Vault" "${VAULTWARDEN_WEBVAULT_VERSION}" "${VAULTWARDEN_WEBVAULT_REPO_URL}" && \
    \
    nfx package remove \
                    VAULTWARDEN_BUILD_DEPS \
                    VAULTWARDEN_WEBVAULT_BUILD_DEPS \
                    && \
    nfx package cleanup && \
    nfx build sbom snapshot

COPY rootfs /

