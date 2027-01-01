// The three buttons Windows keeps next to the clock: emoji, touch keyboard, language.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import org.kde.kirigami as Kirigami
import org.kde.plasma.workspace.keyboardlayout as Keyboards

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation

    P5.DataSource {
        id: exec
        engine: "executable"
        onNewData: source => disconnectSource(source)
    }
    function run(cmd) { exec.connectSource(cmd) }

    Keyboards.KeyboardLayout { id: layouts }
    readonly property var layout: layouts.layoutsList.length > layouts.layout ? layouts.layoutsList[layouts.layout] : null
    readonly property string language: !layout ? "ENG"
        : layout.shortName === "ara" ? "ع" : layout.shortName === "us" || layout.shortName === "gb" ? "ENG" : layout.shortName.toUpperCase()

    component BarButton: MouseArea {
        id: button
        property string icon: ""
        property string text: ""
        property string tip: ""
        hoverEnabled: true
        Layout.fillHeight: true
        Layout.preferredWidth: 32
        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 6
            anchors.bottomMargin: 6
            radius: 5
            color: Kirigami.Theme.textColor
            opacity: button.containsMouse ? 0.08 : 0
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: 18
            height: 18
            source: button.icon
            isMask: true
            color: Kirigami.Theme.textColor
            visible: button.icon !== ""
        }
        PC3.Label {
            anchors.centerIn: parent
            text: button.text
            font.pointSize: button.text === "ع" ? 12 : 9
            visible: button.text !== ""
        }
        // a Plasma tooltip opens above the panel; an in-panel one would cover the button
        PlasmaCore.ToolTipArea { anchors.fill: parent; mainText: button.tip }
    }

    fullRepresentation: RowLayout {
        spacing: 0
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.maximumWidth: implicitWidth
        BarButton {
            visible: Plasmoid.configuration.showEmoji
            icon: "smiley-symbolic"
            tip: "Emoji / إيموجي"
            onClicked: root.run("plasma-emojier")
        }
        BarButton {
            visible: Plasmoid.configuration.showKeyboard
            icon: "input-keyboard-virtual-symbolic"
            tip: "Touch keyboard / لوحة المفاتيح"
            // a second click closes it
            onClicked: root.run("sh -c 'setsid win11-touchkeyboard >/dev/null 2>&1 &'")
        }
        BarButton {
            visible: Plasmoid.configuration.showLanguage
            text: root.language
            tip: (root.layout ? root.layout.longName : "") + "\nAlt + Shift"
            onClicked: layouts.switchToNextLayout()
        }
    }
}
