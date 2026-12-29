#!/usr/bin/env bash
# Runs INSIDE the Ubuntu 26.04 chroot: Windows 11 look, easy networking, hardening,
# live session, installer. Inputs are in /root/s2 (theme, icons, system, branding, bin).
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
S=/root/s2

# ---------------------------------------------------------------- icons + theme
bash $S/icons/install.sh >/dev/null
bash $S/theme/install.sh >/dev/null
mkdir -p /usr/share/sddm/themes
rm -rf /usr/share/sddm/themes/Win11OS-dark
cp -r $S/theme/sddm-dark/6.0/Win11OS-dark /usr/share/sddm/themes/
for v in dark light; do
  d=/usr/share/plasma/desktoptheme/Win11OS-$v
  [ -f $d/metadata.json ] || printf '{"KPlugin":{"Id":"Win11OS-%s","Name":"Win11OS-%s","License":"GPL-3.0"},"X-Plasma-API":"5.0"}\n' $v $v > $d/metadata.json
done

# the theme's own defaults name a cursor that is not shipped and put the window buttons on the left
for v in dark light; do
  L=/usr/share/plasma/look-and-feel/com.github.yeyushengfan258.Win11OS-$v
  [ $v = dark ] && { icons=Win11-dark; scheme=Win11OSDark; cursor=breeze_cursors; } || { icons=Win11; scheme=Win11OSLight; cursor=breeze_cursors; }
  cat > $L/contents/defaults <<EOT
[kcminputrc][Mouse]
cursorTheme=$cursor

[kdeglobals][General]
ColorScheme=$scheme

[kdeglobals][Icons]
Theme=$icons

[kdeglobals][KDE]
widgetStyle=kvantum

[kwinrc][DesktopSwitcher]
LayoutName=org.kde.breeze.desktop

[kwinrc][WindowSwitcher]
LayoutName=org.kde.breeze.desktop

[kwinrc][org.kde.kdecoration2]
ButtonsOnLeft=
ButtonsOnRight=IAX
library=org.kde.kwin.aurorae
theme=__aurorae__svg__Win11OS-$v

[plasmarc][Theme]
name=Win11OS-$v
EOT
  mkdir -p $L/contents/layouts
  cp $S/system/layout.js $L/contents/layouts/org.kde.plasma.desktop-layout.js
done

# windows solid, not see-through (the theme draws them at 65 %)
for f in /usr/share/Kvantum/Win11OS-*/*.kvconfig; do
  sed -i 's/^translucent_windows=.*/translucent_windows=false/; s/^blurring=.*/blurring=false/' "$f"
done
sed -i 's/opacity:0\.65;/opacity:1;/g' /usr/share/aurorae/themes/Win11OS-*/decoration.svg

# --------------------------------------------------- default look (all users)
python3 - <<'PY'
import configparser
def edit(path, values):
    c = configparser.RawConfigParser(strict=False, delimiters=('=',)); c.optionxform = str; c.read(path)
    for section, items in values.items():
        if not c.has_section(section):
            c.add_section(section)
        for k, v in items.items():
            c.set(section, k, v)
    with open(path, 'w') as f:
        c.write(f, space_around_delimiters=False)

# colours themselves (not only the scheme name) so every app gets them
scheme = configparser.RawConfigParser(strict=False, delimiters=('=',)); scheme.optionxform = str
scheme.read('/usr/share/color-schemes/Win11OSDark.colors')
colors = {s: dict(scheme.items(s)) for s in scheme.sections() if s.startswith(('Colors:', 'WM', 'ColorEffects:'))}
edit('/etc/xdg/kdeglobals', colors)

