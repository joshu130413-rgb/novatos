## NovatOS 1.0

Ubuntu 24.04 LTS + KDE Plasma con aspecto de **Windows 11** (barra de tareas centrada, menu Inicio,
ventanas redondeadas con botones a la derecha) + Microsoft 365. Ligero: el tema viene de fabrica,
sin programas extra en segundo plano.

**Incluye:** drivers de video (nuevos y antiguos: ATI/Radeon, Nvidia, Intel, VESA), Wi-Fi, Bluetooth,
sonido, impresoras, escaneres, microcodigo Intel/AMD y drivers para maquinas virtuales
(VirtualBox, VMware, QEMU). Microsoft Edge, LibreOffice (Writer, Calc, Impress), VLC y Discover.

### Descarga
Descarga **`NovatOS-1.0-amd64.iso`** (1,9 GB). Es una ISO unica, lista para usar.

### Grabarla en una USB con Rufus
- Elige la ISO, pulsa **Empezar** y, si pregunta, usa **modo Imagen DD**.
- Desactiva **Secure Boot** en la BIOS antes de arrancar desde la USB.

### Sesion de prueba
La sesion de prueba ya no se bloquea sola. Si alguna vez pide contraseña, dejala vacia y pulsa Enter.

### VirtualBox
Tipo **Linux / Ubuntu (64-bit)**, 4 GB de RAM, 2 CPUs, disco de 25 GB, grafico **VMSVGA**.
Requiere la virtualizacion (Intel VT-x / AMD-V "SVM") activada en la BIOS.
