#!/bin/sh
# motog7play-mainline - single entry point.
#
# The other scripts live in scripts/. This file is the only script in
# the project root and offers, per module or for all of them:
#   build    compile the driver source in drivers/<module>/
#   backup   copy the installed .ko to a catalogued backup folder
#   install  back up the old .ko first, then install the new one
#   restore  put a catalogued backup back (backing up the current one)
#
# Usage:
#   ./compile.sh                      interactive menu
#   ./compile.sh build   wcn36xx
#   ./compile.sh backup  drv2624
#   ./compile.sh install panel-motorola-channel-569-djn
#   ./compile.sh restore wcn36xx [timestamp]
#   ./compile.sh build|backup|install all
#   ./compile.sh list                 modules and their backups
#   ./compile.sh dtb                  build the device tree (.dtb)
#   ./compile.sh deps|download|prepare
#
# Backups are catalogued as:
#   backups/modules/<kernel>/<module>/<YYYYMMDD-HHMMSS>/
#       <module>.ko  +  metadata.txt (original path, sha256, vermagic)
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT_DIR=${PROJECT_DIR:-"$SCRIPT_DIR"}
SCRIPTS_DIR="$PROJECT_DIR/scripts"

if [ -f "$SCRIPTS_DIR/env.sh" ]; then
    . "$SCRIPTS_DIR/env.sh" >/dev/null
fi
K=${K:-"$PROJECT_DIR/linux"}
KERNEL_RELEASE=${KERNEL_RELEASE:-$(uname -r)}
MODULES_ROOT=${MODULES_ROOT:-/lib/modules}
MODULES_DIR="$MODULES_ROOT/$KERNEL_RELEASE"
BACKUP_DIR=${BACKUP_DIR:-"$PROJECT_DIR/backups/modules"}

# Modules with source in drivers/ can be built. The others are known
# modules of this port: they can be backed up, installed from a .ko
# placed in drivers/<module>/ or prebuilt/, and restored.
BUILDABLE="wcn36xx drv2624 panel-motorola-channel-569-djn"
KNOWN="$BUILDABLE novatek-nvt-ts tas2560 venus-core venus-dec venus-enc"

die() { echo "Error: $*" >&2; exit 1; }

# Privilege only for writing into /lib/modules (never for backups).
if [ "${USE_SUDO:-1}" = "0" ] || [ "$(id -u)" -eq 0 ]; then
    SUDO=""
elif command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
elif command -v doas >/dev/null 2>&1; then
    SUDO="doas"
else
    SUDO=""
fi

is_known() {
    case " $KNOWN " in *" $1 "*) return 0 ;; *) return 1 ;; esac
}

# Where a module is installed today (empty if not installed).
installed_path() {
    find "$MODULES_DIR" -name "$1.ko" -o -name "$1.ko.*" 2>/dev/null | head -n 1
}

# Default install folder when the module is not installed yet.
default_dest() {
    case "$1" in
        wcn36xx|novatek-nvt-ts|tas2560|venus-*)
            echo "$MODULES_DIR/updates" ;;
        *)
            echo "$MODULES_DIR/extra" ;;
    esac
}

vermagic_of() {
    if command -v modinfo >/dev/null 2>&1; then
        modinfo -F vermagic "$1" 2>/dev/null || echo "unknown"
    else
        echo "unknown (modinfo not found)"
    fi
}

# backup_module <module> [reason] -> prints the backup folder
backup_module() {
    mod=$1
    reason=${2:-manual}
    src=$(installed_path "$mod")
    if [ -z "$src" ]; then
        echo "[$mod] not installed in $MODULES_DIR, nothing to back up." >&2
        return 1
    fi
    stamp=$(date +%Y%m%d-%H%M%S)
    dest="$BACKUP_DIR/$KERNEL_RELEASE/$mod/$stamp"
    # Two backups in the same second: add a suffix instead of mixing.
    n=1
    while [ -e "$dest" ]; do
        n=$((n + 1))
        dest="$BACKUP_DIR/$KERNEL_RELEASE/$mod/$stamp-$n"
    done
    mkdir -p "$dest"
    cp "$src" "$dest/$mod.ko"
    {
        echo "module=$mod"
        echo "kernel=$KERNEL_RELEASE"
        echo "date=$(date '+%Y-%m-%d %H:%M:%S %z')"
        echo "reason=$reason"
        echo "original_path=$src"
        echo "vermagic=$(vermagic_of "$src")"
        if command -v sha256sum >/dev/null 2>&1; then
            echo "sha256=$(sha256sum "$dest/$mod.ko" | cut -d' ' -f1)"
        fi
    } > "$dest/metadata.txt"
    echo "[$mod] backup: $dest"
}

