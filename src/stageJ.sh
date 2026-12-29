#!/bin/bash
# stageJ: make .exe/.msi double-click work (Ubuntu's wine package ships no wine.desktop), binfmt, prefix pre-init
set -e
cat > /usr/libexec/win11-run-exe <<'WEOF'
#!/bin/sh
# first run: create the Wine prefix (can take a minute), then start the program
if [ ! -d "$HOME/.wine" ]; then
  command -v kdialog >/dev/null && kdialog --passivepopup "Preparing Windows compatibility (first time only, please wait)..." 60 &
  wineboot -u >/dev/null 2>&1
fi
exec wine start /unix "$@"
WEOF
chmod 755 /usr/libexec/win11-run-exe
cat > /usr/share/applications/wine.desktop <<'WEOF'
[Desktop Entry]
Type=Application
Name=Windows Program Loader (Wine)
Comment=Run Windows programs (.exe, .msi, .bat)
Exec=/usr/libexec/win11-run-exe %f
Icon=wine
Terminal=false
NoDisplay=true
Categories=Utility;
MimeType=application/x-ms-dos-executable;application/x-msdownload;application/vnd.microsoft.portable-executable;application/x-msi;application/x-bat;application/x-ms-shortcut;
WEOF
cat > /usr/share/applications/win11-winecfg.desktop <<'WEOF'
[Desktop Entry]
Type=Application
Name=Windows Compatibility Settings
Comment=Wine configuration (Windows version, drives, audio)
Exec=winecfg
Icon=wine
Terminal=false
Categories=System;Settings;
WEOF
cp /usr/share/applications/mimeapps.list /etc/xdg/mimeapps.list
# run ./program.exe straight from a terminal too
cat > /usr/lib/binfmt.d/wine.conf <<'WEOF'
:Wine:E::exe::/usr/bin/wine:
:WineMSI:E::msi::/usr/bin/wine:
WEOF
# installed system only: create the Wine prefix in the background after first login (takes a while the first time)
cat > /usr/libexec/win11-wine-init <<'WEOF'
#!/bin/sh
grep -q 'boot=casper' /proc/cmdline && exit 0
[ -d "$HOME/.wine" ] && exit 0
sleep 45
nice -n 10 wineboot -u >/dev/null 2>&1
exit 0
WEOF
chmod 755 /usr/libexec/win11-wine-init
cat > /etc/xdg/autostart/win11-wine-init.desktop <<'WEOF'
[Desktop Entry]
Type=Application
Name=Prepare Windows compatibility
Exec=/usr/libexec/win11-wine-init
NoDisplay=true
OnlyShowIn=KDE;
WEOF
update-desktop-database /usr/share/applications 2>/dev/null || true
echo STAGE_J_DONE
