#!/bin/bash
# stageM: closer Windows 11 look (Settings app, light/dark mode, search box) and better Windows .exe support.
# Expects /root/apps and /root/wine-mono.msi to have been copied in first. Safe to run again.
set -e
export DEBIAN_FRONTEND=noninteractive
A=/root/apps

# ---------- fonts Windows programs expect (same sizes as Arial, Times, Calibri, Cambria) ----------
apt-get update
apt-get install -y --no-install-recommends fonts-liberation fonts-crosextra-carlito fonts-crosextra-caladea
apt-get clean
rm -rf /var/lib/apt/lists/*

# ---------- .NET for Windows programs, offline ----------
if [ -f /root/wine-mono.msi ]; then
  echo "0ed3ec533aef79b2f312155931cf7b1080009ac0c5b4c2bcfeb678ac948e0810  /root/wine-mono.msi" | sha256sum -c -
  install -D -m 644 /root/wine-mono.msi /usr/share/wine/mono/wine-mono-8.1.0-x86.msi
  rm -f /root/wine-mono.msi
fi
[ -f /usr/share/wine/mono/wine-mono-8.1.0-x86.msi ] || { echo "wine-mono missing"; exit 1; }
# earlier versions switched .NET and the HTML engine off, so many programs never opened
printf 'WINEDEBUG=-all\n' > /etc/environment.d/90-win11-wine.conf
printf 'export WINEDEBUG="${WINEDEBUG:--all}"\n' > /etc/profile.d/win11-wine.sh

# first sign-in: prepare Windows compatibility quietly (no pop-up window)
cat > /usr/libexec/win11-wine-init <<'EOT'
#!/bin/sh
grep -q 'boot=casper' /proc/cmdline && exit 0
[ -d "$HOME/.wine" ] && exit 0
sleep 45
env -u DISPLAY -u WAYLAND_DISPLAY -u WINEDLLOVERRIDES WINEDEBUG=-all nice -n 10 wineboot -u >/dev/null 2>&1
exit 0
EOT
chmod 755 /usr/libexec/win11-wine-init

# ---------- programs ----------
install -m 644 $A/win11ui.py /usr/share/win11/win11ui.py
install -m 755 $A/win11-settings $A/win11-theme $A/win11-explorer $A/win11-taskmgr /usr/bin/
install -m 755 $A/win11-run-exe $A/win11-fix-keyboard /usr/libexec/
sed -i 's|^MimeType=.*|MimeType=application/x-ms-dos-executable;application/x-msdownload;application/x-msdos-program;application/vnd.microsoft.portable-executable;application/x-msi;application/x-bat;application/x-ms-shortcut;application/msix;application/vnd.ms-appx;|' /usr/share/applications/wine.desktop

# ---------- Settings, with the old system settings kept as "Control Panel" ----------
cat > /usr/share/applications/win11-settings.desktop <<'EOT'
[Desktop Entry]
Type=Application
Name=Settings
Icon=preferences-system
Exec=win11-settings
Terminal=false
StartupWMClass=Settings
Categories=System;Settings;
Keywords=settings;personalization;display;network;wifi;bluetooth;about;
X-KDE-Shortcuts=Meta+I
EOT
cp /usr/share/applications/win11-settings.desktop /usr/share/kglobalaccel/win11-settings.desktop
SKEL=/etc/skel/.config
grep -q '\[win11-settings.desktop\]' $SKEL/kglobalshortcutsrc || \
  printf '\n[win11-settings.desktop]\n_k_friendly_name=Settings\n_launch=Meta+I,none,Settings\n' >> $SKEL/kglobalshortcutsrc
install -d /usr/local/share/applications
for f in systemsettings kdesystemsettings; do
  [ -f /usr/share/applications/$f.desktop ] || continue
  sed -e 's/^Name=.*/Name=Control Panel/' -e '/^Name\[/d' /usr/share/applications/$f.desktop > /usr/local/share/applications/$f.desktop
done

# ---------- windows are solid, not see-through ----------
for f in /usr/share/Kvantum/Win11OS-*/*.kvconfig; do
  sed -i 's/^translucent_windows=.*/translucent_windows=false/; s/^blurring=.*/blurring=false/' "$f"
done

# title bars too (the theme draws them at 65% opacity)
sed -i 's/opacity:0\.65;/opacity:1;/g' /usr/share/aurorae/themes/Win11OS-*/decoration.svg

# ---------- taskbar: Search box, ENG/ARA, 12-hour clock, show-desktop corner ----------
for p in win11search win11peek; do
  rm -rf /usr/share/plasma/plasmoids/$p
  cp -r $A/plasmoids/$p /usr/share/plasma/plasmoids/$p
  chmod -R a+rX /usr/share/plasma/plasmoids/$p
done
/usr/libexec/win11-fix-keyboard
python3 - <<'EOT'
import glob, re
for p in glob.glob('/usr/share/plasma/look-and-feel/com.github.yeyushengfan258.Win11OS-*/contents/layouts/org.kde.plasma.desktop-layout.js'):
    s = open(p).read()
    if 'win11search' not in s:
        s = s.replace('var tasks = panel.addWidget(', 'panel.addWidget("win11search")\n\nvar tasks = panel.addWidget(', 1)
        s = s.replace('panel.addWidget("org.kde.plasma.showdesktop")', 'panel.addWidget("win11peek")')
        s = s.replace('clock.writeConfig("dateFormat", "shortDate")',
                      'clock.writeConfig("dateFormat", "custom")\n'
                      'clock.writeConfig("customDateFormat", "M/d/yyyy")\n'
                      'clock.writeConfig("use24hFormat", 0)')
    s = s.replace('systemsettings.desktop', 'win11-settings.desktop').replace('applications:systemsettings', 'applications:win11-settings')
    open(p, 'w').write(s)

m = '/usr/share/plasma/plasmoids/menu11/contents/config/main.xml'
s = open(m).read().replace(',systemsettings.desktop,', ',win11-settings.desktop,')
# Start menu bottom row like Windows: the account on the left, only Power on the right
for key in ('downIconsFileManager', 'downIconsSystemSettings'):
    s = re.sub(r'(<entry name="%s".*?<default>)true(</default>)' % key, r'\1false\2', s, flags=re.S)
open(m, 'w').write(s)

f = '/usr/share/plasma/plasmoids/menu11/contents/ui/Footer.qml'
s = open(f).read()
if 'win11face' not in s:
    s = s.replace('source: kuser.faceIconUrl.toString() || "user-identity"', 'source: kuser.faceIconUrl.toString()')
    s = s.replace('visible: source !== ""\n', 'visible: source.toString() !== ""\n')
    s = s.replace('            onClicked: {\n                KQuickAddons.KCMShell.openSystemSettings("kcm_users")',
                  '            PlasmaCore.IconItem {\n                id: win11face\n                anchors.fill: parent\n'
                  '                anchors.margins: PlasmaCore.Units.smallSpacing\n                source: "user-identity"\n'
                  '                visible: !iconUser.visible\n            }\n\n'
                  '            onClicked: {\n                KQuickAddons.KCMShell.openSystemSettings("kcm_users")', 1)
    open(f, 'w').write(s)
EOT
rm -rf /root/apps /tmp/* /var/tmp/*
: > /etc/machine-id
echo STAGE_M_DONE
