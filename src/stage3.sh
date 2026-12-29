#!/usr/bin/env bash
# Runs INSIDE the Ubuntu 26.04 chroot after stage2: our programs, Raye Store, Windows .exe support.
# Inputs: /root/s3/apps, /root/s3/system, /root/s3/win11-ai, /root/s3/raye-stage
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
S=/root/s3
A=$S/apps

# ---------- programs ----------
install -d /usr/share/win11 /usr/libexec
install -m 644 $A/win11ui.py $A/win11translate.py $A/win11-winfns.ps1 /usr/share/win11/
for p in win11-explorer win11-taskmgr win11-snap win11-island win11-update win11-desktop win11-settings win11-theme raye-run-windows; do
  install -m 755 $A/$p /usr/bin/$p
done
for p in win11-update-helper win11-runas win11-terminal win11-cmd win11-fix-keyboard win11-run-exe; do
  install -m 755 $A/$p /usr/libexec/$p
done
install -m 755 $S/win11-ai /usr/local/bin/win11-ai
ln -sf win11-ai /usr/local/bin/ask
sh $A/win11-fixes.sh

# ---------- taskbar widgets ----------
for p in win11start win11search win11peek; do
  rm -rf /usr/share/plasma/plasmoids/$p
  cp -r $A/plasmoids/$p /usr/share/plasma/plasmoids/$p
  chmod -R a+rX /usr/share/plasma/plasmoids/$p
done
# our own Start mark (the icon theme draws another company's logo there)
install -D -m 644 $S/system/win11-start.svg /usr/share/icons/hicolor/scalable/apps/win11-start.svg
install -D -m 644 $S/system/win11-ai.svg /usr/share/icons/hicolor/scalable/apps/win11-ai.svg
for t in /usr/share/icons/Win11 /usr/share/icons/Win11-dark; do
  find $t \( -name 'start-here.svg' -o -name 'start-here-kde*.svg' -o -name 'start-here-symbolic.svg' \) -print0 |
    while IFS= read -r -d '' f; do rm -f "$f"; cp $S/system/win11-start.svg "$f"; done
done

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
entry win11-settings "Settings" preferences-system "win11-settings" "Meta+I" \
  "StartupWMClass=Settings\nCategories=System;Settings;\nKeywords=settings;personalization;display;network;wifi;bluetooth;about;"
entry win11-ai "Claude Assistant" win11-ai win11-ai "" "Categories=Utility;Network;\nName[ar]=المساعد الذكي"
cat > $SKEL/kglobalshortcutsrc <<'EOT'
[kwin]
Overview=Meta+Tab\tMeta+W,Meta+W,Toggle Overview
Walk Through Windows=Alt+Tab,Alt+Tab\tMeta+Tab,Walk Through Windows
EOT
# one Command Prompt and one PowerShell in the menu; the old settings app stays as "Control Panel"
install -d /usr/local/share/applications
for f in org.kde.konsole powershell; do
  [ -f /usr/share/applications/$f.desktop ] || continue
  sed '/^\[Desktop Entry\]/a NoDisplay=true' /usr/share/applications/$f.desktop > /usr/local/share/applications/$f.desktop
done
for f in systemsettings kdesystemsettings; do
  [ -f /usr/share/applications/$f.desktop ] || continue
  sed -e 's/^Name=.*/Name=Control Panel/' -e '/^Name\[/d' /usr/share/applications/$f.desktop > /usr/local/share/applications/$f.desktop
done

# ---------- Command Prompt and PowerShell look ----------
mkdir -p /usr/share/konsole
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
# Windows PowerShell blue (current Konsole keeps its own schemes inside the program)
colors = ['12,12,12', '197,15,31', '19,161,14', '193,156,0', '0,55,218', '136,23,152', '58,150,221', '204,204,204']
bright = ['118,118,118', '231,72,86', '22,198,12', '249,241,165', '59,120,255', '180,0,158', '97,214,214', '242,242,242']
out = ['[General]', 'Description=PowerShell blue', 'Opacity=1', '']
for name, value in (('Background', '1,36,86'), ('Foreground', '238,237,240')):
    for suffix in ('', 'Intense', 'Faint'):
        out += ['[%s%s]' % (name, suffix), 'Color=' + value, '']
