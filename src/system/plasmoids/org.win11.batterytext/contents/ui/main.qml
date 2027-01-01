// "70%" beside the battery, as in the Windows tray. Takes no room on a PC without a battery.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.plasma.plasma5support as P5

PlasmoidItem {
    id: root
    property string percent: ""
    preferredRepresentation: fullRepresentation

    P5.DataSource {
        engine: "executable"
        connectedSources: ["cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1"]
        interval: 30000
        onNewData: (source, data) => root.percent = (data["stdout"] || "").trim()
    }

    fullRepresentation: PC3.Label {
        text: root.percent ? root.percent + "%" : ""
        font.pointSize: 9
        verticalAlignment: Text.AlignVCenter
        Layout.minimumWidth: root.percent ? implicitWidth + 4 : 0
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
    }
}
