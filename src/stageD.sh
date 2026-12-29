#!/usr/bin/env bash
# Runs INSIDE the chroot: fixes found during the boot test.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y --no-install-recommends qml-module-qt-labs-platform

# 1) taskbar layout must live in the look-and-feel package (Plasma reads it from there)
LNF=/usr/share/plasma/look-and-feel
cp /usr/share/plasma/shells/org.kde.plasma.desktop/contents/layout.js /tmp/win11-layout.js
for v in dark light; do
  mkdir -p $LNF/com.github.yeyushengfan258.Win11OS-$v/contents/layouts
  cp /tmp/win11-layout.js $LNF/com.github.yeyushengfan258.Win11OS-$v/contents/layouts/org.kde.plasma.desktop-layout.js
done
# restore the stock shell layout (undo the divert)
rm -f /usr/share/plasma/shells/org.kde.plasma.desktop/contents/layout.js
dpkg-divert --local --rename --remove /usr/share/plasma/shells/org.kde.plasma.desktop/contents/layout.js

# 2) one installer icon only: rebrand the stock launcher casper copies to the live desktop
rm -rf /etc/skel/Desktop
sed -i -E 's/Kubuntu 24\.04 LTS/Win11 Linux/g; s/Kubuntu/Win11 Linux/g' /usr/share/applications/kubuntu-calamares.desktop

# 3) faster boot / less phoning home
systemctl disable NetworkManager-wait-online.service >/dev/null 2>&1 || true
systemctl disable motd-news.timer >/dev/null 2>&1 || true

# cleanup
rm -f /tmp/win11-layout.js
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*
: > /etc/machine-id
echo STAGE_D_DONE
