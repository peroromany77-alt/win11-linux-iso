/* The Search pill next to Start: opens the Start menu with the cursor in its search box. */
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation

    P5Support.DataSource {
        id: run
        engine: "executable"
        connectedSources: []
        onNewData: sourceName => disconnectSource(sourceName)
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 172
        Layout.preferredWidth: 172
        Layout.maximumWidth: 172
        readonly property bool dark: (Kirigami.Theme.textColor.r + Kirigami.Theme.textColor.g + Kirigami.Theme.textColor.b) > 1.5

        Rectangle {
            anchors.centerIn: parent
            width: 164
            height: Math.min(34, parent.height - 6)
            radius: height / 2
            color: parent.dark ? (area.containsMouse ? "#3d4250" : "#30343f") : (area.containsMouse ? "#ffffff" : "#fafafa")
            border.width: 1
            border.color: parent.dark ? "#474c59" : "#dcdcdc"
            Row {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 12
                spacing: 8
                Kirigami.Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    source: "search"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Search"
                    color: Kirigami.Theme.textColor
                    opacity: 0.8
                    font.pointSize: 10
                }
            }
            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                onClicked: run.connectSource("qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu")
            }
        }
    }
}
