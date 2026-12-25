#!/bin/sh
# Download the msm8953-mainline kernel matching the running device.
#
# The version is detected from `uname -r` instead of being pinned to
# one release. For example, a device running 7.0.9-msm8953 gets the
# v7.0.9-rN tag; a device on a newer postmarketOS kernel gets that
# kernel's tag instead.
#
# The exact -rN revision is taken from the installed Alpine kernel
# package when available. Otherwise the newest matching v<base>-rN
# tag is used, with a warning if there is more than one.
#
# Overrides:
#   KERNEL_TAG=v7.0.9-r0 ./download-kernel.sh
#   KERNEL_RELEASE=7.0.9-msm8953 ./download-kernel.sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT_DIR=${PROJECT_DIR:-"$(dirname "$SCRIPT_DIR")"}

if [ -f "$SCRIPT_DIR/env.sh" ]; then
    . "$SCRIPT_DIR/env.sh" >/dev/null
fi

KERNEL_DIR=${KERNEL_DIR:-"$PROJECT_DIR/linux"}
KERNEL_REPO=${KERNEL_REPO:-"https://github.com/msm8953-mainline/linux.git"}
KERNEL_RELEASE=${KERNEL_RELEASE:-$(uname -r)}
BASE_VERSION=$(printf '%s\n' "$KERNEL_RELEASE" | sed -n 's/^\([0-9][0-9]*\.[0-9][0-9]*\(\.[0-9][0-9]*\)\?\).*/\1/p')

die() { echo "Error: $*" >&2; exit 1; }

[ -n "$BASE_VERSION" ] || die "could not parse kernel version from: $KERNEL_RELEASE"
command -v git >/dev/null 2>&1 || die "git not found. Run ./dependencies-install.sh first."

# Detect the exact tag.
KERNEL_TAG=${KERNEL_TAG:-}

if [ -z "$KERNEL_TAG" ] && command -v apk >/dev/null 2>&1; then
    for pkg in linux-postmarketos-qcom-msm8953 linux-qcom-msm8953; do
        installed=$(apk list -I "$pkg" 2>/dev/null | head -n 1 || true)
        revision=$(printf '%s\n' "$installed" | sed -n "s/.*-$BASE_VERSION-\(r[0-9][0-9]*\).*/\1/p")
        if [ -n "$revision" ]; then
            KERNEL_TAG="v$BASE_VERSION-$revision"
            echo "Detected installed kernel package: $installed"
            break
        fi
    done
fi

if [ -z "$KERNEL_TAG" ]; then
    echo "Looking for msm8953-mainline tags matching v$BASE_VERSION..."
    candidates=$(git ls-remote --tags "$KERNEL_REPO" \
        "refs/tags/v$BASE_VERSION" "refs/tags/v$BASE_VERSION-r*" |
        sed 's|.*refs/tags/||; s|\^{}$||' | sort -u)

    [ -n "$candidates" ] || die "no tag found for kernel $BASE_VERSION in $KERNEL_REPO. Set KERNEL_TAG manually."

    count=$(printf '%s\n' "$candidates" | wc -l)
    KERNEL_TAG=$(printf '%s\n' "$candidates" | sort -V | tail -n 1)
    if [ "$count" -gt 1 ]; then
        echo "Warning: multiple tags match $BASE_VERSION:" >&2
        printf '%s\n' "$candidates" >&2
        echo "Using $KERNEL_TAG. Override with KERNEL_TAG=<tag> if needed." >&2
    fi
fi

echo "Running kernel: $KERNEL_RELEASE"
echo "Kernel tag:     $KERNEL_TAG"
echo "Destination:    $KERNEL_DIR"

if [ -d "$KERNEL_DIR/.git" ]; then
    if [ -n "$(git -C "$KERNEL_DIR" status --porcelain)" ]; then
        die "$KERNEL_DIR has local changes. Commit, stash or remove them first."
    fi
    git -C "$KERNEL_DIR" fetch --depth 1 origin tag "$KERNEL_TAG"
    git -C "$KERNEL_DIR" checkout "$KERNEL_TAG"
elif [ -e "$KERNEL_DIR" ]; then
    die "$KERNEL_DIR exists but is not a git repository. Move or remove it first."
else
    git clone --depth 1 --branch "$KERNEL_TAG" --single-branch \
        "$KERNEL_REPO" "$KERNEL_DIR"
fi

VERSION=$(sed -n 's/^VERSION = //p' "$KERNEL_DIR/Makefile" | head -n 1)
PATCHLEVEL=$(sed -n 's/^PATCHLEVEL = //p' "$KERNEL_DIR/Makefile" | head -n 1)
SUBLEVEL=$(sed -n 's/^SUBLEVEL = //p' "$KERNEL_DIR/Makefile" | head -n 1)
TREE_VERSION="$VERSION.$PATCHLEVEL.$SUBLEVEL"

[ "$TREE_VERSION" = "$BASE_VERSION" ] || \
    die "expected kernel $BASE_VERSION, downloaded tree is $TREE_VERSION"

echo "Kernel ready:"
echo "  Directory: $KERNEL_DIR"
echo "  Tag:       $KERNEL_TAG"
echo "  Version:   $TREE_VERSION"
echo "  Commit:    $(git -C "$KERNEL_DIR" rev-parse HEAD)"
echo
echo "Next: ./prepare.sh"

