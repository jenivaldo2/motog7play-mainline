#!/bin/sh
# Download the pinned msm8953-mainline kernel used by this port.
#
# Kernel: v7.0.9-r0
# Destination: ./linux (inside the current project directory)
#
# Usage, from the project root:
#   ./download-kernel.sh
set -eu

PROJECT_DIR=$(pwd)
KERNEL_DIR="$PROJECT_DIR/linux"
KERNEL_REPO="https://github.com/msm8953-mainline/linux.git"
KERNEL_TAG="v7.0.9-r0"

if ! command -v git >/dev/null 2>&1; then
    echo "Error: git not found. Run ./dependencies-install.sh first." >&2
    exit 1
fi

if [ -d "$KERNEL_DIR/.git" ]; then
    echo "Kernel tree already exists: $KERNEL_DIR"

    if [ -n "$(git -C "$KERNEL_DIR" status --porcelain)" ]; then
        echo "Error: $KERNEL_DIR has local changes." >&2
        echo "Commit, stash or remove them before switching to $KERNEL_TAG." >&2
        exit 1
    fi

    git -C "$KERNEL_DIR" fetch --depth 1 origin tag "$KERNEL_TAG"
    git -C "$KERNEL_DIR" checkout "$KERNEL_TAG"
elif [ -e "$KERNEL_DIR" ]; then
    echo "Error: $KERNEL_DIR exists but is not a git repository." >&2
    echo "Move or remove it, then run this script again." >&2
    exit 1
else
    git clone \
        --depth 1 \
        --branch "$KERNEL_TAG" \
        --single-branch \
        "$KERNEL_REPO" \
        "$KERNEL_DIR"
fi

# Verify the checked-out kernel version.
VERSION=$(sed -n 's/^VERSION = //p' "$KERNEL_DIR/Makefile" | head -n 1)
PATCHLEVEL=$(sed -n 's/^PATCHLEVEL = //p' "$KERNEL_DIR/Makefile" | head -n 1)
SUBLEVEL=$(sed -n 's/^SUBLEVEL = //p' "$KERNEL_DIR/Makefile" | head -n 1)
KERNEL_VERSION="$VERSION.$PATCHLEVEL.$SUBLEVEL"

if [ "$KERNEL_VERSION" != "7.0.9" ]; then
    echo "Error: expected kernel 7.0.9, found $KERNEL_VERSION." >&2
    exit 1
fi

echo "Kernel ready:"
echo "  Directory: $KERNEL_DIR"
echo "  Tag:       $KERNEL_TAG"
echo "  Version:   $KERNEL_VERSION"
echo "  Commit:    $(git -C "$KERNEL_DIR" rev-parse HEAD)"
echo
echo "Load the paths with:"
echo "  . ./env.sh"
