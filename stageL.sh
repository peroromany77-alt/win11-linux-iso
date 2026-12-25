#!/bin/bash
# stageL: File Explorer (replaces Dolphin), Task Manager, snap layouts, virtual desktops, animations,
# Command Prompt / PowerShell, Run as administrator, Dynamic Island, Windows Update with Claude,
# keyboard fix, Windows-style installer, drivers and security updates.
# Expects /root/apps, /root/win11-ai and /root/pwsh.deb to have been copied in first.
set -e
export DEBIAN_FRONTEND=noninteractive
A=/root/apps

# ---------- security updates + packages ----------
apt-get update
apt-get -y --with-new-pkgs -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold upgrade
apt-get install -y --no-install-recommends \
  python3-psutil python3-dbus python3-pyqt5 python3-pyqt5.qtsvg wmctrl xdotool x11-utils pciutils pkexec iputils-tracepath \
  firmware-sof-signed ubuntu-drivers-common cups cups-filters print-manager fwupd /root/pwsh.deb
# keep only the newest kernel
NEW=$(ls /boot/vmlinuz-* | sed 's|/boot/vmlinuz-||' | sort -V | tail -1)
for k in $(ls /boot/vmlinuz-* | sed 's|/boot/vmlinuz-||' | grep -v "^$NEW$"); do
  base=${k%-generic}
  apt-get -y purge "linux-image-$k" "linux-modules-$k" "linux-modules-extra-$k" "linux-headers-$k" "linux-headers-$base" || true