font = 'Inter,10,-1,5,50,0,0,0,0,0'
edit('/etc/xdg/kdeglobals', {
    'General': {'ColorScheme': 'Win11OSDark', 'font': font, 'menuFont': font, 'toolBarFont': font,
                'smallestReadableFont': 'Inter,8,-1,5,50,0,0,0,0,0', 'fixed': 'Noto Sans Mono,10,-1,5,50,0,0,0,0,0'},
    'WM': {'activeFont': font},
    'Icons': {'Theme': 'Win11-dark'},
    'KDE': {'widgetStyle': 'kvantum', 'AnimationDurationFactor': '1.25', 'SingleClick': 'false',
            'LookAndFeelPackage': 'com.github.yeyushengfan258.Win11OS-dark'},
})
edit('/etc/xdg/kwinrc', {
    'org.kde.kdecoration2': {'library': 'org.kde.kwin.aurorae', 'theme': '__aurorae__svg__Win11OS-dark',
                             'ButtonsOnLeft': '', 'ButtonsOnRight': 'IAX'},
    'Desktops': {'Number': '2', 'Rows': '1'},
    'Windows': {'ElectricBorderTiling': 'true', 'ElectricBorderMaximize': 'true'},
    'Plugins': {'blurEnabled': 'true', 'overviewEnabled': 'true', 'slideEnabled': 'true', 'scaleEnabled': 'true',
                'squashEnabled': 'true', 'fadeEnabled': 'true', 'maximizeEnabled': 'true', 'loginEnabled': 'true',
                'morphingpopupsEnabled': 'true', 'fadingpopupsEnabled': 'true', 'dialogparentEnabled': 'true'},
})
edit('/etc/xdg/plasmarc', {'Theme': {'name': 'Win11OS-dark'}})
edit('/etc/xdg/ksplashrc', {'KSplash': {'Engine': 'KSplashQML', 'Theme': 'com.github.yeyushengfan258.Win11OS-dark'}})
edit('/etc/xdg/kcminputrc', {'Mouse': {'cursorTheme': 'breeze_cursors', 'cursorSize': '24'}})
PY
mkdir -p /etc/xdg/Kvantum /etc/skel/.config/Kvantum
printf '[General]\ntheme=Win11OS-dark\n' | tee /etc/xdg/Kvantum/kvantum.kvconfig /etc/skel/.config/Kvantum/kvantum.kvconfig >/dev/null
mkdir -p /usr/share/icons/default
printf '[Icon Theme]\nInherits=breeze_cursors\n' > /usr/share/icons/default/index.theme
mkdir -p /etc/sddm.conf.d
cat > /etc/sddm.conf.d/10-win11.conf <<'EOT'
[Theme]
Current=Win11OS-dark
CursorTheme=breeze_cursors
Font=Inter,10

[General]
Numlock=on
EOT

# ------------------------------------------------------------ easy networking
install -m 755 $S/system/wifi /usr/local/bin/wifi
cat > /usr/share/applications/easy-wifi.desktop <<'EOT'
[Desktop Entry]
Type=Application
Name=Connect to Wi-Fi
Name[ar]=اتصال بالإنترنت
Comment=Easy Wi-Fi connection
Comment[ar]=اتصال سهل بشبكة وايفاي
Exec=konsole -e wifi
Icon=network-wireless
Terminal=false
Categories=Network;Settings;
EOT
mkdir -p /etc/NetworkManager/conf.d /etc/netplan
cat > /etc/NetworkManager/conf.d/10-privacy.conf <<'EOT'
[device]
wifi.scan-rand-mac-address=yes

[connection]
wifi.cloned-mac-address=stable
ethernet.cloned-mac-address=stable
EOT
# Ubuntu marks wired devices "unmanaged" unless this file is masked
: > /etc/NetworkManager/conf.d/10-globally-managed-devices.conf
printf 'network:\n  version: 2\n  renderer: NetworkManager\n' > /etc/netplan/01-network-manager-all.yaml
chmod 600 /etc/netplan/01-network-manager-all.yaml
for u in NetworkManager sddm systemd-resolved ufw apparmor; do systemctl enable $u >/dev/null 2>&1; done
systemctl disable NetworkManager-wait-online.service motd-news.timer >/dev/null 2>&1 || true

# -------------------------------------------------------------- locale/keyboard
sed -i 's/^# *\(en_US.UTF-8\)/\1/; s/^# *\(ar_EG.UTF-8\)/\1/' /etc/locale.gen
locale-gen >/dev/null
printf 'LANG=en_US.UTF-8\n' > /etc/default/locale
cat > /etc/default/keyboard <<'EOT'
XKBMODEL="pc105"
XKBLAYOUT="us,ara"
XKBVARIANT=","
XKBOPTIONS="grp:alt_shift_toggle"
BACKSPACE="guess"
EOT
ln -sf /usr/share/zoneinfo/Africa/Cairo /etc/localtime
echo Africa/Cairo > /etc/timezone