build_module() {
    mod=$1
    src_dir="$PROJECT_DIR/drivers/$mod"
    [ -d "$src_dir" ] || die "[$mod] no source in drivers/$mod - cannot build."
    [ -d "$K" ] || die "kernel tree not found at $K - run ./compile.sh download first."
    echo "[$mod] building against $K ..."
    make -C "$K" M="$src_dir" ARCH=${ARCH:-arm64} LLVM=${LLVM:-1} modules
    ko="$src_dir/$mod.ko"
    [ -f "$ko" ] || die "[$mod] build finished but $ko was not produced."
    echo "[$mod] built: $ko"
    echo "[$mod] vermagic: $(vermagic_of "$ko")"
    case "$(vermagic_of "$ko")" in
        "$KERNEL_RELEASE"*) ;;
        *) echo "[$mod] WARNING: vermagic does not start with $KERNEL_RELEASE - it may not load on this kernel." >&2 ;;
    esac
}

# Find a freshly built / prebuilt .ko for the module.
new_ko() {
    for cand in "$PROJECT_DIR/drivers/$1/$1.ko" \
                "$PROJECT_DIR/prebuilt/$1.ko" \
                "$PROJECT_DIR/modules/$1.ko"; do
        if [ -f "$cand" ]; then echo "$cand"; return 0; fi
    done
    return 1
}

install_module() {
    mod=$1
    ko=$(new_ko "$mod") || die "[$mod] no .ko found in drivers/$mod/, prebuilt/ or modules/. Build it first: ./compile.sh build $mod"
    # 1. Catalogue the old module before touching it.
    if [ -n "$(installed_path "$mod")" ]; then
        backup_module "$mod" "before-install"
    else
        echo "[$mod] no old module installed, skipping backup."
    fi
    # 2. Install into the same folder the old one lived in.
    old=$(installed_path "$mod")
    if [ -n "$old" ]; then
        dest_dir=$(dirname "$old")
    else
        dest_dir=$(default_dest "$mod")
    fi
    $SUDO mkdir -p "$dest_dir"
    $SUDO cp "$ko" "$dest_dir/$mod.ko"
    echo "[$mod] installed: $dest_dir/$mod.ko"
    # 3. Refresh the module index.
    if [ "${USE_SUDO:-1}" != "0" ] && command -v depmod >/dev/null 2>&1; then
        $SUDO depmod -a "$KERNEL_RELEASE" || echo "Warning: depmod failed." >&2
    fi
    if [ "$mod" = "wcn36xx" ] && [ "${USE_SUDO:-1}" != "0" ]; then
        $SUDO modprobe wcn36xx 2>/dev/null \
            && echo "[wcn36xx] loaded." \
            || echo "[wcn36xx] installed; load it with: sudo modprobe wcn36xx" >&2
    fi
}

restore_module() {
    mod=$1
    stamp=${2:-}
    base="$BACKUP_DIR/$KERNEL_RELEASE/$mod"
    [ -d "$base" ] || die "[$mod] no backups in $base"
    if [ -n "$stamp" ]; then
        src_dir="$base/$stamp"
    else
        src_dir=$(ls -1 "$base" | sort | tail -n 1)
        [ -n "$src_dir" ] || die "[$mod] no backups in $base"
        src_dir="$base/$src_dir"
    fi
    [ -f "$src_dir/$mod.ko" ] || die "[$mod] backup not found: $src_dir/$mod.ko (see ./compile.sh list)"
    # Catalogue the current module before replacing it, too.
    if [ -n "$(installed_path "$mod")" ]; then
        backup_module "$mod" "before-restore"
    fi
    dest=""
    if [ -f "$src_dir/metadata.txt" ]; then
        dest=$(sed -n 's/^original_path=//p' "$src_dir/metadata.txt" | head -n 1)
    fi
    [ -n "$dest" ] || dest="$(default_dest "$mod")/$mod.ko"
    $SUDO mkdir -p "$(dirname "$dest")"
    $SUDO cp "$src_dir/$mod.ko" "$dest"
    echo "[$mod] restored from $src_dir -> $dest"
    if [ "${USE_SUDO:-1}" != "0" ] && command -v depmod >/dev/null 2>&1; then
        $SUDO depmod -a "$KERNEL_RELEASE" || echo "Warning: depmod failed." >&2
    fi
}

