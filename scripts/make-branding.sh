#!/usr/bin/env bash
# Genera las imagenes PNG de NovatOS a partir de los SVG de branding/
set -euo pipefail
SRC="$1"; DST="$2"
mkdir -p "$DST"
r() { rsvg-convert -w "$2" -h "$3" "$SRC/$1" -o "$DST/$4"; }
r logo.svg 256 256 logo-256.png
r logo.svg 128 128 logo-128.png
r logo.svg 64 64   logo-64.png
r logo.svg 48 48   logo-48.png
r wallpaper.svg 1920 1080 wallpaper-1920x1080.png
r wallpaper.svg 3840 2160 wallpaper-3840x2160.png
r wallpaper.svg 1920 1080 grub-background.png
cp "$SRC"/*.svg "$DST/"
