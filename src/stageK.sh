#!/bin/bash
# stageK: Android-style music card (tray popup), track-change toast, music/video players, installer branding, small fixes
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends elisa vlc file python3-dbus
apt-get clean

# ---------- Android-style media card (replaces the expanded view of Plasma's media controller) ----------
P=/usr/share/plasma/plasmoids/org.kde.plasma.mediacontroller/contents/ui
[ -f $P/ExpandedRepresentation.qml.orig ] || cp $P/ExpandedRepresentation.qml $P/ExpandedRepresentation.qml.orig

cat > $P/Glyph.qml <<'QEOF'
import QtQuick 2.15

Canvas {
    id: c
    property string kind: "play"
    property color glyphColor: "white"
    width: 24
    height: 24
    onKindChanged: requestPaint()
    onGlyphColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onPaint: {
        var ctx = getContext("2d");
        ctx.reset();
        ctx.scale(width / 24, height / 24);
        ctx.fillStyle = glyphColor;
        ctx.beginPath();
        if (kind === "play") {
            ctx.moveTo(7, 4); ctx.lineTo(20, 12); ctx.lineTo(7, 20); ctx.closePath();
        } else if (kind === "pause") {
            ctx.rect(6, 4, 4, 16); ctx.rect(14, 4, 4, 16);
        } else if (kind === "prev") {
            ctx.rect(5, 5, 2.5, 14);
            ctx.moveTo(19, 5); ctx.lineTo(19, 19); ctx.lineTo(8.5, 12); ctx.closePath();
        } else {
            ctx.rect(16.5, 5, 2.5, 14);
            ctx.moveTo(5, 5); ctx.lineTo(5, 19); ctx.lineTo(15.5, 12); ctx.closePath();
        }
        ctx.fill();
    }
}
QEOF

cat > $P/ExpandedRepresentation.qml <<'QEOF'
/* Android-style media card for Win11 Linux (data plumbing from Plasma's mediacontroller, LGPL-2.0-or-later) */
import QtQuick 2.15
import QtQuick.Layouts 1.1
import QtGraphicalEffects 1.0
import org.kde.plasma.plasmoid 2.0
import org.kde.plasma.core 2.0 as PlasmaCore

Item {
    id: card

    LayoutMirroring.enabled: false
    LayoutMirroring.childrenInherit: true

    Layout.minimumWidth: 340
    Layout.preferredWidth: 360
    Layout.maximumWidth: 360
    Layout.minimumHeight: 236
    Layout.preferredHeight: 236
    Layout.maximumHeight: 236

    property double position: (mpris2Source.currentData && mpris2Source.currentData.Position) || 0
    readonly property real rate: (mpris2Source.currentData && mpris2Source.currentData.Rate) || 1
    readonly property double length: currentMetadata ? currentMetadata["mpris:length"] || 0 : 0
    readonly property bool canSeek: (mpris2Source.currentData && mpris2Source.currentData.CanSeek) || false
    property double shown: 0

    function fmt(us) {
        var s = Math.max(0, Math.floor(us / 1000000));
        var m = Math.floor(s / 60);
        s = s % 60;
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

    function retrievePosition() {
        var service = mpris2Source.serviceForSource(mpris2Source.current);
        var operation = service.operationDescription("GetPosition");
        service.startOperationCall(operation);
    }

    onPositionChanged: shown = position
    onLengthChanged: {
        shown = 0;
        retrievePosition();
    }

    Connections {
        target: Plasmoid.self
        function onExpandedChanged() {
            if (Plasmoid.expanded) retrievePosition();
        }
    }

    Timer {
        interval: 1000 / card.rate
        repeat: true
        running: root.isPlaying && Plasmoid.expanded && card.length > 0
        onTriggered: card.shown = Math.min(card.length, card.shown + 1000000)
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        anchors.margins: 4
        radius: 28
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#3a4f7a" }
            GradientStop { position: 1.0; color: "#2b3550" }
        }
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.08)
    }

    ColumnLayout {
        anchors.fill: bg
        anchors.margins: 20
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    text: root.identity
                    elide: Text.ElideRight
                    color: "#d3d9ea"
                    font.pixelSize: 12
                }
                Text {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    text: root.track || "No media playing"
                    elide: Text.ElideRight
                    color: "#ffffff"
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    text: root.artist
                    elide: Text.ElideRight
                    color: "#d3d9ea"
                    font.pixelSize: 14
                }
            }

            Item {
                id: artBox
                Layout.preferredWidth: 72
                Layout.preferredHeight: 72
                Layout.alignment: Qt.AlignTop
                Rectangle {
                    id: artMask
                    anchors.fill: parent
                    radius: 16
                    visible: false
                }
                Rectangle {
                    id: artFallback
                    anchors.fill: parent
                    radius: 16
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#4cc2ff" }
                        GradientStop { position: 0.6; color: "#f4a259" }
                        GradientStop { position: 1.0; color: "#2b2d5a" }
                    }
                    visible: art.status !== Image.Ready
                }
                Image {
                    id: art
                    anchors.fill: parent
                    source: root.albumArt
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    visible: false
                }
                OpacityMask {
                    anchors.fill: parent
                    source: art
                    maskSource: artMask
                    visible: art.status === Image.Ready
                }
            }
        }

        Item { Layout.fillHeight: true }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 18
                Rectangle {
                    id: track
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 4
                    radius: 2
                    color: Qt.rgba(1, 1, 1, 0.25)
                    Rectangle {
                        height: parent.height
                        radius: 2
                        color: "#ffffff"
                        width: card.length > 0 ? parent.width * Math.min(1, card.shown / card.length) : 0
                    }
                    Rectangle {
                        visible: card.length > 0
                        width: 4
                        height: 16
                        radius: 2
                        color: "#ffffff"
                        anchors.verticalCenter: parent.verticalCenter
                        x: (card.length > 0 ? parent.width * Math.min(1, card.shown / card.length) : 0) - 2
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: card.canSeek && card.length > 0
                    onClicked: {
                        var target = Math.max(0, Math.min(1, mouse.x / width)) * card.length;
                        card.shown = target;
                        var service = mpris2Source.serviceForSource(mpris2Source.current);
                        var operation = service.operationDescription("SetPosition");
                        operation.microseconds = target;
                        service.startOperationCall(operation);
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Text { text: card.fmt(card.shown); color: "#d3d9ea"; font.pixelSize: 12 }
                Item { Layout.fillWidth: true }
                Text { text: card.length > 0 ? card.fmt(card.length) : ""; color: "#d3d9ea"; font.pixelSize: 12 }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 18

            Item {
                width: 44; height: 44
                opacity: root.canGoPrevious ? 1 : 0.4
                Glyph { anchors.centerIn: parent; width: 26; height: 26; kind: "prev"; glyphColor: "#ffffff" }
                MouseArea {
                    anchors.fill: parent
                    enabled: root.canGoPrevious
                    onClicked: root.action_previous()
                }
            }

            Rectangle {
                width: 68; height: 48; radius: 24
                color: "#d8e2ff"
                opacity: (root.isPlaying ? root.canPause : root.canPlay) ? 1 : 0.5
                Glyph { anchors.centerIn: parent; width: 26; height: 26; kind: root.isPlaying ? "pause" : "play"; glyphColor: "#10203f" }
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.togglePlaying()
                }
            }

            Item {
                width: 44; height: 44
                opacity: root.canGoNext ? 1 : 0.4
                Glyph { anchors.centerIn: parent; width: 26; height: 26; kind: "next"; glyphColor: "#ffffff" }
                MouseArea {
                    anchors.fill: parent
                    enabled: root.canGoNext
                    onClicked: root.action_next()
                }
            }
        }
    }
}
QEOF