list_modules() {
    echo "Kernel: $KERNEL_RELEASE"
    echo "Modules dir: $MODULES_DIR"
    echo "Backups: $BACKUP_DIR/$KERNEL_RELEASE"
    echo
    for mod in $KNOWN; do
        inst=$(installed_path "$mod")
        [ -n "$inst" ] || inst="(not installed)"
        src="no source"
        [ -d "$PROJECT_DIR/drivers/$mod" ] && src="drivers/$mod"
        echo "$mod"
        echo "  source:    $src"
        echo "  installed: $inst"
        base="$BACKUP_DIR/$KERNEL_RELEASE/$mod"
        if [ -d "$base" ]; then
            for b in $(ls -1 "$base" | sort); do
                echo "  backup:    $b"
            done
        else
            echo "  backup:    (none)"
        fi
    done
}

# Run an action for one module or for all known modules.
run_for() {
    action=$1
    target=$2
    shift 2
    if [ "$target" = "all" ]; then
        case "$action" in
            build)   mods=$BUILDABLE ;;
            *)       mods=$KNOWN ;;
        esac
        failed=""
        for mod in $mods; do
            "$action"_module "$mod" "$@" || failed="$failed $mod"
        done
        [ -z "$failed" ] || die "failed:$failed"
    else
        is_known "$target" || die "unknown module: $target (known: $KNOWN, or 'all')"
        "$action"_module "$target" "$@"
    fi
}

usage() {
    cat <<EOF
Usage: ./compile.sh [command] [module|all]

Modules: $KNOWN

  build   <module|all>     compile drivers/<module>/ against the kernel tree
  backup  <module|all>     catalogue the installed .ko in backups/modules/
  install <module|all>     back up the old .ko, then install the new one
  restore <module> [stamp] restore a catalogued backup (default: newest)
  list                     show modules, installed paths and backups
  dtb                      build sdm632-motorola-channel.dtb
  deps                     install build dependencies
  download                 download the kernel matching this device
  prepare                  copy this device's .config into the kernel tree

With no command, an interactive menu opens.
EOF
}

menu() {
    echo "motog7play-mainline - kernel $KERNEL_RELEASE"
    echo
    echo " 1) Build a module        5) Build DTB"
    echo " 2) Backup a module       6) Download kernel"
    echo " 3) Install a module      7) Prepare .config"
    echo " 4) Restore a module      8) List modules/backups"
    echo " 0) Exit"
    printf "Option: "
    read -r opt
    case "$opt" in
        1|2|3|4)
            echo "Modules: $KNOWN all"
            printf "Module: "
            read -r mod
            case "$opt" in
                1) run_for build "$mod" ;;
                2) run_for backup "$mod" ;;
                3) run_for install "$mod" ;;
                4) restore_module "$mod" ;;
            esac
            ;;
        5) exec "$SCRIPTS_DIR/build-dtb.sh" ;;
        6) exec "$SCRIPTS_DIR/download-kernel.sh" ;;
        7) exec "$SCRIPTS_DIR/prepare.sh" ;;
        8) list_modules ;;
        0) ;;
        *) die "invalid option: $opt" ;;
    esac
}

cmd=${1:-menu}
case "$cmd" in
    menu)    menu ;;
    build|backup|install)
        [ $# -ge 2 ] || { usage; die "missing module name (or 'all')"; }
        run_for "$cmd" "$2" ;;
    restore)
        [ $# -ge 2 ] || { usage; die "missing module name"; }
        is_known "$2" || die "unknown module: $2"
        restore_module "$2" "${3:-}" ;;
    list)    list_modules ;;
    dtb)     exec "$SCRIPTS_DIR/build-dtb.sh" ;;
    deps)    exec "$SCRIPTS_DIR/dependencies-install.sh" ;;
    download) exec "$SCRIPTS_DIR/download-kernel.sh" ;;
    prepare) exec "$SCRIPTS_DIR/prepare.sh" ;;
    -h|--help|help) usage ;;
    *) usage; die "unknown command: $cmd" ;;
esac