done
[ -s "/boot/initrd.img-$NEW" ] || update-initramfs -c -k "$NEW"
ln -sf "vmlinuz-$NEW" /boot/vmlinuz
ln -sf "initrd.img-$NEW" /boot/initrd.img
rm -f /boot/*.old
apt-get -y purge dolphin

# ---------- programs ----------
install -d /usr/share/win11 /usr/libexec
install -m 644 $A/win11ui.py /usr/share/win11/win11ui.py
install -m 644 $A/win11translate.py $A/win11-winfns.ps1 /usr/share/win11/
for p in win11-explorer win11-taskmgr win11-snap win11-island win11-update win11-desktop; do
  install -m 755 $A/$p /usr/bin/$p
done
for p in win11-update-helper win11-runas win11-terminal win11-cmd win11-fix-keyboard; do
  install -m 755 $A/$p /usr/libexec/$p
done
install -m 755 /root/win11-ai /usr/local/bin/win11-ai
sh $A/win11-fixes.sh

# ---------- menu entries and keyboard shortcuts ----------
install -d /usr/share/kglobalaccel
SKEL=/etc/skel/.config
install -d $SKEL
: > $SKEL/kglobalshortcutsrc

entry() {  # file name icon exec shortcut extra-lines
  {
    printf '[Desktop Entry]\nType=Application\nName=%s\nIcon=%s\nExec=%s\nTerminal=false\n' "$2" "$3" "$4"
    [ -n "$5" ] && printf 'X-KDE-Shortcuts=%s\n' "$5"
    [ -n "$6" ] && printf '%b\n' "$6"
  } > "/usr/share/applications/$1.desktop"
  if [ -n "$5" ]; then
    cp "/usr/share/applications/$1.desktop" "/usr/share/kglobalaccel/$1.desktop"
    printf '[%s.desktop]\n_k_friendly_name=%s\n_launch=%s,none,%s\n\n' "$1" "$2" "$5" "$2" >> $SKEL/kglobalshortcutsrc
  fi
}
entry win11-explorer "File Explorer" system-file-manager "win11-explorer %U" "Meta+E" \
  "MimeType=inode/directory;\nStartupWMClass=File Explorer\nCategories=System;FileTools;FileManager;\nKeywords=files;folders;dolphin;explorer;"
entry win11-taskmgr "Task Manager" utilities-system-monitor win11-taskmgr "Ctrl+Shift+Esc" \
  "StartupWMClass=Task Manager\nCategories=System;Monitor;\nKeywords=processes;performance;taskmgr;"
entry win11-snap "Snap Layouts" view-grid win11-snap "Meta+Z" "NoDisplay=true"
entry win11-taskview "Task View" preferences-desktop-virtual "win11-desktop view" "" "Categories=Utility;"
entry win11-desktop-new "New desktop" preferences-desktop-virtual "win11-desktop new" "Meta+Ctrl+D" "Categories=Utility;"
entry win11-desktop-close "Close desktop" window-close "win11-desktop close" "Meta+Ctrl+F4" "NoDisplay=true"
entry win11-cmd "Command Prompt" utilities-terminal "/usr/libexec/win11-terminal cmd" "" \
  "Categories=System;TerminalEmulator;\nKeywords=cmd;terminal;console;\nActions=admin;\n\n[Desktop Action admin]\nName=Run as administrator\nExec=/usr/libexec/win11-runas --terminal cmd"
entry win11-powershell "Windows PowerShell" utilities-terminal "/usr/libexec/win11-terminal powershell" "" \
  "Categories=System;TerminalEmulator;\nKeywords=powershell;pwsh;terminal;\nActions=admin;\n\n[Desktop Action admin]\nName=Run as administrator\nExec=/usr/libexec/win11-runas --terminal powershell"
entry win11-update "Windows Update" system-software-update win11-update "" \
  "StartupWMClass=Windows Update\nCategories=System;Settings;\nKeywords=update;upgrade;drivers;"
cat >> $SKEL/kglobalshortcutsrc <<'EOT'
[kwin]
Overview=Meta+Tab\tMeta+W,Meta+W,Toggle Overview
Walk Through Windows=Alt+Tab,Alt+Tab\tMeta+Tab,Walk Through Windows
Walk Through Windows (Reverse)=Alt+Shift+Backtab,Alt+Shift+Backtab\tMeta+Shift+Backtab,Walk Through Windows (Reverse)
EOT
# the .pwsh package ships its own entry; keep only "Windows PowerShell" and "Command Prompt" in the menu
install -d /usr/local/share/applications
for f in org.kde.konsole powershell; do
  [ -f /usr/share/applications/$f.desktop ] || continue
  sed '/^\[Desktop Entry\]/a NoDisplay=true' /usr/share/applications/$f.desktop > /usr/local/share/applications/$f.desktop
done
printf '[Default Applications]\ninode/directory=win11-explorer.desktop\n' > /tmp/mime.new
python3 - <<'EOT'
import configparser
p = '/etc/xdg/mimeapps.list'
c = configparser.RawConfigParser(strict=False); c.optionxform = str; c.read(p)
if not c.has_section('Default Applications'):
    c.add_section('Default Applications')
c.set('Default Applications', 'inode/directory', 'win11-explorer.desktop')
with open(p, 'w') as f:
    c.write(f, space_around_delimiters=False)
EOT
rm -f /tmp/mime.new

# ---------- Command Prompt and PowerShell look ----------
cat > /usr/share/konsole/Win11CMD.profile <<'EOT'
[Appearance]
ColorScheme=WhiteOnBlack
Font=Noto Sans Mono,11

[General]
Command=/usr/libexec/win11-cmd
LocalTabTitleFormat=Command Prompt
Name=Command Prompt
Parent=FALLBACK/
EOT
cat > /usr/share/konsole/Win11PS.profile <<'EOT'
[Appearance]
ColorScheme=Win11PS
Font=Noto Sans Mono,11

[General]
Command=/usr/bin/pwsh -NoLogo
LocalTabTitleFormat=Windows PowerShell
Name=Windows PowerShell
Parent=FALLBACK/
EOT
python3 - <<'EOT'
s = open('/usr/share/konsole/WhiteOnBlack.colorscheme').read()
out, section = [], ''
for line in s.splitlines():
    if line.startswith('['):
        section = line
    if line.startswith('Color=') and section.startswith('[Background'):
        line = 'Color=1,36,86'
    if line.startswith('Description='):
        line = 'Description=PowerShell blue'
    out.append(line)
open('/usr/share/konsole/Win11PS.colorscheme', 'w').write('\n'.join(out) + '\n')
EOT
printf '[Desktop Entry]\nDefaultProfile=Win11CMD.profile\n' > /etc/xdg/konsolerc
cat > /opt/microsoft/powershell/7/profile.ps1 <<'EOT'
function prompt {
    $p = (Get-Location).Path
    $h = [Environment]::GetFolderPath('UserProfile')
    if ($p -eq $h -or $p.StartsWith("$h/")) { $p = "/Users/" + [Environment]::UserName + $p.Substring($h.Length) }
    "PS C:$($p -replace '/', '\')> "
}
. /usr/share/win11/win11-winfns.ps1
EOT
grep -q POWERSHELL_TELEMETRY_OPTOUT /etc/environment || \
  printf 'POWERSHELL_TELEMETRY_OPTOUT=1\nPOWERSHELL_UPDATECHECK=Off\n' >> /etc/environment

# ---------- Dynamic Island (replaces the old track-change toast) ----------
rm -f /etc/xdg/autostart/win11-media-toast.desktop /usr/libexec/win11-media-toast
cat > /etc/xdg/autostart/win11-island.desktop <<'EOT'
[Desktop Entry]
Type=Application
Name=Dynamic Island
Comment=Music, charging, network and keyboard notifications at the top of the screen
Exec=win11-island
Icon=preferences-desktop-notification
OnlyShowIn=KDE;
X-KDE-autostart-phase=2
EOT

# ---------- virtual desktops, snapping, animations ----------
python3 - <<'EOT'
import configparser
def edit(path, values):
    c = configparser.RawConfigParser(strict=False); c.optionxform = str; c.read(path)
    for section, items in values.items():
        if not c.has_section(section):
            c.add_section(section)
        for k, v in items.items():
            c.set(section, k, v)
    with open(path, 'w') as f:
        c.write(f, space_around_delimiters=False)
edit('/etc/xdg/kwinrc', {
    'Desktops': {'Number': '2', 'Rows': '1'},
    'Windows': {'ElectricBorderTiling': 'true', 'ElectricBorderMaximize': 'true'},
    'Plugins': {'overviewEnabled': 'true', 'slideEnabled': 'true', 'kwin4_effect_scaleEnabled': 'true',
                'kwin4_effect_squashEnabled': 'true', 'kwin4_effect_fadeEnabled': 'true',
                'kwin4_effect_maximizeEnabled': 'true', 'kwin4_effect_morphingpopupsEnabled': 'true',
                'kwin4_effect_fadingpopupsEnabled': 'true', 'kwin4_effect_loginEnabled': 'true',
                'kwin4_effect_dialogparentEnabled': 'true'},
})
edit('/etc/xdg/kdeglobals', {'KDE': {'AnimationDurationFactor': '1.25'}})
EOT

# ---------- taskbar, start menu, desktop icons ----------
FAV='org.kde.falkon.desktop,win11-explorer.desktop,systemsettings.desktop,win11-ai.desktop,org.kde.discover.desktop,org.kde.kate.desktop,win11-cmd.desktop,win11-powershell.desktop,win11-taskmgr.desktop,win11-update.desktop'
sed -i "s#<default>org.kde.falkon.desktop,org.kde.dolphin.desktop[^<]*</default>#<default>$FAV</default>#" /usr/share/plasma/plasmoids/menu11/contents/config/main.xml
for f in /usr/share/plasma/look-and-feel/com.github.yeyushengfan258.Win11OS-*/contents/layouts/org.kde.plasma.desktop-layout.js; do
  FAV="$FAV" python3 - "$f" <<'EOT'
