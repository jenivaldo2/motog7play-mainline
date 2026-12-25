#!/bin/sh
# Install build dependencies on postmarketOS / Alpine Linux.
set -eu

if ! command -v apk >/dev/null 2>&1; then
    echo "Error: apk not found. This script is for postmarketOS/Alpine." >&2
    exit 1
fi

# Use sudo or doas when not running as root.
if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
elif command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
elif command -v doas >/dev/null 2>&1; then
    SUDO="doas"
else
    echo "Error: run as root or install sudo/doas first." >&2
    exit 1
fi

$SUDO apk add \
    dtc \
    gcc \
    build-base \
    clang \
    lld \
    llvm \
    bison \
    flex \
    bc \
    perl \
    python3 \
    openssl-dev \
    elfutils-dev \
    linux-headers \
    git \
    make \
    rsync \
    cpio \
    xz \
    zstd \
    kmod

echo "Dependencies installed."

