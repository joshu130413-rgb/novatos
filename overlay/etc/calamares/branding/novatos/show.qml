import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation {
    id: presentation

    Timer {
        interval: 9000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    function onActivate() { }
    function onLeave() { }

    Slide {
        Image { id: f1; source: "wallpaper.png"; anchors.fill: parent; fillMode: Image.PreserveAspectCrop }
        Text {
            anchors.centerIn: parent; width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            color: "white"; font.pixelSize: 26
            text: "<b>Bienvenido a NovatOS</b><br><br>Un escritorio elegante y conocido: barra de tareas centrada, menu Inicio y ventanas con esquinas redondeadas, ligero incluso en equipos antiguos."
        }
    }
    Slide {
        Image { source: "wallpaper.png"; anchors.fill: parent; fillMode: Image.PreserveAspectCrop }
        Text {
            anchors.centerIn: parent; width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            color: "white"; font.pixelSize: 24
            text: "<b>Microsoft 365 incluido</b><br><br>Word, Excel, PowerPoint, Outlook y Teams ya estan en el menu Inicio. Solo inicia sesion con tu cuenta."
        }
    }
    Slide {
        Image { source: "wallpaper.png"; anchors.fill: parent; fillMode: Image.PreserveAspectCrop }
        Text {
            anchors.centerIn: parent; width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            color: "white"; font.pixelSize: 24
            text: "<b>¿Necesitas Office de escritorio?</b><br><br>Abre \"Instalar Office de escritorio\" y NovatOS lo preparara con WinApps."
        }
    }
    Slide {
        Image { source: "wallpaper.png"; anchors.fill: parent; fillMode: Image.PreserveAspectCrop }
        Text {
            anchors.centerIn: parent; width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            color: "white"; font.pixelSize: 24
            text: "<b>Miles de aplicaciones gratis</b><br><br>Busca e instala programas desde Discover, la tienda de aplicaciones."
        }
    }
}
