#!/usr/bin/env bash
# Runs INSIDE the chroot: install the Claude assistant (win11-ai + ask).
# Expects /root/win11-ai (the program) to have been copied in first.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y --no-install-recommends python3-pyqt5
install -m 755 /root/win11-ai /usr/local/bin/win11-ai
ln -sf win11-ai /usr/local/bin/ask

cat > /usr/share/applications/win11-ai.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Claude Assistant
Name[ar]=المساعد الذكي
Comment=Ask Claude for help
Comment[ar]=اسأل Claude عن أي حاجة
Exec=win11-ai
Icon=help-browser
Terminal=false
Categories=Utility;Network;
EOF

# pin it to the taskbar (after the Settings icon) in both Win11 layouts
for f in /usr/share/plasma/look-and-feel/com.github.yeyushengfan258.Win11OS-*/contents/layouts/org.kde.plasma.desktop-layout.js; do
  grep -q win11-ai.desktop "$f" || sed -i 's|"applications:systemsettings.desktop",|"applications:systemsettings.desktop",\n    "applications:win11-ai.desktop",|' "$f"
done

rm -f /root/win11-ai
rm -f /etc/resolv.conf && ln -s ../run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*
: > /etc/machine-id
echo STAGE_F_DONE