# ============================================================ SECURITY HARDENING
cat > /etc/sysctl.d/99-win11linux-hardening.conf <<'EOT'
net.ipv4.conf.all.rp_filter = 2
net.ipv4.conf.default.rp_filter = 2
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv6.conf.all.accept_redirects = 0
net.ipv6.conf.default.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0
net.ipv6.conf.all.accept_source_route = 0
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv4.icmp_ignore_bogus_error_responses = 1
net.ipv4.tcp_syncookies = 1
net.ipv4.tcp_rfc1337 = 1
kernel.kptr_restrict = 2
kernel.dmesg_restrict = 1
kernel.yama.ptrace_scope = 1
kernel.unprivileged_bpf_disabled = 1
net.core.bpf_jit_harden = 2
kernel.sysrq = 0
kernel.randomize_va_space = 2
fs.protected_hardlinks = 1
fs.protected_symlinks = 1
fs.protected_fifos = 2
fs.protected_regular = 2
fs.suid_dumpable = 0
EOT
printf '* hard core 0\n' > /etc/security/limits.d/10-no-coredumps.conf
cat > /etc/modprobe.d/win11linux-blacklist.conf <<'EOT'
# rarely needed protocols/filesystems that are common attack surface
install dccp /bin/true
install sctp /bin/true
install rds /bin/true
install tipc /bin/true
install cramfs /bin/true
install freevxfs /bin/true
install jffs2 /bin/true
install firewire-core /bin/true
EOT
# firewall: deny incoming, allow outgoing, on at boot
sed -i 's/^ENABLED=.*/ENABLED=yes/' /etc/ufw/ufw.conf
sed -i 's/^DEFAULT_INPUT_POLICY=.*/DEFAULT_INPUT_POLICY="DROP"/; s/^DEFAULT_FORWARD_POLICY=.*/DEFAULT_FORWARD_POLICY="DROP"/' /etc/default/ufw
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOT'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOT
mkdir -p /etc/default/grub.d
cat > /etc/default/grub.d/90-win11linux-hardening.cfg <<'EOT'
GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT slab_nomerge init_on_alloc=1 page_alloc.shuffle=1 randomize_kstack_offset=on"
GRUB_DISTRIBUTOR="Win11 Linux"
EOT
passwd -l root >/dev/null

# ---------------------------------------------------- Windows program support
install -D -m 644 $S/bin/wine-mono.msi /usr/share/wine/mono/wine-mono-9.4.0-x86.msi
mkdir -p /etc/environment.d
printf 'WINEDEBUG=-all\n' > /etc/environment.d/90-win11-wine.conf
printf 'export WINEDEBUG="${WINEDEBUG:--all}"\n' > /etc/profile.d/win11-wine.sh

# ----------------------------------------------------------------- PowerShell
apt-get install -y --no-install-recommends $S/bin/pwsh.deb >/dev/null
printf 'POWERSHELL_TELEMETRY_OPTOUT=1\nPOWERSHELL_UPDATECHECK=Off\n' >> /etc/environment

# --------------------------------------------------------------- live session
cat > /etc/casper.conf <<'EOT'
export USERNAME="live"
export USERFULLNAME="Live session user"
export HOST="win11-linux"
export BUILD_SYSTEM="Ubuntu"
export FLAVOUR="Win11"
EOT
# casper does not know a Plasma-on-X11 session, so name it after casper's own autologin step
mkdir -p /etc/initramfs-tools/scripts/casper-bottom
cat > /etc/initramfs-tools/scripts/casper-bottom/16win11autologin <<'EOT'
#!/bin/sh
PREREQ="15autologin"
prereqs() { echo "$PREREQ"; }
case $1 in prereqs) prereqs; exit 0 ;; esac
if [ -f /root/etc/sddm.conf ]; then
    sed -i 's/^Session=.*/Session=plasmax11.desktop/' /root/etc/sddm.conf
fi
EOT
chmod 755 /etc/initramfs-tools/scripts/casper-bottom/16win11autologin
# no auto-lock in the live session (nobody knows its password)
cat > /usr/libexec/win11-live-tweaks <<'EOT'
#!/bin/sh
mkdir -p /etc/xdg
exit 0
EOT
chmod 755 /usr/libexec/win11-live-tweaks
cat > /etc/systemd/system/win11-live-tweaks.service <<'EOT'
[Unit]
Description=Win11 Linux live session tweaks (no auto-lock)
ConditionKernelCommandLine=boot=casper
After=casper.service
Before=display-manager.service

[Service]
Type=oneshot
ExecStart=/usr/libexec/win11-live-tweaks

[Install]
WantedBy=multi-user.target
EOT
systemctl enable win11-live-tweaks.service >/dev/null 2>&1
cat > /etc/xdg/autostart/win11-live-power.desktop <<'EOT'
[Desktop Entry]
Type=Application
Name=Win11 live session power
Exec=sh -c "grep -q boot=casper /proc/cmdline && systemctl --user stop plasma-powerdevil.service"
OnlyShowIn=KDE;
NoDisplay=true
X-KDE-autostart-phase=2
EOT

