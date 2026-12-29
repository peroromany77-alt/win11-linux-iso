/* Start menu in the Windows 11 layout: search, pinned grid, all apps, recommended, user and power. */
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.private.sessions as Sessions

PlasmoidItem {
    id: root

    switchWidth: 0
    switchHeight: 0
    preferredRepresentation: compactRepresentation
    hideOnWindowDeactivate: true

    readonly property bool dark: (Kirigami.Theme.textColor.r + Kirigami.Theme.textColor.g + Kirigami.Theme.textColor.b) > 1.5
    readonly property color hoverColor: dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06)
    readonly property color lineColor: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.10)

    KCoreAddons.KUser { id: kuser }
    Sessions.SessionManagement { id: session }

    Kicker.RootModel {
        id: rootModel
        autoPopulate: false
        appletInterface: root
        flat: true
        sorted: true
        showSeparators: false
        showAllApps: true
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        Component.onCompleted: refresh()
    }
    Kicker.SimpleFavoritesModel {
        id: pinned
        favorites: ["org.kde.falkon.desktop", "win11-explorer.desktop", "org.raye.store.desktop",
                    "win11-settings.desktop", "win11-ai.desktop", "win11-cmd.desktop",
                    "win11-powershell.desktop", "win11-taskmgr.desktop", "org.kde.kate.desktop",
                    "org.kde.gwenview.desktop", "org.kde.elisa.desktop", "vlc.desktop"]
    }
    Kicker.RecentUsageModel {
        id: recent
        shownItems: Kicker.RecentUsageModel.OnlyDocs
        ordering: Kicker.RecentUsageModel.Recent
    }
    Kicker.RunnerModel {
        id: runner
        appletInterface: root
        mergeResults: true
    }

    compactRepresentation: MouseArea {
        id: button
        Layout.minimumWidth: height
        Layout.preferredWidth: height
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded
        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: 6
            color: button.containsMouse || root.expanded ? root.hoverColor : "transparent"
        }
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(parent.height * 0.62)
            height: width
            source: "win11-start"
        }
    }

    // one app tile or row, used by every list
    component Tile: MouseArea {
        id: tile
        property string label
        property var iconSource
        property bool row: false
        property string detail: ""
        hoverEnabled: true
        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: 6
            color: tile.containsMouse || tile.activeFocus ? root.hoverColor : "transparent"
        }
        GridLayout {
            anchors.fill: parent
            anchors.margins: 6
            columns: tile.row ? 2 : 1
            rowSpacing: 6
            columnSpacing: 10
            Kirigami.Icon {
                Layout.alignment: Qt.AlignCenter
                Layout.preferredWidth: tile.row ? 28 : 36
                Layout.preferredHeight: tile.row ? 28 : 36
                source: tile.iconSource
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                QQC.Label {
                    Layout.fillWidth: true
                    text: tile.label
                    elide: Text.ElideRight
                    horizontalAlignment: tile.row ? Text.AlignLeft : Text.AlignHCenter
                    font.pointSize: 9
                }
                QQC.Label {
                    Layout.fillWidth: true
                    visible: tile.detail !== ""
                    text: tile.detail
                    elide: Text.ElideMiddle
                    opacity: 0.6
                    font.pointSize: 8
                }
            }
        }
    }

    component FlatButton: QQC.AbstractButton {
        id: flat
        padding: 8
        leftPadding: 12
        rightPadding: 12
        contentItem: QQC.Label { text: flat.text; font.pointSize: 9; horizontalAlignment: Text.AlignHCenter }
        background: Rectangle {
            radius: 6
            color: flat.hovered ? root.hoverColor : "transparent"
            border.width: 1
            border.color: root.lineColor
        }
    }

    fullRepresentation: Item {
        id: menu
        Layout.minimumWidth: 640
        Layout.preferredWidth: 640
        Layout.maximumWidth: 640
        Layout.minimumHeight: 640
        Layout.preferredHeight: 640
        Layout.maximumHeight: 640

        property bool allApps: false
        readonly property bool searching: field.text.length > 0

        function start() {
            field.text = ""
            allApps = false
            field.forceActiveFocus()
            recent.refresh()
        }
        function launch(model, row) {
            model.trigger(row, "", null)
            root.expanded = false
        }

        Connections {
            target: root
            function onExpandedChanged() { if (root.expanded) menu.start() }
        }
        Component.onCompleted: start()

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 14

            QQC.TextField {
                id: field
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                leftPadding: 38
                placeholderText: "Search for apps, settings, and documents"
                background: Rectangle {
                    radius: 19
                    color: root.dark ? Qt.rgba(0, 0, 0, 0.25) : Qt.rgba(1, 1, 1, 0.8)
                    border.width: 1
                    border.color: field.activeFocus ? Kirigami.Theme.highlightColor : root.lineColor
                }
                Kirigami.Icon {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    source: "search"
                }
                onTextChanged: runner.query = text
                onAccepted: if (menu.searching && results.count > 0) menu.launch(results.model, results.currentIndex)
                Keys.onDownPressed: results.incrementCurrentIndex()
                Keys.onUpPressed: results.decrementCurrentIndex()
                Keys.onEscapePressed: root.expanded = false
            }

            // search results
            ListView {
                id: results
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: menu.searching
                clip: true
                model: runner.count > 0 ? runner.modelForRow(0) : null
                onCountChanged: currentIndex = 0
                highlight: Rectangle { radius: 6; color: root.hoverColor }
                highlightMoveDuration: 0
                delegate: Tile {
                    required property int index
                    required property var model
                    width: ListView.view.width
                    height: 44
                    row: true
                    label: model.display
                    iconSource: model.decoration
                    onClicked: menu.launch(results.model, index)
                }
            }

            // pinned + recommended
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !menu.searching && !menu.allApps
                spacing: 10

                RowLayout {
                    Layout.leftMargin: 20
                    Layout.rightMargin: 20
                    QQC.Label { text: "Pinned"; font.bold: true; Layout.fillWidth: true }
                    FlatButton { text: "All apps  ›"; onClicked: menu.allApps = true }
                }
                GridView {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 2 * cellHeight
                    Layout.leftMargin: 8
                    Layout.rightMargin: 8
                    interactive: false
                    cellWidth: Math.floor(width / 6)
                    cellHeight: 82
                    model: pinned
                    delegate: Tile {
                        required property int index
                        required property var model
                        width: GridView.view.cellWidth
                        height: GridView.view.cellHeight
                        label: model.display
                        iconSource: model.decoration
                        onClicked: menu.launch(pinned, index)
                    }
                }
                QQC.Label { text: "Recommended"; font.bold: true; Layout.leftMargin: 20; Layout.topMargin: 8 }
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.leftMargin: 14
                    Layout.rightMargin: 14
                    GridView {
                        id: recentView
                        anchors.fill: parent
                        clip: true
                        interactive: false
                        cellWidth: Math.floor(width / 2)
                        cellHeight: 50
                        model: recent
                        delegate: Tile {
                            required property int index
                            required property var model
                            width: GridView.view.cellWidth
                            height: GridView.view.cellHeight
                            row: true
                            visible: index < 2 * Math.floor(recentView.height / 50)
                            label: model.display
                            detail: model.description || ""
                            iconSource: model.decoration
                            onClicked: menu.launch(recent, index)
                        }
                    }
                    QQC.Label {
                        visible: recentView.count === 0
                        x: 8
                        opacity: 0.6
                        font.pointSize: 9
                        text: "Files you open will show up here."
                    }
                }
            }

            // all apps
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !menu.searching && menu.allApps
                RowLayout {
                    Layout.leftMargin: 20
                    Layout.rightMargin: 20
                    QQC.Label { text: "All apps"; font.bold: true; Layout.fillWidth: true }
                    FlatButton { text: "‹  Back"; onClicked: menu.allApps = false }
                }
                ListView {
                    id: all
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.leftMargin: 12
                    clip: true
                    model: rootModel.count > 0 ? rootModel.modelForRow(0) : null
                    QQC.ScrollBar.vertical: QQC.ScrollBar {}
                    delegate: Tile {
                        required property int index
                        required property var model
                        width: ListView.view.width - 14
                        height: 40
                        row: true
                        label: model.display
                        iconSource: model.decoration
                        onClicked: menu.launch(all.model, index)
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: root.lineColor }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 20
                spacing: 10
                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    radius: 16
                    color: Kirigami.Theme.highlightColor
                    QQC.Label {
                        anchors.centerIn: parent
                        color: "white"
                        font.bold: true
                        text: (kuser.fullName || kuser.loginName || "?").charAt(0).toUpperCase()
                    }
                }
                QQC.Label { text: kuser.fullName || kuser.loginName; Layout.fillWidth: true }
                QQC.AbstractButton {
                    id: power
                    implicitWidth: 36
                    implicitHeight: 36
                    onClicked: powerMenu.open()
                    contentItem: Item {
                        Kirigami.Icon { anchors.centerIn: parent; width: 18; height: 18; source: "system-shutdown-symbolic"; isMask: true; color: Kirigami.Theme.textColor }
                    }
                    background: Rectangle { radius: 6; color: power.hovered ? root.hoverColor : "transparent" }
                    QQC.Menu {
                        id: powerMenu
                        y: -height
                        x: -width + power.width
                        QQC.MenuItem { text: "Lock"; onTriggered: session.lock() }
                        QQC.MenuItem { text: "Sign out"; onTriggered: session.requestLogout() }
                        QQC.MenuItem { text: "Sleep"; onTriggered: session.suspend() }
                        QQC.MenuItem { text: "Restart"; onTriggered: session.requestReboot() }
                        QQC.MenuItem { text: "Shut down"; onTriggered: session.requestShutdown() }
                    }
                }
            }
        }
    }
}
