#!/bin/sh
# Compila e/ou instala o wcn36xx.ko para o kernel em execução.
# Uso: ./wifi-wcn36xx.sh [auto|build|install]
# Variável opcional: KSRC=/caminho/do/kernel
set -eu

KVER=$(uname -r)
KSRC=${KSRC:-/media/sd_card/qcom-msm8953/linux}
DIR=$(cd "$(dirname "$0")" && pwd)
KO="$DIR/prebuilt/$KVER/wcn36xx.ko"

die() { echo "ERRO: $*" >&2; exit 1; }

compativel() {
    [ -f "$1" ] && [ "$(modinfo -F vermagic "$1" | cut -d' ' -f1)" = "$KVER" ]
}

build() {
    src="$DIR/drivers/wcn36xx"
    [ -f "$src/Makefile" ] || die "código do driver não encontrado em $src"
    [ -r /proc/config.gz ] || die "/proc/config.gz não existe"

    base=$(make -s -C "$KSRC" kernelversion)
    case "$KVER" in
        "$base"|"$base"-*) ;;
        *) die "árvore é $base, kernel em execução é $KVER" ;;
    esac

    # usa a config do kernel em execução (guarda a antiga)
    [ -f "$KSRC/.config" ] && cp "$KSRC/.config" "$KSRC/.config.bak-wifi"
    zcat /proc/config.gz > "$KSRC/.config"
    make -C "$KSRC" LLVM=1 LOCALVERSION= olddefconfig modules_prepare

    tmp=$(mktemp -d "$HOME/wcn36xx.XXXXXX")
    cp "$src"/*.[ch] "$src"/Makefile "$tmp"/
    # KBUILD_MODPOST_WARN: permite compilar sem Module.symvers
    make -C "$KSRC" M="$tmp" LLVM=1 LOCALVERSION= \
        CONFIG_WCN36XX=m KBUILD_MODPOST_WARN=1 modules

    compativel "$tmp/wcn36xx.ko" ||
        die "vermagic diferente de $KVER (arquivo em $tmp)"
    mkdir -p "$(dirname "$KO")"
    cp "$tmp/wcn36xx.ko" "$KO"
    rm -rf "$tmp"
    echo "Módulo salvo em $KO"
}

instalar() {
    compativel "$KO" || die "não há módulo compatível com $KVER"
    sudo install -Dm644 "$KO" "/lib/modules/$KVER/updates/wcn36xx.ko"
    sudo depmod "$KVER"
    echo "Instalado. Reinicie para carregar o módulo novo."
}

case "${1:-auto}" in
    build)   build ;;
    install) instalar ;;
    auto)    compativel "$KO" || build; instalar ;;
    *)       die "uso: $0 [auto|build|install]" ;;
esac