for i, (n, br) in enumerate(zip(colors, bright)):
    out += ['[Color%d]' % i, 'Color=' + n, '', '[Color%dIntense]' % i, 'Color=' + br, '', '[Color%dFaint]' % i, 'Color=' + n, '']
open('/usr/share/konsole/Win11PS.colorscheme', 'w').write('\n'.join(out))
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

# ---------- Dynamic Island ----------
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

# ---------- desktop icons ----------
install -d /etc/skel/Desktop
for pair in "This PC|computer|--this-pc" "Recycle Bin|user-trash|--trash"; do
  IFS='|' read -r name icon arg <<<"$pair"
  printf '[Desktop Entry]\nType=Application\nName=%s\nIcon=%s\nExec=win11-explorer %s\n' "$name" "$icon" "$arg" > "/etc/skel/Desktop/$name.desktop"
  chmod 755 "/etc/skel/Desktop/$name.desktop"
done

# ---------- Raye Store ----------
R=$S/raye-stage
# NOT shipped: its polkit rule (installs without a password), the one-time Flatpak->apt migration
# (moves the user's apps on its own) and the Steam drive autostart.
rm -f $R/usr/share/polkit-1/rules.d/51-raye-store.rules $R/usr/lib/systemd/system/raye-store-migrate.service
mv $R/usr/share/applications/mimeapps.list /tmp/raye-mimeapps.list
cp -a --no-preserve=ownership $R/usr/. /usr/
chown -R root:root /usr/share/raye-store /usr/libexec/raye-store-*
# "Raye Community" comes from Raye Linux's own package repository, which this system does not use
python3 -I - <<'EOT'
import json
p = '/usr/share/raye-store/extras.json'
d = json.load(open(p))
d['apps'] = [a for a in d['apps'] if a.get('apt') != 'raye-community']
json.dump(d, open(p, 'w'), indent=1, ensure_ascii=False)
EOT
mkdir -p /var/lib/raye-store
printf '{"done": true, "apps": {}}\n' > /var/lib/raye-store/flatpak-to-apt.json
systemctl enable raye-store-catalog.timer >/dev/null 2>&1
flatpak remote-add --system --if-not-exists flathub /usr/share/raye-store/flathub.flatpakrepo
if [ -r /usr/share/raye-store/flatpak/overrides ]; then
  grep -E '^--(filesystem|env)=[A-Za-z0-9_./:=+~-]+$' /usr/share/raye-store/flatpak/overrides |
    while read -r o; do flatpak override --system "$o"; done
fi

# ---------- Windows programs (.exe / .msi) ----------
cat > /usr/share/applications/wine.desktop <<'EOT'
[Desktop Entry]
Type=Application
Name=Windows Program Loader (Wine)
Comment=Run Windows programs (.exe, .msi, .bat)
Exec=/usr/libexec/win11-run-exe %f
Icon=wine
Terminal=false
NoDisplay=true
Categories=Utility;
MimeType=application/x-win11-program;application/x-ms-dos-executable;application/x-msdownload;application/x-msdos-program;application/vnd.microsoft.portable-executable;application/x-msi;application/x-bat;application/x-ms-shortcut;application/msix;application/vnd.ms-appx;
EOT
cat > /usr/share/applications/win11-winecfg.desktop <<'EOT'
[Desktop Entry]
Type=Application
Name=Windows Compatibility Settings
Exec=winecfg
Icon=wine
Terminal=false
Categories=System;Settings;
EOT
cat > /etc/xdg/mimeapps.list <<'EOT'
[Default Applications]
application/x-win11-program=wine.desktop
application/x-ms-dos-executable=wine.desktop
application/x-msdownload=wine.desktop
application/x-msdos-program=wine.desktop
application/vnd.microsoft.portable-executable=wine.desktop
application/x-msi=wine.desktop
application/x-bat=wine.desktop
inode/directory=win11-explorer.desktop
application/vnd.debian.binary-package=org.raye.store.install.desktop
EOT
cp /etc/xdg/mimeapps.list /usr/share/applications/mimeapps.list
printf ':Wine:E::exe::/usr/bin/wine:\n:WineMSI:E::msi::/usr/bin/wine:\n' > /usr/lib/binfmt.d/wine.conf
cat > /usr/libexec/win11-wine-init <<'EOT'
#!/bin/sh
grep -q 'boot=casper' /proc/cmdline && exit 0
[ -d "$HOME/.wine" ] && exit 0
sleep 45
env -u DISPLAY -u WAYLAND_DISPLAY WINEDEBUG=-all nice -n 10 wineboot -u >/dev/null 2>&1
exit 0
EOT
chmod 755 /usr/libexec/win11-wine-init
cat > /etc/xdg/autostart/win11-wine-init.desktop <<'EOT'
[Desktop Entry]
Type=Application
Name=Prepare Windows compatibility
Exec=/usr/libexec/win11-wine-init
NoDisplay=true
OnlyShowIn=KDE;
EOT

