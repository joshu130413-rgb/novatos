#!/usr/bin/env bash
# Se ejecuta DENTRO del chroot. Instala y configura NovatOS.
set -euo pipefail
S=/tmp/novatos
log() { printf '\n\033[1;32m--> %s\033[0m\n' "$*"; }
export DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8
APT="apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"

echo novatos > /etc/hostname
cat > /etc/hosts <<EOF
127.0.0.1 localhost
127.0.1.1 novatos
::1 localhost ip6-localhost ip6-loopback
EOF

# ------------------------------------------------------------ repositorios ---
log "Configurando repositorios"
cat > /etc/apt/sources.list <<EOF
deb $UBUNTU_MIRROR $UBUNTU_SUITE main restricted universe multiverse
deb $UBUNTU_MIRROR $UBUNTU_SUITE-updates main restricted universe multiverse
deb $UBUNTU_MIRROR $UBUNTU_SUITE-backports main restricted universe multiverse
deb http://security.ubuntu.com/ubuntu $UBUNTU_SUITE-security main restricted universe multiverse
EOF

# Sin snaps: NovatOS usa paquetes .deb y Flatpak
cat > /etc/apt/preferences.d/novatos-no-snap <<EOF
Package: snapd firefox thunderbird chromium-browser lubuntu-installer-prompt
Pin: release *
Pin-Priority: -10
EOF

$APT update
$APT install --no-install-recommends ca-certificates gnupg curl apt-utils \
    debconf-utils systemd-sysv dbus

# Microsoft Edge (para las apps web de Microsoft 365)
log "Agregando repositorio de Microsoft Edge"
install -d -m755 /etc/apt/keyrings
curl -fsSL https://packages.microsoft.com/keys/microsoft.asc \
    | gpg --batch --yes --dearmor -o /etc/apt/keyrings/microsoft.gpg
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/edge stable main" \
    > /etc/apt/sources.list.d/microsoft-edge.list
$APT update

# ----------------------------------------------------- idioma y teclado ---
log "Idioma: $NOVATOS_LOCALE / teclado: $NOVATOS_KEYMAP"
$APT install --no-install-recommends locales tzdata keyboard-configuration
sed -i "s/^# *\(${NOVATOS_LOCALE//./\\.} \)/\1/" /etc/locale.gen
grep -q "^${NOVATOS_LOCALE} " /etc/locale.gen || echo "${NOVATOS_LOCALE} UTF-8" >> /etc/locale.gen
sed -i 's/^# *\(en_US.UTF-8 \)/\1/' /etc/locale.gen
locale-gen
update-locale LANG="$NOVATOS_LOCALE" LANGUAGE="${NOVATOS_LOCALE%%.*}:es"
ln -sf "/usr/share/zoneinfo/$NOVATOS_TZ" /etc/localtime
echo "$NOVATOS_TZ" > /etc/timezone
cat > /etc/default/keyboard <<EOF
XKBMODEL="pc105"
XKBLAYOUT="$NOVATOS_KEYMAP"
XKBVARIANT=""
XKBOPTIONS=""
BACKSPACE="guess"
EOF

# ---------------------------------------------------------------- paquetes ---
log "Instalando paquetes de NovatOS (esto tarda)"
mapfile -t PKGS < <(grep -vE '^\s*(#|$)' "$S/config/packages.list")
$APT install "${PKGS[@]}" microsoft-edge-stable

# ------------------------------------------------- temas tipo Windows 10 ---
log "Instalando tema WhiteSur (estilo macOS): ventanas, iconos y cursores"
( cd "$S/src/WhiteSur-kde" && bash ./install.sh >/dev/null )
# -p: usa el logo de KDE en lugar del logo de Apple
( cd "$S/src/WhiteSur-icon-theme" && bash ./install.sh -d /usr/share/icons -p >/dev/null )
( cd "$S/src/WhiteSur-cursors" && cp -r dist /usr/share/icons/WhiteSur-cursors )
rm -rf /usr/share/sddm/themes/WhiteSur
cp -r "$S/src/WhiteSur-kde/sddm/WhiteSur-5.0" /usr/share/sddm/themes/WhiteSur
cp "$S/branding/wallpaper-1920x1080.png" /usr/share/sddm/themes/WhiteSur/background.png
sed -i 's/^background=.*/background=background.png/' /usr/share/sddm/themes/WhiteSur/theme.conf
rm -f /usr/share/sddm/themes/WhiteSur/theme.conf.user