import os, re, sys
p = sys.argv[1]; s = open(p).read()
fav = ','.join('"%s"' % x for x in os.environ['FAV'].split(','))
s = re.sub(r'(writeConfig\("favoriteApps", )\[[^\]]*\]', lambda m: m.group(1) + '[' + fav + ']', s)
launchers = ['win11-taskview', 'win11-explorer', 'org.kde.falkon', 'win11-cmd', 'systemsettings', 'win11-ai', 'org.kde.discover']
body = ',\n'.join('    "applications:%s.desktop"' % x for x in launchers)
s = re.sub(r'(writeConfig\("launchers", \[\n)[^\]]*\]', lambda m: m.group(1) + body + '\n]', s)
open(p, 'w').write(s)
EOT
done
for pair in "This PC|computer|--this-pc" "Recycle Bin|user-trash|--trash"; do
  IFS='|' read -r name icon arg <<<"$pair"
  printf '[Desktop Entry]\nType=Application\nName=%s\nIcon=%s\nExec=win11-explorer %s\n' "$name" "$icon" "$arg" > "/etc/skel/Desktop/$name.desktop"
  chmod 755 "/etc/skel/Desktop/$name.desktop"
done

# ---------- keyboard: keep Arabic + English after installing ----------
/usr/libexec/win11-fix-keyboard
printf -- '---\ndontChroot: false\ntimeout: 60\nscript:\n    - /usr/libexec/win11-fix-keyboard\n' > /etc/calamares/modules/shellprocess_win11keys.conf
python3 - <<'EOT'
p = '/etc/calamares/settings.conf'; s = open(p).read()
if 'win11keys' not in s:
    s = s.replace('instances:\n', 'instances:\n- id: win11keys\n  module: shellprocess\n  config: shellprocess_win11keys.conf\n', 1)
    assert '  - shellprocess@logs\n' in s
    s = s.replace('  - shellprocess@logs\n', '  - shellprocess@win11keys\n  - shellprocess@logs\n', 1)
    open(p, 'w').write(s)
