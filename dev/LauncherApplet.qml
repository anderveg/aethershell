import QtQuick
import "."

// APPLET LANCEUR — ouvre le lanceur d'applications et commandes (Îlot dynamique ou Spotlight).
Item {
    id: root
    property var applet: ({})
    property real echelle: 1.0
    property bool verticale: false

    readonly property int tailleIcone: Math.round(Math.max(11, Math.round(Theme.iconSm * echelle))
                                                  * (verticale ? 1.45 : 1))
    readonly property bool actif: Theme.barStyle === "island"
        ? Theme.islandLauncherOpen
        : Theme.spotlightVisible

    implicitWidth: iconeLanceur.implicitWidth + 6
    implicitHeight: iconeLanceur.implicitHeight + 6

    Icon {
        id: iconeLanceur
        anchors.centerIn: parent
        glyph: "hexagon"
        size: root.tailleIcone
        color: root.actif
            ? Theme.accent
            : (survolLanceur.containsMouse ? Theme.accent : Theme.fg)

        Behavior on color { ColorAnimation { duration: 120 } }
    }

    MouseArea {
        id: survolLanceur
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (Theme.barStyle === "island") {
                Theme.activePopup = ""
                Theme.islandPanelOpen = false
                Theme.wallpaperPickerOpen = false
                Theme.themePickerOpen = false
                Theme.islandNotesOpen = false
                Theme.islandLiveActivityOpen = false
                Theme.islandLauncherOpen = !Theme.islandLauncherOpen
            } else {
                Theme.spotlightVisible = !Theme.spotlightVisible
            }
        }
    }
}
