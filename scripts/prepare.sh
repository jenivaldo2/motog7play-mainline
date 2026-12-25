#!/bin/sh
# Prepare the pinned kernel tree with the running device's config.
#
# What it does:
#   1. Finds the running kernel config in /boot
#      (falls back to /proc/config.gz).
#   2. Saves a copy in configs/config-<kernel-release> for the repo.
#   3. Installs it as linux/.config (backing up any previous one).
#   4. Runs olddefconfig + modules_prepare, unless --config-only.
#
# No sudo is used normally: /boot configs are usually world-readable
# and the project/kernel folders belong to the user. Root is only
# requested to read the config if permissions require it.
#
# Usage:
#   ./prepare.sh
#   ./prepare.sh --config-only
#   CONFIG_SRC=/boot/config-7.0.9-msm8953 ./prepare.sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT_DIR=${PROJECT_DIR:-"$(dirname "$SCRIPT_DIR")"}

if [ -f "$SCRIPT_DIR/env.sh" ]; then
    . "$SCRIPT_DIR/env.sh" >/dev/null
fi

KERNEL_DIR=${KERNEL_DIR:-"$PROJECT_DIR/linux"}
KVER=$(uname -r)
CONFIG_ONLY=0

case "${1:-}" in
    "") ;;
    --config-only) CONFIG_ONLY=1 ;;
    *) echo "Usage: $0 [--config-only]" >&2; exit 1 ;;
esac

die() { echo "Error: $*" >&2; exit 1; }

[ -d "$KERNEL_DIR" ] || die "kernel tree not found: $KERNEL_DIR (run ./download-kernel.sh first)"

# Find the running kernel's config.
CONFIG_SRC=${CONFIG_SRC:-}
if [ -z "$CONFIG_SRC" ]; then
    for candidate in \
        "/boot/config-$KVER" \
        "/boot/config" \
        "/proc/config.gz"
    do
        if [ -e "$candidate" ]; then
            CONFIG_SRC=$candidate
            break
        fi
    done
fi
[ -n "$CONFIG_SRC" ] && [ -e "$CONFIG_SRC" ] || \
    die "kernel config not found in /boot or /proc/config.gz"

# Root helper, only if the config is not readable by the user.
run_root() {
    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    elif command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    elif command -v doas >/dev/null 2>&1; then
        doas "$@"
    else
        die "need root to read $CONFIG_SRC, but sudo/doas not found"
    fi
}

TMP_CONFIG=$(mktemp)
trap 'rm -f "$TMP_CONFIG"' EXIT INT TERM

case "$CONFIG_SRC" in
    *.gz)
        if [ -r "$CONFIG_SRC" ]; then
            zcat "$CONFIG_SRC" > "$TMP_CONFIG"
        else
            run_root zcat "$CONFIG_SRC" > "$TMP_CONFIG"
        fi
        ;;
    *)
        if [ -r "$CONFIG_SRC" ]; then
            cp "$CONFIG_SRC" "$TMP_CONFIG"
        else
            run_root cat "$CONFIG_SRC" > "$TMP_CONFIG"
        fi
        ;;
esac

grep -q '^CONFIG_' "$TMP_CONFIG" || die "$CONFIG_SRC does not look like a kernel config"

# Save a copy in the repository and install it in the kernel tree.
mkdir -p "$PROJECT_DIR/configs"
SAVED_CONFIG="$PROJECT_DIR/configs/config-$KVER"
cp "$TMP_CONFIG" "$SAVED_CONFIG"
chmod 644 "$SAVED_CONFIG"

if [ -f "$KERNEL_DIR/.config" ] && ! cmp -s "$TMP_CONFIG" "$KERNEL_DIR/.config"; then
    cp "$KERNEL_DIR/.config" "$KERNEL_DIR/.config.bak-prepare"
    echo "Previous linux/.config saved as linux/.config.bak-prepare"
fi
cp "$TMP_CONFIG" "$KERNEL_DIR/.config"
chmod 644 "$KERNEL_DIR/.config"

echo "Config source: $CONFIG_SRC"
echo "Saved copy:    $SAVED_CONFIG"
echo "Installed:     $KERNEL_DIR/.config"
if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$SAVED_CONFIG"
fi
grep -E '^CONFIG_WCN36XX=|^# CONFIG_WCN36XX is not set' "$SAVED_CONFIG" || \
    echo "CONFIG_WCN36XX: not present in config"

if [ "$CONFIG_ONLY" -eq 1 ]; then
    echo "Config-only mode: skipping olddefconfig/modules_prepare."
    exit 0
fi

# Check the tree version matches the running kernel base version.
BASE_VERSION=$(make -s -C "$KERNEL_DIR" kernelversion)
case "$KVER" in
    "$BASE_VERSION"|"$BASE_VERSION"-*) ;;
    *) die "kernel tree is $BASE_VERSION, running kernel is $KVER" ;;
esac

make -C "$KERNEL_DIR" ARCH=arm64 LLVM=1 LOCALVERSION= olddefconfig
make -C "$KERNEL_DIR" ARCH=arm64 LLVM=1 LOCALVERSION= modules_prepare

echo "Kernel tree prepared: $KERNEL_DIR ($KVER)"

