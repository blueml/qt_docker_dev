# syntax=docker/dockerfile:1
# Build Qt from source on Debian bookworm.
#
#   docker build --target artifacts --output type=local,dest=qt6 .
#
FROM debian:bookworm AS builder

ARG DEBIAN_FRONTEND=noninteractive
ARG QT_VERSION=6.12.1
# Install prefix. Defaults to the host artifact directory so the tree is
# usable in place after extraction.
ARG QT_PREFIX=/home/marcus/projects/github/qt_docker_dev/qt6
# Space separated list of modules to skip (e.g. "qtwebengine qtwebview").
ARG QT_SKIP="qtwebengine qtwebview"
ARG JOBS=0
ARG BUILD_TYPE=Release

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential ca-certificates curl xz-utils \
        cmake ninja-build pkg-config perl python3 git gperf bison flex \
        libssl-dev libglib2.0-dev libdbus-1-dev libfontconfig1-dev \
        libfreetype-dev libharfbuzz-dev libpng-dev libjpeg-dev libicu-dev \
        libpcre2-dev zlib1g-dev libzstd-dev libdrm-dev libgbm-dev \
        libgl-dev libegl-dev libgles-dev libvulkan-dev libxkbcommon-dev \
        libxkbcommon-x11-dev libx11-dev libx11-xcb-dev libxext-dev \
        libxi-dev libxrender-dev libxfixes-dev libxcb1-dev libxcb-glx0-dev \
        libxcb-icccm4-dev libxcb-image0-dev libxcb-keysyms1-dev \
        libxcb-randr0-dev libxcb-render-util0-dev libxcb-render0-dev \
        libxcb-shape0-dev libxcb-shm0-dev libxcb-sync-dev libxcb-util-dev \
        libxcb-xfixes0-dev libxcb-xinerama0-dev libxcb-xkb-dev \
        libxcb-cursor-dev libwayland-dev wayland-protocols \
        libinput-dev libudev-dev libmtdev-dev libevdev-dev \
        libcups2-dev libsqlite3-dev libpulse-dev libasound2-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN set -eux; \
    major_minor="${QT_VERSION%.*}"; \
    url="https://download.qt.io/official_releases/qt/${major_minor}/${QT_VERSION}/single/qt-everywhere-src-${QT_VERSION}.tar.xz"; \
    curl -fL --retry 5 -o qt.tar.xz "$url"; \
    tar -xf qt.tar.xz; \
    rm qt.tar.xz; \
    mv "qt-everywhere-src-${QT_VERSION}" qt-src

WORKDIR /build
RUN set -eux; \
    skips=""; \
    for m in ${QT_SKIP}; do skips="$skips -skip $m"; done; \
    /src/qt-src/configure \
        -prefix "${QT_PREFIX}" \
        -release \
        -nomake examples -nomake tests \
        $skips \
        -- -GNinja -DCMAKE_BUILD_TYPE="${BUILD_TYPE}"

RUN cmake --build . --parallel "${JOBS}"
RUN cmake --install .

# Dev image: toolchain plus the installed Qt.
FROM builder AS dev
ARG QT_PREFIX=/home/marcus/projects/github/qt_docker_dev/qt6
ENV PATH="${QT_PREFIX}/bin:${PATH}"
WORKDIR /workspace

# Only the install tree; export with --output type=local.
FROM scratch AS artifacts
ARG QT_PREFIX=/home/marcus/projects/github/qt_docker_dev/qt6
COPY --from=builder ${QT_PREFIX}/ /
