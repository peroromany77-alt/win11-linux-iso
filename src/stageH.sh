#!/bin/bash
# stageH: run Windows programs (.exe/.msi) with Wine
set -e
export DEBIAN_FRONTEND=noninteractive
dpkg --add-architecture i386
apt-get update -qq
apt-get install -y --no-install-recommends wine wine64 wine32:i386 libwine libwine:i386 fonts-wine winetricks cabextract binfmt-support
# No wine-mono / gecko download prompts on first run (works offline; install later with winetricks if needed)
cat > /etc/profile.d/win11-wine.sh <<'WEOF'
export WINEDLLOVERRIDES="mscoree,mshtml="
export WINEDEBUG=-all
WEOF
mkdir -p /etc/environment.d
printf 'WINEDLLOVERRIDES=mscoree,mshtml=\nWINEDEBUG=-all\n' > /etc/environment.d/90-win11-wine.conf
# double-click .exe / .msi / .bat -> Wine
cat > /usr/share/applications/mimeapps.list <<'MEOF'
[Default Applications]
application/x-ms-dos-executable=wine.desktop
application/x-msdownload=wine.desktop
application/vnd.microsoft.portable-executable=wine.desktop
application/x-msi=wine.desktop
application/x-bat=wine.desktop
MEOF
update-desktop-database /usr/share/applications 2>/dev/null || true
apt-get clean
rm -rf /var/lib/apt/lists/*
echo STAGE_H_DONE