# ------------------------------------------------------------------ installer
C=/etc/calamares
B=$C/branding/kubuntu
cat > $C/modules/before_bootloader_context.conf <<'EOT'
---
# grub and shim are already inside the image: nothing to fetch, no internet needed
firmwareType:
    bios: "-/bin/true"
    "*": "-/bin/true"
EOT
sed -i 's/^update_db: true/update_db: false/; s/^  - remove:/  - try_remove:/; s/^      - kubuntu-installer-prompt/      - kubuntu-installer-prompt\n      - casper/' $C/modules/packages.conf
sed -i '/^  - automirror$/d; /^  - pkgselect$/d; /^  - contextualprocess@pkgselect_action$/d; /^  - contextualprocess@pkgselect_snap_action$/d' $C/settings.conf
sed -i '/^        - internet$/d; s|^showDonateUrl:.*|showDonateUrl: false|' $C/modules/welcome.conf
printf -- '---\ndontChroot: true\ntimeout: 120\nscript:\n    - "calamares-logs-helper ${ROOT} || true"\n' > $C/modules/shellprocess_logs.conf
# the kubuntu step failed the whole installation when a file was already absent
printf -- '---\ndontChroot: true\ntimeout: 30\nscript:\n    - "rm -f ${ROOT}/etc/apt/sources.list.d/cdrom.sources"\n    - "umount ${ROOT}/cdrom || true"\n    - "rmdir ${ROOT}/cdrom || true"\n' > $C/modules/shellprocess_rmcdrom.conf
sed -i 's/^region: .*/region: "Africa"/; s/^zone: .*/zone: "Cairo"/' $C/modules/locale.conf
sed -i 's/kubuntu_boot/win11_boot/; s/kubuntu_2604/win11_linux/' $C/modules/partition.conf
sed -i 's/kubuntu-2604/win11-linux/' $C/modules/oemid.conf
sed -i 's/executable: "startkde"/executable: "startplasma-x11"/; s/desktopFile: "plasma"$/desktopFile: "plasmax11"/' $C/modules/displaymanager.conf
sed -i 's/^allowWeakPasswords: false/allowWeakPasswords: true/' $C/modules/users.conf

cp $S/branding/*.png $S/branding/show.qml $B/
rm -f $B/0[1-9]-*.png $B/0[1-9]_[A-Z]*.png
python3 - <<'PY'
import re
p = '/etc/calamares/branding/kubuntu/branding.desc'
s = open(p).read()
for key, val in (('productName', 'Win11 Linux'), ('shortProductName', 'Win11 Linux'), ('versionedName', 'Win11 Linux'),
                 ('shortVersionedName', 'Win11 Linux 26.04'), ('bootloaderEntryName', 'Win11 Linux'),
                 ('productUrl', 'https://github.com/peroromany77-alt/win11-linux-iso'),
                 ('supportUrl', 'https://github.com/peroromany77-alt/win11-linux-iso')):
    s = re.sub(r'(?m)^(\s*%s:\s*).*$' % key, lambda m: m.group(1) + val, s)
s = re.sub(r'(?m)^(sidebar|navigation):.*\n', '', s)
s = s.rstrip('\n') + '\n\nsidebar: none\nnavigation: widget\n'
open(p, 'w').write(s)
PY
cp $S/system/installer.qss $B/stylesheet.qss
cp $S/system/check.svg $B/check.svg
sed -i -E 's/^Name(\[[^]]*\])?=.*//; /^$/d; s/^\[Desktop Entry\]$/[Desktop Entry]\nName=Install Win11 Linux\nName[ar]=تثبيت Win11 Linux على الجهاز/' /usr/share/applications/kubuntu-calamares.desktop
sh $S/fix-installer-desktop.sh

apt-get clean
echo STAGE2_DONE

# lock screen: the same wallpaper as the desktop
printf '[Daemon]\nAutolock=false\nLockOnResume=true\n\n[Greeter]\nWallpaperPlugin=org.kde.image\n\n[Greeter][Wallpaper][org.kde.image][General]\nImage=file:///usr/share/wallpapers/Win11OS-dark/contents/images/3840x2400.jpg\nPreviewImage=file:///usr/share/wallpapers/Win11OS-dark/contents/images/3840x2400.jpg\n' > /etc/xdg/kscreenlockerrc
# like Windows: Start > Shut down acts at once (apps with unsaved work still ask)
printf '[General]\nconfirmLogout=false\n' > /etc/xdg/ksmserverrc
