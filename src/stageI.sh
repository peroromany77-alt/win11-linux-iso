#!/bin/bash
# stageI: Windows 11 look & feel, round 2 (start menu, font, cursor, clock, desktop icons)
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y --no-install-recommends plasma-widgets-addons fonts-inter fonts-noto-core
# --- Start menu: Menu 11 (Windows 11 style: pinned grid, recommended, search, user + power footer)
rm -rf /usr/share/plasma/plasmoids/menu11
mkdir -p /usr/share/plasma/plasmoids/menu11
cp -a /root/Menu11/contents /root/Menu11/metadata.desktop /usr/share/plasma/plasmoids/menu11/
cp /root/Menu11/LICENSE /usr/share/plasma/plasmoids/menu11/ 2>/dev/null || true
sed -i 's#preferred://browser,kontact.desktop,systemsettings.desktop,org.kde.dolphin.desktop,ktp-contactlist.desktop,org.kde.kate.desktop,org.kde.discover#org.kde.falkon.desktop,org.kde.dolphin.desktop,org.kde.konsole.desktop,systemsettings.desktop,win11-ai.desktop,org.kde.discover.desktop,org.kde.kate.desktop#' /usr/share/plasma/plasmoids/menu11/contents/config/main.xml
for f in /usr/share/plasma/look-and-feel/com.github.yeyushengfan258.Win11OS-*/contents/layouts/org.kde.plasma.desktop-layout.js; do
  python3 - "$f" <<'PYEOF'
import sys,re
p=sys.argv[1]; s=open(p).read()
s=s.replace('''var kickoff = panel.addWidget("org.kde.plasma.kickoff")
kickoff.currentConfigGroup = ["Shortcuts"]
kickoff.writeConfig("global", "Alt+F1")''','''var kickoff = panel.addWidget("menu11")
kickoff.currentConfigGroup = ["Shortcuts"]
kickoff.writeConfig("global", "Alt+F1")
kickoff.currentConfigGroup = ["General"]
kickoff.writeConfig("icon", "start-here-kde")
kickoff.writeConfig("favoriteApps", ["org.kde.falkon.desktop","org.kde.dolphin.desktop","org.kde.konsole.desktop","systemsettings.desktop","win11-ai.desktop","org.kde.discover.desktop","org.kde.kate.desktop"])''')
s=s.replace('''panel.addWidget("org.kde.plasma.digitalclock")''','''var clock = panel.addWidget("org.kde.plasma.digitalclock")
clock.currentConfigGroup = ["Appearance"]
clock.writeConfig("showDate", true)
clock.writeConfig("dateDisplayFormat", "BelowTime")
clock.writeConfig("dateFormat", "shortDate")''')
open(p,'w').write(s)
PYEOF
done
# --- Font (Segoe UI Variable look-alike) and cursor
python3 - <<'PYEOF'
import configparser
p='/etc/xdg/kdeglobals'
c=configparser.RawConfigParser(); c.optionxform=str; c.read(p)
if 'General' not in c: c['General']={}
f='Inter,10,-1,5,50,0,0,0,0,0'
for k in ('font','menuFont','toolBarFont','activeFont'): c['General'][k]=f
c['General']['smallestReadableFont']='Inter,8,-1,5,50,0,0,0,0,0'
c['General']['fixed']='Noto Sans Mono,10,-1,5,50,0,0,0,0,0'
c['General']['XftAntialias']='true'
c['General']['XftHintStyle']='hintslight'
if 'WM' not in c: c['WM']={}
c['WM']['activeFont']=f
with open(p,'w') as fh: c.write(fh,space_around_delimiters=False)
PYEOF
cat > /etc/xdg/kcminputrc <<'KEOF'
[Mouse]
cursorTheme=Breeze_Snow
cursorSize=24
KEOF
mkdir -p /usr/share/icons/default
printf '[Icon Theme]\nInherits=Breeze_Snow\n' > /usr/share/icons/default/index.theme
mkdir -p /etc/sddm.conf.d
grep -q CursorTheme /etc/sddm.conf.d/*.conf 2>/dev/null || printf '[Theme]\nCursorTheme=Breeze_Snow\nFont=Inter,10\n' > /etc/sddm.conf.d/20-win11-cursor.conf
# --- KWin: blur behind translucent panels/menus
python3 - <<'PYEOF'
import configparser
p='/etc/xdg/kwinrc'
c=configparser.RawConfigParser(); c.optionxform=str; c.read(p)
if 'Plugins' not in c: c['Plugins']={}
c['Plugins']['blurEnabled']='true'
c['Plugins']['contrastEnabled']='true'
if 'Compositing' not in c: c['Compositing']={}
c['Compositing']['AnimationSpeed']='3'
with open(p,'w') as fh: c.write(fh,space_around_delimiters=False)
PYEOF
# --- Desktop icons like Windows: Recycle Bin + This PC (copied into every new user's Desktop)
mkdir -p /etc/skel/Desktop
cat > "/etc/skel/Desktop/Recycle Bin.desktop" <<'DEOF'
[Desktop Entry]
Type=Link
Name=Recycle Bin
Icon=user-trash
URL=trash:/
DEOF
cat > "/etc/skel/Desktop/This PC.desktop" <<'DEOF'
[Desktop Entry]
Type=Link
Name=This PC
Icon=computer
URL=computer:/
DEOF
chmod 755 /etc/skel/Desktop/*.desktop
apt-get clean; rm -rf /var/lib/apt/lists/*
echo STAGE_I_DONE
