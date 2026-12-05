// Distribucion inicial del escritorio NovatOS (estilo Windows 11):
// una sola barra de tareas abajo, con Inicio y las apps centradas,
// y la bandeja, el reloj y "mostrar escritorio" a la derecha.
var barra = new Panel;
barra.location = "bottom";
barra.height = 2 * Math.floor(gridUnit * 2.4 / 2);
barra.hiding = "none";

barra.addWidget("org.kde.plasma.panelspacer");

var inicio = barra.addWidget("org.kde.plasma.kickoff");
inicio.currentConfigGroup = ["General"];
inicio.writeConfig("icon", "novatos");
inicio.writeConfig("favoritesDisplay", "0");
inicio.writeConfig("applicationsDisplay", "0");
inicio.currentConfigGroup = ["Shortcuts"];
inicio.writeConfig("global", "Alt+F1");

var tareas = barra.addWidget("org.kde.plasma.icontasks");
tareas.currentConfigGroup = ["General"];
tareas.writeConfig("launchers", [
    "applications:org.kde.dolphin.desktop",
    "applications:microsoft-edge.desktop",
    "applications:novatos-office-word.desktop",
    "applications:novatos-office-excel.desktop",
    "applications:novatos-office-powerpoint.desktop",
    "applications:novatos-office-outlook.desktop",
    "applications:org.kde.discover.desktop"
].join(","));
tareas.writeConfig("indicateAudioStreams", "true");
tareas.writeConfig("iconSpacing", "2");
tareas.writeConfig("maxStripes", "1");

barra.addWidget("org.kde.plasma.panelspacer");
barra.addWidget("org.kde.plasma.systemtray");

var reloj = barra.addWidget("org.kde.plasma.digitalclock");
reloj.currentConfigGroup = ["Appearance"];
reloj.writeConfig("showDate", "true");
reloj.writeConfig("dateFormat", "shortDate");
reloj.writeConfig("dateDisplayFormat", "BelowTime");

barra.addWidget("org.kde.plasma.showdesktop");

var escritorios = desktopsForActivity(currentActivity());
for (var i = 0; i < escritorios.length; i++) {
    var d = escritorios[i];
    d.wallpaperPlugin = "org.kde.image";
    d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    d.writeConfig("Image", "file:///usr/share/wallpapers/NovatOS/");
    d.currentConfigGroup = ["General"];
    d.writeConfig("iconSize", "1");
}
