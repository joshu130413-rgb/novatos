// Distribucion inicial del escritorio NovatOS (estilo macOS):
// barra superior con menu de apps, menu global, bandeja y reloj.
// El dock inferior lo pone Latte Dock (~/.config/latte/NovatOS.layout.latte).
var barra = new Panel;
barra.location = "top";
barra.height = 2 * Math.floor(gridUnit * 1.4 / 2) + 2;
barra.hiding = "none";

var menu = barra.addWidget("org.kde.plasma.kickoff");
menu.currentConfigGroup = ["General"];
menu.writeConfig("icon", "novatos");
menu.currentConfigGroup = ["Shortcuts"];
menu.writeConfig("global", "Alt+F1");

barra.addWidget("org.kde.plasma.appmenu");
barra.addWidget("org.kde.plasma.panelspacer");
barra.addWidget("org.kde.plasma.systemtray");

var reloj = barra.addWidget("org.kde.plasma.digitalclock");
reloj.currentConfigGroup = ["Appearance"];
reloj.writeConfig("showDate", "true");
reloj.writeConfig("dateFormat", "custom");
reloj.writeConfig("customDateFormat", "ddd d MMM");
reloj.writeConfig("dateDisplayFormat", "BesideTime");

var escritorios = desktopsForActivity(currentActivity());
for (var i = 0; i < escritorios.length; i++) {
    var d = escritorios[i];
    d.wallpaperPlugin = "org.kde.image";
    d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    d.writeConfig("Image", "file:///usr/share/wallpapers/NovatOS/");
}
