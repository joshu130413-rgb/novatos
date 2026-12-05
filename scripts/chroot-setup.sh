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

# Certificados del equipo de construccion (proxy HTTPS); se quitan al final
if [[ -s "$S/host-ca.crt" ]]; then
    export CURL_CA_BUNDLE="$S/host-ca.crt"
    echo "Acquire::https::CAInfo \"$S/host-ca.crt\";" > /etc/apt/apt.conf.d/99novatos-build-ca
fi

# El repositorio de Edge se agrega mas abajo, cuando ya hay curl y gnupg
rm -f /etc/apt/sources.list.d/microsoft-edge*.list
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

# ------------------------------------------------ tema estilo Windows 11 ---
# Todo queda instalado como tema del sistema (no se aplica con scripts al
# iniciar sesion): el aspecto esta activo desde el primer arranque.
log "Instalando tema estilo Windows 11: ventanas, iconos y cursores"
T11="$S/src/Win11OS-kde"
install -d /usr/share/aurorae/themes /usr/share/color-schemes /usr/share/Kvantum \
           /usr/share/plasma/desktoptheme
cp -r "$T11/aurorae/Win11OS-light"            /usr/share/aurorae/themes/
cp    "$T11/color-schemes/Win11OSLight.colors" /usr/share/color-schemes/
cp -r "$T11/Kvantum/Win11OS-light"            /usr/share/Kvantum/
cp -r "$T11/plasma/desktoptheme/Win11OS-light" /usr/share/plasma/desktoptheme/
rm -f /usr/share/plasma/desktoptheme/Win11OS-light/icons/start.svg

# Iconos: solo la variante clara; iconos de la barra en gris oscuro
( cd "$S/src/Win11-icon-theme" && bash ./install.sh -d /usr/share/icons >/dev/null )
rm -rf /usr/share/icons/Win11-dark
sed -i "s/#f2f2f2/#363636/g" /usr/share/icons/Win11/status/{16,22,24,32}/*.svg 2>/dev/null || true
sed -i 's/^Comment=.*/Comment=Iconos de NovatOS/' /usr/share/icons/Win11/index.theme
# Sin logotipos de otras marcas: el boton Inicio usa el logo de NovatOS
find /usr/share/icons/Win11 \( -name 'start-here*' -o -name 'distributor-logo-window*' \
     -o -name '*apple*' \) -exec rm -f {} +
for d in 16 22 24 32; do
    install -D -m644 "$S/branding/logo.svg" "/usr/share/icons/Win11/places/$d/start-here.svg"
    ln -sf start-here.svg "/usr/share/icons/Win11/places/$d/start-here-kde.svg"
done
gtk-update-icon-cache -q /usr/share/icons/Win11 || true

# Cursores estilo Windows 11
rm -rf /usr/share/icons/Fluent-cursors
cp -r "$S/src/Fluent-icon-theme/cursors/dist" /usr/share/icons/Fluent-cursors
sed -i 's/^Name=.*/Name=Fluent-cursors/' /usr/share/icons/Fluent-cursors/index.theme 2>/dev/null || true
mkdir -p /usr/share/icons/default
printf '[Icon Theme]\nInherits=Fluent-cursors\n' > /usr/share/icons/default/index.theme

# Pantalla de inicio de sesion estilo Windows 11 con el fondo de NovatOS
rm -rf /usr/share/sddm/themes/NovatOS
cp -r "$T11/sddm-light/5.0/Win11OS-light" /usr/share/sddm/themes/NovatOS
cp "$S/branding/wallpaper-1920x1080.png" /usr/share/sddm/themes/NovatOS/background.jpg
rm -f /usr/share/sddm/themes/NovatOS/theme.conf.user /usr/share/sddm/themes/NovatOS/Preview.png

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
Current=NovatOS
CursorTheme=Fluent-cursors

[General]
Numlock=on
EOF
[[ -d /usr/share/sddm/themes/NovatOS ]] || sed -i 's/^Current=.*/Current=breeze/' /etc/sddm.conf.d/10-novatos.conf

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
    snapd thunderbird latte-dock appmenu-gtk3-module appmenu-gtk2-module )
INSTALADOS=$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' "${QUITAR[@]}" 2>/dev/null | awk '/^ii/ {print $2}' || true)
[[ -n "$INSTALADOS" ]] && $APT purge $INSTALADOS
$APT autoremove --purge
$APT install libreoffice-writer libreoffice-calc libreoffice-impress libreoffice-kf5 \
    libreoffice-l10n-es libreoffice-help-es

# Restos de temas anteriores que ya no se usan
rm -rf /usr/share/icons/WhiteSur* /usr/share/aurorae/themes/WhiteSur* \
       /usr/share/plasma/desktoptheme/WhiteSur* /usr/share/plasma/look-and-feel/com.github.vinceliuice.WhiteSur* \
       /usr/share/color-schemes/WhiteSur* /usr/share/Kvantum/WhiteSur* /usr/share/wallpapers/WhiteSur* \
       /usr/share/sddm/themes/WhiteSur /usr/share/plasma/layout-templates/*WhiteSur* \
       /etc/xdg/autostart/org.kde.latte-dock.desktop /etc/skel/.config/latte /etc/skel/.config/lattedockrc \
       /usr/share/icons/We10X* /usr/share/plasma/look-and-feel/com.github.yeyushengfan258.* \
       /usr/share/plasma/desktoptheme/Win10OS* /usr/share/aurorae/themes/Win10OS* \
       /usr/share/color-schemes/Win10OS* /usr/share/Kvantum/Win10OS* \
       /usr/share/wallpapers/Win10OS* /usr/share/sddm/themes/Win10OS

# Menos procesos al iniciar sesion (equipos antiguos): sin el aviso de
# actualizaciones de Discover (las de seguridad se instalan solas) ni el
# indexador de archivos
rm -f /etc/xdg/autostart/org.kde.discover.notifier.desktop \
      /etc/xdg/autostart/baloo_file.desktop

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
rm -f /etc/apt/apt.conf.d/99novatos-build-ca
$APT autoremove --purge
apt-get clean
rm -rf /var/lib/apt/lists/* /var/cache/apt/*.bin /tmp/* /var/tmp/* \
       /root/.bash_history /var/log/*.log
truncate -s0 /etc/machine-id
rm -f /var/lib/dbus/machine-id
update-initramfs -u -k all
