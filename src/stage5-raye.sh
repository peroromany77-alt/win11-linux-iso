#!/bin/sh
# Runs inside the chroot after stage4: Raye Linux's desktop (Start, taskbar,
# Quick Settings, lock screen), Files, Settings and tools. Same signed
# repository and same RAYE_MIRROR option as stage4.
set -e
S=${S:-/root/s3}
F=$S/system/raye2
export DEBIAN_FRONTEND=noninteractive
KEYRING_DEB=$(ls $S/raye/raye-archive-keyring_*.deb | tail -1)
install -m 644 $S/system/raye/win11-raye.pref /etc/apt/preferences.d/win11-raye
[ -z "$RAYE_MIRROR" ] || printf '%s/\tpriority:1\n' "${RAYE_MIRROR%/}" > /etc/apt/mirrors/raye.list
apt-get update -q
apt-get install -y -q --no-install-recommends -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold \
  raye-settings raye-files raye-controlpanel raye-regedit raye-graphics raye-scan raye-shell \
  raye-cursor-theme raye-sound-theme raye-app-identity xdg-desktop-portal-raye gamemode mangohud \
  gstreamer1.0-libav gstreamer1.0-plugins-ugly pipewire-jack osslsigncode unzip
dpkg-deb --fsys-tarfile "$KEYRING_DEB" | tar -xO ./etc/apt/mirrors/raye.list > /etc/apt/mirrors/raye.list
apt-get clean

# Raye Settings and Files take the place of ours; the old names open them
rm -f /usr/local/bin/raye-settings
install -m 755 $F/win11-explorer /usr/bin/win11-explorer
install -m 755 $F/win11-settings /usr/bin/win11-settings
rm -f /usr/share/applications/win11-explorer.desktop /usr/share/applications/win11-settings.desktop \
      /usr/share/kglobalaccel/win11-explorer.desktop /usr/share/kglobalaccel/win11-settings.desktop
for m in /etc/xdg/mimeapps.list /usr/share/applications/mimeapps.list; do
  sed -i 's/=win11-explorer\.desktop$/=org.kde.dolphin.desktop/' $m
done

# the Raye taskbar, Start and Quick Settings, with this system's apps pinned
for L in /usr/share/plasma/look-and-feel/com.github.yeyushengfan258.Win11OS-*/contents/layouts; do
  [ -d "$L" ] && install -m 644 $F/layout.js $L/org.kde.plasma.desktop-layout.js
done
install -d /etc/skel/.config
install -m 644 $F/rayeshellrc /etc/skel/.config/rayeshellrc
# the Start button shows our four squares
install -D -m 644 $S/system/win11-start.svg /usr/share/icons/hicolor/scalable/apps/raye-eye.svg
kwriteconfig6 --file /etc/xdg/kdeglobals --group Sounds --key Theme raye

# Raye Wine: a button that downloads it when wanted
install -m 755 $F/win11-raye-wine /usr/bin/win11-raye-wine
install -m 755 $F/win11-raye-wine-terminal $F/win11-raye-wine-apt /usr/libexec/
cat > /usr/share/applications/win11-raye-wine.desktop <<'EOT'
[Desktop Entry]
Type=Application
Name=Install Raye Wine
Comment=Raye Linux's version of Wine for Windows programs
Exec=win11-raye-wine
Icon=wine
Terminal=false
Categories=System;Settings;
Keywords=wine;windows;exe;games;
EOT
install -m 755 $S/apps/win11-run-exe /usr/libexec/win11-run-exe
install -m 755 $S/apps/raye-run-windows /usr/bin/raye-run-windows

# no phone-link service listening on the network unless the user turns it on
f=/etc/xdg/autostart/org.kde.kdeconnect.daemon.desktop
[ ! -f $f ] || grep -q '^Hidden=true' $f || sed -i '0,/^\[Desktop Entry\]$/s//[Desktop Entry]\nHidden=true/' $f
install -d /usr/local/share/dbus-1/services
printf '[D-BUS Service]\nName=org.kde.kdeconnect\nExec=/bin/false\n' > /usr/local/share/dbus-1/services/org.kde.kdeconnect.service
# entries for a style this system does not use
for n in rayestyleconfig kcm_rayedecoration; do
  [ -f /usr/share/applications/$n.desktop ] || continue
  sed '/^NoDisplay=/d; s/^\[Desktop Entry\]$/[Desktop Entry]\nNoDisplay=true/' /usr/share/applications/$n.desktop \
    > /usr/local/share/applications/$n.desktop
done
update-desktop-database -q /usr/share/applications 2>/dev/null || true

# the holiday picture of the Start button is Raye's logo: ours takes its place
P=/usr/share/plasma/plasmoids/org.raye.start/contents/ui/christmaslogo.png
if [ -f $P ]; then
  dpkg-divert --quiet --local --rename --divert $P.raye --add $P 2>/dev/null || true
  python3 - "$P" <<'EOT'
import sys
from PyQt5 import QtCore, QtGui, QtSvg
r = QtSvg.QSvgRenderer('/usr/share/icons/hicolor/scalable/apps/raye-eye.svg')
i = QtGui.QImage(128, 128, QtGui.QImage.Format_ARGB32)
i.fill(0)
p = QtGui.QPainter(i)
r.render(p, QtCore.QRectF(20, 20, 88, 88))
p.end()
i.save(sys.argv[1])
EOT
fi