# ------------------------------------------------------------- branding ---
log "Aplicando la marca NovatOS"
B="$S/branding"
install -d /usr/share/novatos /usr/share/wallpapers/NovatOS/contents/images
install -m644 "$B"/*.png "$B"/*.svg /usr/share/novatos/
install -m644 "$B/wallpaper-1920x1080.png" /usr/share/wallpapers/NovatOS/contents/images/1920x1080.png
install -m644 "$B/wallpaper-3840x2160.png" /usr/share/wallpapers/NovatOS/contents/images/3840x2160.png
cat > /usr/share/wallpapers/NovatOS/metadata.json <<EOF
{ "KPlugin": { "Id": "NovatOS", "Name": "NovatOS", "License": "CC-BY-SA-4.0",
  "Authors": [ { "Name": "NovatOS" } ] } }
EOF
for s in 48 64 128 256; do
    install -D -m644 "$B/logo-$s.png" "/usr/share/icons/hicolor/${s}x${s}/apps/novatos.png"
done
install -D -m644 "$B/logo.svg" /usr/share/icons/hicolor/scalable/apps/novatos.svg
install -D -m644 "$B/start-symbolic.svg" /usr/share/icons/hicolor/scalable/apps/novatos-start.svg
gtk-update-icon-cache -q /usr/share/icons/hicolor || true

# Logo en la pantalla de arranque (Plymouth)
for f in /usr/share/plymouth/ubuntu-logo.png /usr/share/plymouth/themes/spinner/watermark.png; do
    if [[ -e "$f" ]]; then cp "$B/logo-128.png" "$f"; fi
done

# Nombre del sistema (se conserva ID=ubuntu para compatibilidad con apt/PPAs)
sed -i -e 's/^NAME=.*/NAME="NovatOS"/' \
       -e "s/^PRETTY_NAME=.*/PRETTY_NAME=\"NovatOS $NOVATOS_VERSION (basado en Ubuntu 24.04 LTS)\"/" \
       -e 's|^HOME_URL=.*|HOME_URL="https://github.com/"|' \
       /usr/lib/os-release
grep -q '^LOGO=' /usr/lib/os-release || echo 'LOGO=novatos' >> /usr/lib/os-release
sed -i "s/^DISTRIB_DESCRIPTION=.*/DISTRIB_DESCRIPTION=\"NovatOS $NOVATOS_VERSION\"/" /etc/lsb-release
echo "NovatOS $NOVATOS_VERSION \\n \\l" > /etc/issue

# ------------------------------------------------ archivos de NovatOS ---
log "Copiando configuracion del escritorio"
cp -a "$S/overlay/." /
chmod 755 /usr/local/bin/novatos-* 2>/dev/null || true
sed -i "s/@VERSION@/$NOVATOS_VERSION/g" /etc/calamares/branding/novatos/branding.desc
install -m644 "$B/logo-128.png"            /etc/calamares/branding/novatos/logo.png
install -m644 "$B/logo-256.png"            /etc/calamares/branding/novatos/welcome.png
install -m644 "$B/wallpaper-1920x1080.png" /etc/calamares/branding/novatos/wallpaper.png
install -d /etc/sudoers.d
echo 'Defaults env_keep += "DISPLAY XAUTHORITY WAYLAND_DISPLAY XDG_RUNTIME_DIR"' \
    > /etc/sudoers.d/novatos-instalador && chmod 440 /etc/sudoers.d/novatos-instalador

# WinApps listo para usar sin internet
rm -rf /opt/winapps
cp -a "$S/src/winapps" /opt/winapps