EOT

# ---------- installer styled like Windows Setup ----------
B=/etc/calamares/branding/kubuntu
sed -i '/^sidebar:/d;/^navigation:/d' $B/branding.desc
printf '\nsidebar: none\nnavigation: widget\n' >> $B/branding.desc
cat > $B/stylesheet.qss <<'EOT'
/* Windows 11 Setup look: white page, blue accent, buttons at the bottom right */
QWidget { color: #1b1b1b; font-family: "Inter"; }
#mainApp > QWidget { background-color: #ffffff; }
#mainApp, QDialog, QStackedWidget, QScrollArea, QAbstractScrollArea > QWidget > QWidget { background-color: #ffffff; }
QLabel, QCheckBox, QRadioButton, QGroupBox { background: transparent; color: #1b1b1b; }
QLineEdit, QComboBox, QSpinBox, QPlainTextEdit, QTextEdit {
  background: #ffffff; color: #1b1b1b; border: 1px solid #c8c8c8; border-bottom: 2px solid #8a8a8a;
  border-radius: 4px; padding: 5px 8px; selection-background-color: #0067c0; selection-color: #ffffff; }
QLineEdit:focus, QComboBox:focus, QSpinBox:focus { border-bottom: 2px solid #0067c0; }
QListView, QTreeView, QTableView {
  background: #fbfbfb; color: #1b1b1b; border: 1px solid #d6d6d6; border-radius: 6px;
  selection-background-color: #0067c0; selection-color: #ffffff; }
QComboBox QAbstractItemView { background: #ffffff; color: #1b1b1b; selection-background-color: #0067c0; selection-color: #ffffff; }
QPushButton { background: #fbfbfb; color: #1b1b1b; border: 1px solid #d1d1d1; border-radius: 4px; padding: 6px 22px; min-width: 76px; }
QPushButton:hover { background: #f0f0f0; }
QPushButton:pressed, QPushButton:checked { background: #e4eef8; border-color: #0067c0; }
QPushButton:disabled { color: #a0a0a0; background: #f5f5f5; }
#view-button-next, #view-button-done { background: #0067c0; color: #ffffff; border: 1px solid #0067c0; }
#view-button-next:hover, #view-button-done:hover { background: #1975c5; }
#view-button-next:disabled, #view-button-done:disabled { background: #bfbfbf; border-color: #bfbfbf; color: #ffffff; }
QProgressBar { background: #e5e5e5; border: none; border-radius: 3px; min-height: 18px; text-align: center; color: #1b1b1b; }
QProgressBar::chunk { background: #0067c0; border-radius: 3px; }
QScrollBar:vertical { background: transparent; width: 10px; }
QScrollBar::handle:vertical { background: #c2c2c2; border-radius: 4px; min-height: 28px; }
QScrollBar::add-line, QScrollBar::sub-line { height: 0; }
QToolTip { background: #ffffff; color: #1b1b1b; border: 1px solid #d1d1d1; }
/* partition legend */
QAbstractItemView { background-color: #ffffff; color: #1b1b1b; }
EOT

# ---------- boot splash: our name under the spinner instead of the Ubuntu logo ----------
install -m 644 $A/watermark.png /usr/share/plymouth/themes/spinner/watermark.png
update-initramfs -u -k all

# no "Donate" button on the first page (it pointed at another project)
sed -i 's|^showDonateUrl:.*|showDonateUrl: false|' /etc/calamares/modules/welcome.conf

# stop the build if a program the new apps depend on is missing
for b in pkexec qdbus xprop wmctrl xdotool konsole kate pwsh tracepath ubuntu-drivers gio udisksctl; do
  command -v $b >/dev/null || { echo "MISSING $b"; exit 1; }
done

rm -rf /root/apps /root/win11-ai /root/pwsh.deb
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*
: > /etc/machine-id
echo STAGE_L_DONE