# ---------- track-change toast (polls MPRIS over D-Bus, shows a normal desktop notification) ----------
cat > /usr/libexec/win11-media-toast <<'PEOF'
#!/usr/bin/python3
import time, dbus, os
from urllib.parse import unquote, urlparse
last = None
while True:
    try:
        bus = dbus.SessionBus()
        names = [n for n in bus.list_names() if n.startswith("org.mpris.MediaPlayer2.")]
        for n in names:
            try:
                props = dbus.Interface(bus.get_object(n, "/org/mpris/MediaPlayer2"), "org.freedesktop.DBus.Properties")
                if str(props.Get("org.mpris.MediaPlayer2.Player", "PlaybackStatus")) != "Playing":
                    continue
                md = props.Get("org.mpris.MediaPlayer2.Player", "Metadata")
                title = str(md.get("xesam:title", ""))
                if not title and "xesam:url" in md:
                    title = os.path.splitext(os.path.basename(unquote(urlparse(str(md["xesam:url"])).path)))[0]
                artist = ", ".join(str(a) for a in md.get("xesam:artist", [])) if "xesam:artist" in md else ""
                art = str(md.get("mpris:artUrl", ""))
                key = (n, title, artist)
                if title and key != last:
                    first = last is None
                    last = key
                    nt = dbus.Interface(bus.get_object("org.freedesktop.Notifications", "/org/freedesktop/Notifications"), "org.freedesktop.Notifications")
                    icon = art.replace("file://", "") if art.startswith("file://") else "multimedia-audio-player"
                    nt.Notify("Music", 0, icon, "Now playing: " + title, artist, [], {"transient": True, "category": "x-kde.media"}, 5000)
                break
            except Exception:
                pass
    except Exception:
        pass
    time.sleep(2)
PEOF
chmod 755 /usr/libexec/win11-media-toast
cat > /etc/xdg/autostart/win11-media-toast.desktop <<'DEOF'
[Desktop Entry]
Type=Application
Name=Music notifications
Exec=/usr/libexec/win11-media-toast
X-KDE-autostart-after=plasma-workspace
OnlyShowIn=KDE;
NoDisplay=true
DEOF

# ---------- installer branding / labels ----------
B=/etc/calamares/branding/kubuntu
if [ -d /root/branding ]; then
  cp /root/branding/*.png /root/branding/show.qml $B/
  rm -f $B/0[1-9]_[A-Z]*.png $B/1[0-9]_[A-Z]*.png
fi
sed -i 's#https://kubuntu.org/contact/#https://github.com/peroromany77-alt/win11-linux-iso#; s#https://kubuntu.org/#https://github.com/peroromany77-alt/win11-linux-iso#' $B/branding.desc
sed -i 's/kubuntu_boot/win11_boot/; s/kubuntu_2404/win11_linux/' /etc/calamares/modules/partition.conf
sed -i 's/kubuntu-2404/win11-linux/' /etc/calamares/modules/oemid.conf

# VLC: no first-run privacy prompt, no network metadata lookups
mkdir -p /etc/skel/.config/vlc
printf '[qt]\nqt-privacy-ask=0\n[core]\nmetadata-network-access=0\n' > /etc/skel/.config/vlc/vlcrc
echo "stageK done"