# Instalador: quitar el lanzador de Lubuntu y dejar el de NovatOS
rm -f /usr/share/applications/lubuntu-calamares.desktop \
      /usr/share/applications/calamares-launch-oem.desktop
rm -rf /etc/calamares/branding/lubuntu

# SDDM: tema y sesion Plasma por defecto
install -d /etc/sddm.conf.d
cat > /etc/sddm.conf.d/10-novatos.conf <<EOF
[Theme]
Current=WhiteSur
CursorTheme=WhiteSur-cursors

[General]
Numlock=on
EOF
[[ -d /usr/share/sddm/themes/WhiteSur ]] || sed -i 's/^Current=.*/Current=breeze/' /etc/sddm.conf.d/10-novatos.conf

# GRUB del sistema instalado
install -d /etc/default/grub.d
cat > /etc/default/grub.d/90-novatos.cfg <<'EOF'
GRUB_DISTRIBUTOR="NovatOS"
GRUB_TIMEOUT_STYLE=hidden
GRUB_TIMEOUT=3
GRUB_BACKGROUND="/usr/share/novatos/grub-background.png"
EOF

# Usuario live
cat > /etc/casper.conf <<EOF
export USERNAME="novatos"
export USERFULLNAME="Sesion de prueba NovatOS"
export HOST="novatos"
export BUILD_SYSTEM="Ubuntu"
export FLAVOUR="NovatOS"
EOF

# Dock estilo macOS (Latte) al iniciar sesion
install -m644 /usr/share/applications/org.kde.latte-dock.desktop /etc/xdg/autostart/org.kde.latte-dock.desktop
sed -i "s|launchers59=.*|launchers59=applications:org.kde.dolphin.desktop,applications:microsoft-edge.desktop,applications:novatos-office-word.desktop,applications:novatos-office-excel.desktop,applications:novatos-office-powerpoint.desktop,applications:novatos-office-outlook.desktop,applications:org.kde.discover.desktop,applications:systemsettings.desktop,applications:org.kde.konsole.desktop|" /etc/skel/.config/latte/NovatOS.layout.latte

# ------------------------------------------- sistema limpio y ligero ---
log "Quitando software que no se usa"
QUITAR=( 'openjdk-*' default-jre default-jre-headless
    fonts-noto fonts-noto-extra fonts-noto-ui-extra fonts-noto-cjk-extra
    plasma-vault cryfs pocketsphinx-en-us
    bpftrace bpfcc-tools 'libbpfcc*' python3-bpfcc libclang-cpp18 libclang1-18 libllvm18
    docker.io docker-compose-v2 containerd runc freerdp3-x11
    ibus ibus-data ibus-gtk3 ibus-gtk4 ibus-gtk
    libreoffice-base libreoffice-base-drivers 'libreoffice-report-builder*'
    'libreoffice-sdbc-*' libreoffice-draw libreoffice-math
    libreoffice-wiki-publisher libreoffice-nlpsolver
    libreoffice-script-provider-js libreoffice-script-provider-bsh
    snapd thunderbird )
INSTALADOS=$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' "${QUITAR[@]}" 2>/dev/null | awk '/^ii/ {print $2}' || true)
[[ -n "$INSTALADOS" ]] && $APT purge $INSTALADOS
$APT autoremove --purge
$APT install libreoffice-writer libreoffice-calc libreoffice-impress libreoffice-kf5 \
    libreoffice-l10n-es libreoffice-help-es

# Restos de los temas estilo Windows que ya no se usan
rm -rf /usr/share/icons/We10X* /usr/share/plasma/look-and-feel/com.github.yeyushengfan258.* \
       /usr/share/plasma/desktoptheme/Win10OS* /usr/share/aurorae/themes/Win10OS* \
       /usr/share/color-schemes/Win10OS* /usr/share/Kvantum/Win10OS* \
       /usr/share/wallpapers/Win10OS* /usr/share/sddm/themes/Win10OS