# ---------- keyboard: keep Arabic + English after installing ----------
/usr/libexec/win11-fix-keyboard
printf -- '---\ndontChroot: false\ntimeout: 60\nscript:\n    - /usr/libexec/win11-fix-keyboard\n' > /etc/calamares/modules/shellprocess_win11keys.conf
install -m 755 $S/system/win11-fix-formats /usr/libexec/win11-fix-formats
printf '    - /usr/libexec/win11-fix-formats\n' >> /etc/calamares/modules/shellprocess_win11keys.conf
python3 - <<'EOT'
p = '/etc/calamares/settings.conf'; s = open(p).read()
if 'win11keys' not in s:
    s = s.replace('instances:\n', 'instances:\n- id: win11keys\n  module: shellprocess\n  config: shellprocess_win11keys.conf\n', 1)
    assert '  - shellprocess@logs\n' in s
    s = s.replace('  - shellprocess@logs\n', '  - shellprocess@win11keys\n  - shellprocess@logs\n', 1)
    open(p, 'w').write(s)
EOT

install -m 644 $A/watermark.png /usr/share/plymouth/themes/spinner/watermark.png
install -D -m 644 $S/system/win11-programs.xml /usr/share/mime/packages/win11-programs.xml
update-mime-database /usr/share/mime
update-desktop-database /usr/share/applications 2>/dev/null || true
gtk-update-icon-cache -qf /usr/share/icons/hicolor || true
update-initramfs -u -k all

# fail the build if something the programs depend on is missing
for b in pkexec qdbus6 kwriteconfig6 kcmshell6 xprop wmctrl xdotool konsole kate pwsh tracepath ubuntu-drivers gio udisksctl raye-store raye-windows raye-run-windows wine flatpak; do
  command -v $b >/dev/null || { echo "MISSING $b"; exit 1; }
done
raye_missing=$(for f in /usr/bin/raye-store /usr/libexec/raye-store-*; do head -c4 $f | grep -q ELF && ldd $f | grep "not found" || true; done)
[ -z "$raye_missing" ] || { echo "MISSING LIBS: $raye_missing"; exit 1; }
[ ! -e /usr/share/polkit-1/rules.d/51-raye-store.rules ] || { echo "unsafe polkit rule present"; exit 1; }

# every script we ship must at least parse (a bad edit here once left the .exe launcher dead)
for f in /usr/bin/win11-* /usr/bin/raye-run-windows /usr/libexec/win11-* /usr/local/bin/win11-ai /usr/share/win11/*.py; do
  case "$(head -c 64 "$f" | head -1) $f" in
    *python*|*.py) python3 -c 'import ast,sys; ast.parse(open(sys.argv[1],"rb").read())' "$f" ;;
    *) sh -n "$f" 2>/dev/null || bash -n "$f" ;;
  esac
done
rm -rf /root/s2 /root/s3 /tmp/* /var/tmp/*
apt-get clean
: > /etc/machine-id
echo STAGE3_DONE
