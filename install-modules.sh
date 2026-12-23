#!/bin/sh
# Install prebuilt Moto G7 Play modules for the running kernel.
#
# Usage:
#   ./install-modules.sh /path/to/folder-with-ko-files
#   ./install-modules.sh ../wcn36xx.ko
#
# Modules that replace in-tree drivers go to updates/.
# Out-of-tree modules go to extra/.
set -eu

SRC=${1:-./modules}
KERNEL_RELEASE=$(uname -r)
MODULE_DIR="/lib/modules/$KERNEL_RELEASE"

if [ "$KERNEL_RELEASE" != "7.0.9-msm8953" ]; then
    echo "Error: these modules are for kernel 7.0.9-msm8953." >&2
    echo "Running kernel: $KERNEL_RELEASE" >&2
    exit 1
fi

if [ ! -e "$SRC" ]; then
    echo "Error: not found: $SRC" >&2
    echo "Usage: $0 /path/to/folder-with-ko-files" >&2
    exit 1
fi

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

install_one() {
    ko=$1
    name=$(basename "$ko")

    vermagic=$(modinfo -F vermagic "$ko" 2>/dev/null || true)
    case "$vermagic" in
        "$KERNEL_RELEASE"*) ;;
        *)
            echo "Error: $name vermagic does not match $KERNEL_RELEASE" >&2
            echo "  vermagic: $vermagic" >&2
            exit 1
            ;;
    esac

    case "$name" in
        wcn36xx.ko|novatek-nvt-ts.ko|tas2560.ko|venus-*.ko)
            dest="$MODULE_DIR/updates"
            ;;
        *)
            dest="$MODULE_DIR/extra"
            ;;
    esac

    $SUDO mkdir -p "$dest"
    $SUDO cp "$ko" "$dest/$name"
    echo "Installed $name -> $dest/"
}

if [ -f "$SRC" ]; then
    install_one "$SRC"
else
    found=0
    for ko in "$SRC"/*.ko; do
        [ -e "$ko" ] || continue
        found=1
        install_one "$ko"
    done
    if [ "$found" -eq 0 ]; then
        echo "Error: no .ko files found in $SRC" >&2
        exit 1
    fi
fi

$SUDO depmod -a "$KERNEL_RELEASE"

# Load Wi-Fi now; on the next boot udev should load it by modalias.
if $SUDO modprobe wcn36xx; then
    echo "wcn36xx loaded."
else
    echo "Warning: modprobe wcn36xx failed. Check: dmesg | tail -n 50" >&2
fi

echo
echo "Network interfaces:"
ip -br link 2>/dev/null || ip link
