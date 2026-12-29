/* Thin "show desktop" strip at the end of the taskbar. */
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
        Layout.minimumWidth: 10
        Layout.preferredWidth: 10
        Layout.maximumWidth: 10
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: 3
            width: area.containsMouse ? 3 : 1
            height: parent.height * 0.5
            color: Kirigami.Theme.textColor
            opacity: area.containsMouse ? 0.8 : 0.3
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: run.connectSource("qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut 'Show Desktop'")
        }
    }
}