# Solo español e ingles; sin documentacion ni manuales (tambien en futuras instalaciones)
cat > /etc/dpkg/dpkg.cfg.d/90-novatos-ligero <<'DPKG'
path-exclude=/usr/share/doc/*
path-include=/usr/share/doc/*/copyright
path-exclude=/usr/share/man/*
path-exclude=/usr/share/info/*
path-exclude=/usr/share/help/*
path-include=/usr/share/help/es/*
path-include=/usr/share/help/C/*
path-exclude=/usr/share/locale/*
path-include=/usr/share/locale/es*
path-include=/usr/share/locale/en*
path-include=/usr/share/locale/locale.alias
# Firmware que nunca se usa en un PC: switches/servidores de centro de datos,
# chips ARM de moviles (Qualcomm SoC, Nvidia Tegra) y GPUs de servidor
path-exclude=/usr/lib/firmware/mellanox/*
path-exclude=/usr/lib/firmware/mrvl/prestera/*
path-exclude=/usr/lib/firmware/netronome/*
path-exclude=/usr/lib/firmware/qed/*
path-exclude=/usr/lib/firmware/qcom/*
path-exclude=/usr/lib/firmware/nvidia/gk20a/*
path-exclude=/usr/lib/firmware/nvidia/gm20b/*
path-exclude=/usr/lib/firmware/nvidia/gp10b/*
path-exclude=/usr/lib/firmware/nvidia/ga100/*
path-exclude=/usr/lib/firmware/nvidia/gh100/*
path-exclude=/usr/lib/firmware/nvidia/gb100/*
path-exclude=/usr/lib/firmware/nvidia/gv100/*
path-exclude=/usr/lib/firmware/nvidia/gp100/*
path-exclude=/usr/share/qt5/translations/*
path-include=/usr/share/qt5/translations/*_es.qm
path-include=/usr/share/qt5/translations/*_en.qm
DPKG
find /usr/share/doc -mindepth 1 ! -name copyright ! -type d -delete 2>/dev/null || true
find /usr/share/doc -mindepth 1 -type d -empty -delete 2>/dev/null || true
rm -rf /usr/share/man/* /usr/share/info/*
find /usr/share/help -mindepth 1 -maxdepth 1 ! -name es ! -name C -exec rm -rf {} + 2>/dev/null || true
find /usr/share/locale -mindepth 1 -maxdepth 1 -type d ! -name 'es*' ! -name 'en*' -exec rm -rf {} + 2>/dev/null || true
for d in mellanox mrvl/prestera netronome qed qcom nvidia/gk20a nvidia/gm20b nvidia/gp10b \
         nvidia/ga100 nvidia/gh100 nvidia/gb100 nvidia/gv100 nvidia/gp100; do
    rm -rf "/usr/lib/firmware/$d"
done

# Un solo kernel (el mas nuevo) y sin cabeceras: los drivers que las
# necesiten (p. ej. Nvidia propietario) las instalan solos
KACTUAL=$(ls -1 /boot/vmlinuz-* | sort -V | tail -1 | sed 's|/boot/vmlinuz-||')
apt-mark manual linux-image-generic linux-firmware >/dev/null
VIEJOS=$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'linux-image-[0-9]*' 'linux-modules-*' \
         'linux-headers-*' 'linux-hwe-*' 2>/dev/null | awk '/^ii/ {print $2}' \
         | grep -v -- "$KACTUAL" || true)
$APT purge linux-generic linux-headers-generic $VIEJOS || true
$APT autoremove --purge
dpkg -l "linux-image-$KACTUAL" "linux-modules-extra-$KACTUAL" | grep -q ^ii

find /usr/share/qt5/translations -type f ! -name '*_es.qm' ! -name '*_en.qm' -delete 2>/dev/null || true

# ------------------------------------------------------------- limpieza ---
log "Limpiando"
$APT autoremove --purge
apt-get clean
rm -rf /var/lib/apt/lists/* /var/cache/apt/*.bin /tmp/* /var/tmp/* \
       /root/.bash_history /var/log/*.log
truncate -s0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
update-initramfs -u -k all
