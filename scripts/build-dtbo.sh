#!/bin/sh
# Compile the Moto G7 Play (channel) device tree.
#
# Usage:
#   ./compile.sh
#   K=/path/to/linux ./compile.sh
#   K=/path/to/linux ./compile.sh /path/to/output.dtb
#
# The kernel tree should match the running device's kernel version.
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT_DIR=${PROJECT_DIR:-"$(dirname "$SCRIPT_DIR")"}

if [ -f "$SCRIPT_DIR/env.sh" ]; then
    . "$SCRIPT_DIR/env.sh" >/dev/null
fi
K=${K:-"$PROJECT_DIR/linux"}
DTS=${DTS:-"$PROJECT_DIR/dts/sdm632-motorola-channel.dts"}
OUT=${1:-"$PROJECT_DIR/sdm632-motorola-channel.dtb"}
EXPECTED_KERNEL=${EXPECTED_KERNEL:-$(uname -r | sed -n 's/^\([0-9][0-9]*\.[0-9][0-9]*\(\.[0-9][0-9]*\)\?\).*/\1/p')}

if [ ! -f "$DTS" ]; then
    echo "Error: DTS not found: $DTS" >&2
    exit 1
fi

if [ ! -d "$K/include" ] || [ ! -d "$K/arch/arm64/boot/dts/qcom" ]; then
    echo "Error: kernel tree not found at: $K" >&2
    echo "Set it with: K=/path/to/linux ./compile.sh" >&2
    exit 1
fi

for tool in cpp dtc; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "Error: $tool not found. Run ./dependencies-install.sh first." >&2
        exit 1
    fi
done

# Warn if the kernel tree is not the expected version.
if [ -f "$K/Makefile" ]; then
    VERSION=$(sed -n 's/^VERSION = //p' "$K/Makefile" | head -n 1)
    PATCHLEVEL=$(sed -n 's/^PATCHLEVEL = //p' "$K/Makefile" | head -n 1)
    SUBLEVEL=$(sed -n 's/^SUBLEVEL = //p' "$K/Makefile" | head -n 1)
    KERNEL_VERSION="$VERSION.$PATCHLEVEL.$SUBLEVEL"
    echo "Kernel tree: $K ($KERNEL_VERSION)"
    if [ "$KERNEL_VERSION" != "$EXPECTED_KERNEL" ]; then
        echo "Warning: expected kernel $EXPECTED_KERNEL, found $KERNEL_VERSION." >&2
        echo "Modules built for another kernel may not load." >&2
    fi
fi

TMP_DTS=$(mktemp)
trap 'rm -f "$TMP_DTS"' EXIT INT TERM

cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp \
    -I "$K/include" \
    -I "$K/arch/arm64/boot/dts" \
    -I "$K/arch/arm64/boot/dts/qcom" \
    -I "$K/scripts/dtc/include-prefixes" \
    -I "$PROJECT_DIR/dts" \
    "$DTS" > "$TMP_DTS"

dtc -@ -I dts -O dtb -o "$OUT" "$TMP_DTS"

echo "Built: $OUT"
ls -lh "$OUT"
if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$OUT"
fi

