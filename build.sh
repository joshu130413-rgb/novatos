#!/usr/bin/env bash
# ============================================================================
#  NovatOS - script de construccion de la ISO
#  Base: Ubuntu 24.04 LTS (noble) + KDE Plasma con aspecto tipo Windows 11
#
#  Uso (en Ubuntu/Debian, como root):
#      sudo ./build.sh
#  Resultado:
#      out/NovatOS-<version>-amd64.iso
# ============================================================================
set -euo pipefail

# ---------------------------------------------------------------- ajustes ---
NOVATOS_VERSION="${NOVATOS_VERSION:-1.0}"
UBUNTU_SUITE="${UBUNTU_SUITE:-noble}"
UBUNTU_MIRROR="${UBUNTU_MIRROR:-http://archive.ubuntu.com/ubuntu}"
NOVATOS_LOCALE="${NOVATOS_LOCALE:-es_MX.UTF-8}"   # idioma de la sesion live
NOVATOS_KEYMAP="${NOVATOS_KEYMAP:-latam}"         # teclado (latam, es, us...)
NOVATOS_TZ="${NOVATOS_TZ:-America/Mexico_City}"

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
WORK="${WORK:-$ROOT_DIR/work}"
OUT="${OUT:-$ROOT_DIR/out}"
CHROOT="$WORK/chroot"
IMAGE="$WORK/image"
ISO_NAME="NovatOS-${NOVATOS_VERSION}-amd64.iso"

log() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
die() { printf '\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Ejecuta este script como root:  sudo ./build.sh"

# ------------------------------------------------------- dependencias host ---
log "Instalando herramientas de construccion en el equipo"
apt-get update -qq
apt-get install -y -qq debootstrap squashfs-tools xorriso grub-pc-bin \
    grub-efi-amd64-bin mtools dosfstools git librsvg2-bin >/dev/null

# --------------------------------------------------------------- limpieza ---
umount_chroot() {
    for m in run sys/firmware/efi/efivars sys proc dev/pts dev; do
        mountpoint -q "$CHROOT/$m" 2>/dev/null && umount -lf "$CHROOT/$m" || true
    done
}
trap umount_chroot EXIT

if [[ "${CLEAN:-1}" == "1" ]]; then
    umount_chroot
    rm -rf "$WORK"
fi
mkdir -p "$WORK" "$OUT"

# ---------------------------------------------------------- sistema base ---
if [[ ! -x "$CHROOT/bin/bash" ]]; then
    log "Descargando sistema base Ubuntu $UBUNTU_SUITE (debootstrap)"
    debootstrap --arch=amd64 --variant=minbase "$UBUNTU_SUITE" "$CHROOT" "$UBUNTU_MIRROR"
fi

# --------------------------------------------------- recursos (temas, etc) ---
log "Descargando temas y WinApps"
SRC="$WORK/src"
mkdir -p "$SRC"
clone() { # repo destino
    [[ -d "$SRC/$2" ]] || git clone -q --depth 1 "https://github.com/$1" "$SRC/$2"
}
clone yeyushengfan258/Win11OS-kde       Win11OS-kde
clone yeyushengfan258/Win11-icon-theme  Win11-icon-theme
clone vinceliuice/Fluent-icon-theme     Fluent-icon-theme
clone winapps-org/winapps               winapps

log "Generando logotipos de NovatOS"
"$ROOT_DIR/scripts/make-branding.sh" "$ROOT_DIR/branding" "$WORK/branding"

# ----------------------------------------------- copiar archivos al chroot ---
log "Copiando configuracion de NovatOS al sistema"
STAGE="$CHROOT/tmp/novatos"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -a "$ROOT_DIR/config" "$ROOT_DIR/scripts" "$SRC" "$WORK/branding" "$STAGE/"
cp -a "$ROOT_DIR/overlay" "$STAGE/overlay"
# Certificados del equipo (por si hay un proxy HTTPS); solo durante la construccion
cp -L "${SSL_CERT_FILE:-/etc/ssl/certs/ca-certificates.crt}" "$STAGE/host-ca.crt" 2>/dev/null || true

# ------------------------------------------------------- montar y configurar
mount --bind /dev     "$CHROOT/dev"
mount --bind /dev/pts "$CHROOT/dev/pts"
mount -t proc  proc   "$CHROOT/proc"
mount -t sysfs sysfs  "$CHROOT/sys"
mount -t tmpfs tmpfs  "$CHROOT/run"
cp -L /etc/resolv.conf "$CHROOT/etc/resolv.conf" 2>/dev/null || true

log "Configurando el sistema dentro del chroot (tarda bastante)"
chroot "$CHROOT" /usr/bin/env -i \
    HOME=/root PATH=/usr/sbin:/usr/bin:/sbin:/bin TERM="${TERM:-xterm}" \
    DEBIAN_FRONTEND=noninteractive \
    NOVATOS_VERSION="$NOVATOS_VERSION" UBUNTU_SUITE="$UBUNTU_SUITE" \
    UBUNTU_MIRROR="$UBUNTU_MIRROR" NOVATOS_LOCALE="$NOVATOS_LOCALE" \
    NOVATOS_KEYMAP="$NOVATOS_KEYMAP" NOVATOS_TZ="$NOVATOS_TZ" \
    http_proxy="${http_proxy:-}" https_proxy="${https_proxy:-}" \
    HTTP_PROXY="${HTTP_PROXY:-}" HTTPS_PROXY="${HTTPS_PROXY:-}" \
    /bin/bash /tmp/novatos/scripts/chroot-setup.sh

umount_chroot
rm -rf "$STAGE"
: > "$CHROOT/etc/resolv.conf"

# ------------------------------------------------------------ imagen ISO ---
log "Preparando estructura de la ISO"
rm -rf "$IMAGE"
mkdir -p "$IMAGE"/{casper,boot/grub,.disk}

KERNEL=$(ls -1 "$CHROOT"/boot/vmlinuz-* | sort -V | tail -1)
INITRD=$(ls -1 "$CHROOT"/boot/initrd.img-* | sort -V | tail -1)
cp "$KERNEL" "$IMAGE/casper/vmlinuz"
cp "$INITRD" "$IMAGE/casper/initrd"

chroot "$CHROOT" dpkg-query -W --showformat='${Package} ${Version}\n' \
    > "$IMAGE/casper/filesystem.manifest"
cp "$IMAGE/casper/filesystem.manifest" "$IMAGE/casper/filesystem.manifest-desktop"
for p in calamares calamares-settings-ubuntu-common calamares-settings-lubuntu \
         casper novatos-live; do
    sed -i "/^$p /d" "$IMAGE/casper/filesystem.manifest-desktop"
done

log "Comprimiendo el sistema (squashfs)"
mksquashfs "$CHROOT" "$IMAGE/casper/filesystem.squashfs" \
    -noappend -comp xz -Xbcj x86 -Xdict-size 100% -b 1M -e boot/efi -wildcards -e 'tmp/*' -e 'boot/initrd.img*' -quiet
du -sx --block-size=1 "$CHROOT" | cut -f1 > "$IMAGE/casper/filesystem.size"

echo "NovatOS ${NOVATOS_VERSION} \"basado en Ubuntu ${UBUNTU_SUITE}\" - amd64 ($(date +%Y%m%d))" \
    > "$IMAGE/.disk/info"
touch "$IMAGE/.disk/novatos"

install -m644 "$WORK/branding/grub-background.png" "$IMAGE/boot/grub/background.png"
sed -e "s/@VERSION@/$NOVATOS_VERSION/g" \
    -e "s/@LOCALE@/$NOVATOS_LOCALE/g" \
    -e "s/@KEYMAP@/$NOVATOS_KEYMAP/g" \
    "$ROOT_DIR/config/grub-live.cfg" > "$IMAGE/boot/grub/grub.cfg"

log "Creando la ISO arrancable (BIOS + UEFI)"
grub-mkrescue -o "$OUT/$ISO_NAME" "$IMAGE" -- -volid "NOVATOS" >/dev/null 2>&1 \
    || grub-mkrescue -o "$OUT/$ISO_NAME" "$IMAGE" -- -volid "NOVATOS"
(cd "$OUT" && sha256sum "$ISO_NAME" > "$ISO_NAME.sha256")

log "Listo: $OUT/$ISO_NAME ($(du -h "$OUT/$ISO_NAME" | cut -f1))"
