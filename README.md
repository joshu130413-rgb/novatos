# NovatOS

Distribución Linux basada en **Ubuntu 24.04 LTS** con un escritorio **KDE Plasma** con aspecto de Windows 11, ligero para equipos antiguos, y **Microsoft 365** listo para usar.

## Qué incluye

| | |
|---|---|
| **Escritorio** | KDE Plasma 5.27 con aspecto de Windows 11: barra de tareas centrada con el botón Inicio, ventanas con esquinas redondeadas y botones minimizar/maximizar/cerrar a la derecha, iconos y cursores estilo Fluent y fondo propio de NovatOS |
| **Ligero** | El tema viene aplicado de fábrica desde el primer arranque (sin programas extra en segundo plano), sin indexador de archivos y con efectos que se apagan solos en tarjetas gráficas lentas |
| **Microsoft 365 (web)** | Word, Excel, PowerPoint, Outlook, OneNote, OneDrive y Teams como apps en el menú Inicio (se abren en Microsoft Edge) |
| **Office de escritorio** | El asistente *Instalar Office de escritorio* crea una máquina virtual de Windows con [WinApps](https://github.com/winapps-org/winapps), y las apps de Office aparecen integradas en el escritorio |
| **Apps** | Microsoft Edge, LibreOffice, Dolphin (explorador de archivos), VLC, Discover (tienda de apps con Flatpak) y Konsole |
| **Instalador** | Calamares en español: siguiente → siguiente → instalar |
| **Sin snaps** | Solo paquetes `.deb` y Flatpak |

## Construir la ISO

Necesitas Ubuntu o Debian, permisos de root, unos 25 GB libres y conexión a internet.

```bash
sudo ./build.sh
```

El resultado queda en `out/NovatOS-1.0-amd64.iso`. Puedes cambiar estas opciones:

```bash
sudo NOVATOS_LOCALE=es_ES.UTF-8 NOVATOS_KEYMAP=es NOVATOS_TZ=Europe/Madrid ./build.sh
```

## Probar y grabar en una USB

- **Máquina virtual:** VirtualBox, VMware o QEMU (`qemu-system-x86_64 -enable-kvm -m 4G -cdrom out/NovatOS-1.0-amd64.iso`).
- **USB:** grábala con [Ventoy](https://www.ventoy.net), Rufus (en modo DD) o balenaEtcher.
- **Secure Boot:** la ISO de prueba todavía no lleva firma, así que hay que desactivar Secure Boot en la BIOS para arrancarla. El sistema instalado usa el GRUB firmado de Ubuntu.

## Estructura

```
build.sh                    Script principal (debootstrap → chroot → squashfs → ISO)
config/packages.list        Paquetes que lleva el sistema
config/grub-live.cfg        Menú de arranque de la ISO
scripts/chroot-setup.sh     Configuración dentro del sistema
scripts/make-branding.sh    Genera logos y fondos PNG
branding/                   Logo y fondo de pantalla (SVG)
overlay/                    Archivos que se copian tal cual al sistema
  etc/xdg/                  Tema por defecto (colores, iconos, decoración de ventanas)
  etc/calamares/            Instalador
  usr/share/plasma/look-and-feel/org.novatos.desktop/   Distribución del escritorio
  usr/share/applications/   Accesos a Microsoft 365
  usr/local/bin/            Bienvenida, primer inicio y asistente de Office
```

## Aviso sobre Microsoft Office

Microsoft no publica Office 365 para Linux.

- **Office web:** funciona con cualquier cuenta de Microsoft 365 y necesita internet.
- **Office de escritorio:** se ejecuta dentro de una máquina virtual de Windows. Necesitas una licencia de Windows y una suscripción de Microsoft 365, 8 GB de RAM o más, unos 70 GB de disco y la virtualización activada en la BIOS.

NovatOS es un proyecto independiente y no está afiliado a Microsoft ni a Canonical. Windows, Microsoft 365, Word, Excel y PowerPoint son marcas de Microsoft.
