// Windows 11 style Widgets button: weather on the taskbar, a board on click.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.plasma5support as P5
import org.kde.kirigami as Kirigami
import "weather.js" as W

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration
    readonly property bool arabic: cfg.language !== "en"
    readonly property var loc: Qt.locale(arabic ? "ar_EG" : "en_US")
    property var current: null
    property var daily: null
    property string zoneCity: ""
    property string problem: ""
    property double cpu: 0
    property double ram: 0
    property var lastCpu: null
    property var today: new Date()

    function tr(a, e) { return arabic ? a : e }
    function deg(v) { return Math.round(v) + "°" + (cfg.units === "fahrenheit" ? "F" : "C") }
    readonly property var now: current ? W.info(current.weather_code, current.is_day === 1) : null
    readonly property string place: cfg.resolvedName || cfg.city || zoneCity

    Plasmoid.icon: "weather-few-clouds"
    Plasmoid.title: tr("الأدوات", "Widgets")
    toolTipMainText: place || Plasmoid.title
    toolTipSubText: current ? deg(current.temperature_2m) + " " + tr(now.ar, now.en) : problem

    function refresh() {
        const name = cfg.city || zoneCity
        if (!name)
            return
        if (cfg.latitude === 0 && cfg.longitude === 0) {
            W.get(cfg.geoBase + "/v1/search?count=1&language=" + (arabic ? "ar" : "en") + "&name=" + encodeURIComponent(name), d => {
                if (!d)
                    return fail()
                if (!d.results || !d.results.length) {
                    problem = tr("المدينة غير موجودة", "City not found")
                    current = null
                    return
                }
                cfg.latitude = d.results[0].latitude
                cfg.longitude = d.results[0].longitude
                cfg.resolvedName = d.results[0].name
                forecast()
            })
        } else {
            forecast()
        }
    }
    function forecast() {
        W.get(cfg.apiBase + "/v1/forecast?latitude=" + cfg.latitude + "&longitude=" + cfg.longitude
              + "&current=temperature_2m,weather_code,is_day,relative_humidity_2m,wind_speed_10m"
              + "&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=5&timezone=auto"
              + "&temperature_unit=" + cfg.units, d => {
            if (!d || !d.current)
                return fail()
            problem = ""
            current = d.current
            daily = d.daily
            refreshTimer.interval = 1800000
        })
    }
    function fail() {
        problem = tr("الطقس غير متاح، تأكد من الإنترنت", "Weather unavailable, check the internet")
        refreshTimer.interval = current ? 600000 : 60000
    }

    Timer { id: refreshTimer; interval: 60000; repeat: true; running: true; onTriggered: { root.today = new Date(); root.refresh() } }
    Timer { id: soon; interval: 300; onTriggered: root.refresh() }
    Connections {
        target: root.cfg
        function onCityChanged() { root.current = null; soon.restart() }
        function onUnitsChanged() { soon.restart() }
        function onLanguageChanged() { soon.restart() }
    }

    P5.DataSource {
        engine: "executable"
        connectedSources: ["timedatectl show -p Timezone --value"]
        onNewData: (source, data) => {
            const zone = (data["stdout"] || "").trim()
            root.zoneCity = zone.indexOf("/") > 0 ? zone.split("/").pop().replace(/_/g, " ") : "Cairo"
            disconnectSource(source)
            soon.restart()
        }
    }
    // CPU and memory, only while the board is open
    P5.DataSource {
        engine: "executable"
        connectedSources: root.expanded && root.cfg.showSystem ? ["head -1 /proc/stat; grep -E 'MemTotal|MemAvailable' /proc/meminfo"] : []
        interval: 2000
        onNewData: (source, data) => {
            const lines = (data["stdout"] || "").trim().split("\n")
            if (lines.length < 3)
                return
            const f = lines[0].split(/\s+/).slice(1, 9).map(Number)
            const total = f.reduce((a, b) => a + b, 0), idle = f[3] + f[4]
            if (root.lastCpu && total > root.lastCpu[0])
                root.cpu = 1 - (idle - root.lastCpu[1]) / (total - root.lastCpu[0])
            root.lastCpu = [total, idle]
            root.ram = 1 - Number(lines[2].split(/\s+/)[1]) / Number(lines[1].split(/\s+/)[1])
        }
    }

    preferredRepresentation: compactRepresentation

    compactRepresentation: MouseArea {
        id: compact
        hoverEnabled: true
        Layout.minimumWidth: row.implicitWidth + 16
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        onClicked: root.expanded = !root.expanded
        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: 5
            color: Kirigami.Theme.textColor
            opacity: compact.containsMouse || root.expanded ? 0.08 : 0
        }
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 8
            Kirigami.Icon {
                source: root.cfg.weatherOnTaskbar && root.now ? root.now.icon : "weather-few-clouds"
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
            }
            ColumnLayout {
                spacing: 0
                visible: root.cfg.weatherOnTaskbar
                PC3.Label {
                    text: root.current ? root.deg(root.current.temperature_2m) : "--°"
                    font.pointSize: 9
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignLeft
                }
                PC3.Label {
                    text: root.current ? root.tr(root.now.ar, root.now.en) : root.tr("الطقس", "Weather")
                    font.pointSize: 9
                    opacity: 0.7
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignLeft
                }
            }
        }
    }

    component Card: Rectangle {
        default property alias content: box.data
        Layout.fillWidth: true
        implicitHeight: box.implicitHeight + 24
        radius: 8
        color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
        ColumnLayout { id: box; anchors.fill: parent; anchors.margins: 12; spacing: 8 }
    }

    fullRepresentation: Item {
        id: board
        Layout.minimumWidth: 400
        Layout.preferredWidth: 400
        Layout.maximumWidth: 400
        Layout.minimumHeight: column.implicitHeight + 24
        Layout.preferredHeight: Layout.minimumHeight
        Layout.maximumHeight: Layout.minimumHeight
        LayoutMirroring.enabled: root.arabic
        LayoutMirroring.childrenInherit: true

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            RowLayout {
                PC3.Label {
                    text: root.loc.toString(root.today, "dddd d MMMM")
                    font.pointSize: 14
                    font.bold: true
                    Layout.fillWidth: true
                }
                PC3.ToolButton {
                    icon.name: "view-refresh"
                    onClicked: root.refresh()
                    PC3.ToolTip { text: root.tr("تحديث", "Refresh"); visible: parent.hovered }
                }
                PC3.ToolButton {
                    icon.name: "configure"
                    onClicked: Plasmoid.internalAction("configure").trigger()
                    PC3.ToolTip { text: root.tr("إعدادات الأدوات", "Widget settings"); visible: parent.hovered }
                }
            }

            Card {
                PC3.Label { text: root.place; opacity: 0.7 }
                PC3.Label { visible: root.problem !== ""; text: root.problem; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                RowLayout {
                    visible: root.current !== null
                    spacing: 12
                    Kirigami.Icon { source: root.now ? root.now.icon : ""; Layout.preferredWidth: 56; Layout.preferredHeight: 56 }
                    PC3.Label { text: root.current ? root.deg(root.current.temperature_2m) : ""; font.pointSize: 28 }
                    ColumnLayout {
                        Layout.fillWidth: true
                        PC3.Label { text: root.now ? root.tr(root.now.ar, root.now.en) : "" }
                        PC3.Label {
                            opacity: 0.7
                            text: root.current ? root.tr("الرطوبة ", "Humidity ") + root.current.relative_humidity_2m + "%  ·  "
                                  + root.tr("الرياح ", "Wind ") + Math.round(root.current.wind_speed_10m) + root.tr(" كم/س", " km/h") : ""
                        }
                    }
                }
                RowLayout {
                    visible: root.daily !== null && root.current !== null
                    Repeater {
                        model: root.daily ? root.daily.time.length : 0
                        ColumnLayout {
                            required property int index
                            Layout.fillWidth: true
                            PC3.Label {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.loc.toString(new Date(root.daily.time[index] + "T12:00:00"), "ddd")
                                font.pointSize: 9
                            }
                            Kirigami.Icon {
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                source: W.info(root.daily.weather_code[index], true).icon
                            }
                            PC3.Label {
                                Layout.alignment: Qt.AlignHCenter
                                font.pointSize: 9
                                text: Math.round(root.daily.temperature_2m_max[index]) + "° / " + Math.round(root.daily.temperature_2m_min[index]) + "°"
                            }
                        }
                    }
                }
            }

            Card {
                visible: root.cfg.showCalendar
                PC3.Label { text: root.loc.toString(root.today, "MMMM yyyy"); font.bold: true }
                GridLayout {
                    columns: 7
                    Layout.fillWidth: true
                    Repeater {
                        model: 7
                        PC3.Label {
                            required property int index
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            opacity: 0.6
                            font.pointSize: 8
                            text: root.loc.dayName((index + 6) % 7, Locale.NarrowFormat)
                        }
                    }
                    Repeater {
                        model: 42
                        Rectangle {
                            required property int index
                            // weeks start on Saturday
                            readonly property int lead: (new Date(root.today.getFullYear(), root.today.getMonth(), 1).getDay() + 1) % 7
                            readonly property date day: new Date(root.today.getFullYear(), root.today.getMonth(), 1 - lead + index)
                            readonly property bool isToday: day.toDateString() === root.today.toDateString()
                            Layout.fillWidth: true
                            implicitHeight: 22
                            radius: 11
                            color: isToday ? Kirigami.Theme.highlightColor : "transparent"
                            PC3.Label {
                                anchors.centerIn: parent
                                text: parent.day.getDate()
                                font.pointSize: 9
                                color: parent.isToday ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                                opacity: parent.day.getMonth() === root.today.getMonth() ? 1 : 0.35
                            }
                        }
                    }
                }
            }

            Card {
                visible: root.cfg.showSystem
                Repeater {
                    model: [{ a: "المعالج", e: "CPU", v: root.cpu }, { a: "الذاكرة", e: "Memory", v: root.ram }]
                    RowLayout {
                        required property var modelData
                        PC3.Label { text: root.tr(modelData.a, modelData.e); Layout.preferredWidth: 70 }
                        PC3.ProgressBar { from: 0; to: 1; value: modelData.v; Layout.fillWidth: true }
                        PC3.Label { text: Math.round(modelData.v * 100) + "%"; Layout.preferredWidth: 40 }
                    }
                }
            }
        }
    }
}
