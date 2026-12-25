#!/usr/bin/env bash
# Runs INSIDE the chroot: Win11 look, easy Wi-Fi, security hardening, installer branding.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y --no-install-recommends \
  qt5-style-kvantum qml-module-qtgraphicaleffects qml-module-qtquick-controls \
  qml-module-qtquick-virtualkeyboard qml-module-qtquick-layouts

# ---------------------------------------------------------------- theme files
( cd /root/themes/Win11-icon-theme-src && bash ./install.sh )
( cd /root/themes/Win11OS-kde-src && bash ./install.sh )
mkdir -p /usr/share/sddm/themes
cp -r /root/themes/Win11OS-kde-src/sddm-dark/5.0/Win11OS-dark /usr/share/sddm/themes/Win11OS-dark
ls /usr/share/icons | grep -i win11 || true

# --------------------------------------------------- default look (all users)
cat > /etc/xdg/kdeglobals <<'EOF'
[General]
ColorScheme=Win11OSDark

[Icons]
Theme=Win11-dark

[KDE]
widgetStyle=kvantum
LookAndFeelPackage=com.github.yeyushengfan258.Win11OS-dark
EOF

cat > /etc/xdg/kwinrc <<'EOF'
[org.kde.kdecoration2]
library=org.kde.kwin.aurorae
theme=__aurorae__svg__Win11OS-dark
ButtonsOnLeft=
ButtonsOnRight=IAX
EOF

cat > /etc/xdg/plasmarc <<'EOF'
[Theme]
name=Win11OS-dark
EOF

cat > /etc/xdg/ksplashrc <<'EOF'
[KSplash]
Engine=KSplashQML
Theme=com.github.yeyushengfan258.Win11OS-dark
EOF

mkdir -p /etc/xdg/Kvantum /etc/skel/.config/Kvantum
printf '[General]\ntheme=Win11OS-dark\n' | tee /etc/xdg/Kvantum/kvantum.kvconfig /etc/skel/.config/Kvantum/kvantum.kvconfig >/dev/null

mkdir -p /etc/sddm.conf.d
cat > /etc/sddm.conf.d/10-win11.conf <<'EOF'
[Theme]
Current=Win11OS-dark

[General]
Numlock=on
EOF

# --------------------- Windows 11 style taskbar: centered icons, tray on right
dpkg-divert --local --rename --add /usr/share/plasma/shells/org.kde.plasma.desktop/contents/layout.js
cat > /usr/share/plasma/shells/org.kde.plasma.desktop/contents/layout.js <<'EOF'
// Win11-style layout: start button + pinned apps centered, tray/clock on the right.
var panel = new Panel
panel.location = "bottom"
panel.height = 2 * Math.floor(gridUnit * 2.5 / 2)

// fixed spacer on the left roughly equals the width of tray+clock on the right
var fixedSpacer = panel.addWidget("org.kde.plasma.panelspacer")
fixedSpacer.currentConfigGroup = ["General"]
fixedSpacer.writeConfig("expanding", false)
fixedSpacer.writeConfig("length", 200)

panel.addWidget("org.kde.plasma.panelspacer")          // expanding spacer (left)

var kickoff = panel.addWidget("org.kde.plasma.kickoff")
kickoff.currentConfigGroup = ["Shortcuts"]
kickoff.writeConfig("global", "Alt+F1")

var tasks = panel.addWidget("org.kde.plasma.icontasks")
tasks.currentConfigGroup = ["General"]
tasks.writeConfig("launchers", [
    "applications:org.kde.dolphin.desktop",
    "applications:org.kde.falkon.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:systemsettings.desktop",
    "applications:org.kde.discover.desktop"
])

panel.addWidget("org.kde.plasma.panelspacer")          // expanding spacer (right)

panel.addWidget("org.kde.plasma.systemtray")           // includes network (Wi-Fi) icon
panel.addWidget("org.kde.plasma.digitalclock")
panel.addWidget("org.kde.plasma.showdesktop")

var desktopsArray = desktopsForActivity(currentActivity());
for (var j = 0; j < desktopsArray.length; j++) {
    var d = desktopsArray[j];
    d.wallpaperPlugin = 'org.kde.image';
    d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    d.writeConfig("Image", "file:///usr/share/wallpapers/Win11OS-dark");
}
EOF

# ------------------------------------------------ easy network: `wifi` command
cat > /usr/local/bin/wifi <<'EOF'
#!/usr/bin/env bash
# Easy Wi-Fi: list networks, pick a number, type the password. Done.
command -v nmcli >/dev/null || { echo "NetworkManager is not installed"; exit 1; }
nmcli radio wifi on
nmcli device wifi rescan >/dev/null 2>&1
echo "جاري البحث عن الشبكات..."
sleep 3

declare -a SSIDS SECS
i=0
while IFS= read -r line; do
  [ -z "$line" ] && continue
  sec="${line##*:}"; rest="${line%:*}"
  sig="${rest##*:}"; ssid="${rest%:*}"
  [ -z "$ssid" ] && continue
  dup=0; for s in "${SSIDS[@]:-}"; do [ "$s" = "$ssid" ] && dup=1; done
  [ $dup -eq 1 ] && continue
  SSIDS[$i]="$ssid"; SECS[$i]="$sec"
  lock=""; [ -n "$sec" ] && [ "$sec" != "--" ] && lock="(محمية)"
  printf "  %2d) %-32s إشارة %3s%%  %s\n" "$((i+1))" "$ssid" "$sig" "$lock"
  i=$((i+1))
done < <(nmcli --escape no -t -f SSID,SIGNAL,SECURITY device wifi list | sort -t: -k2 -nr)

if [ $i -eq 0 ]; then
  echo "مفيش شبكات ظاهرة. اتأكد إن كارت الوايفاي شغّال (أو استخدم كابل شبكة، بيشتغل لوحده)."
  exit 1
fi

echo
read -rp "اكتب رقم الشبكة: " n
if ! [[ "$n" =~ ^[0-9]+$ ]] || [ "$n" -lt 1 ] || [ "$n" -gt "$i" ]; then
  echo "رقم غلط."; exit 1
fi
ssid="${SSIDS[$((n-1))]}"; sec="${SECS[$((n-1))]}"

if [ -n "$sec" ] && [ "$sec" != "--" ]; then
  read -rsp "الباسورد: " pw; echo
  nmcli device wifi connect "$ssid" password "$pw"
else
  nmcli device wifi connect "$ssid"
fi
rc=$?
if [ $rc -eq 0 ]; then echo "تم الاتصال بـ $ssid"; else echo "فشل الاتصال، راجع الباسورد وجرّب تاني"; fi
exit $rc
EOF
chmod 755 /usr/local/bin/wifi

cat > /usr/share/applications/easy-wifi.desktop <<'EOF'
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
EOF

# NetworkManager: random MAC while scanning, stable per-network MAC
mkdir -p /etc/NetworkManager/conf.d
cat > /etc/NetworkManager/conf.d/10-privacy.conf <<'EOF'
[device]
wifi.scan-rand-mac-address=yes

[connection]
wifi.cloned-mac-address=stable
ethernet.cloned-mac-address=stable
EOF
systemctl enable NetworkManager >/dev/null 2>&1 || true
systemctl enable sddm >/dev/null 2>&1 || true

# -------------------------------------------------------- live session + installer
cat > /etc/casper.conf <<'EOF'
export USERNAME="live"
export USERFULLNAME="Live session user"
export HOST="win11-linux"
export BUILD_SYSTEM="Ubuntu"
export FLAVOUR="Win11"
EOF

mkdir -p /etc/skel/Desktop
cat > /etc/skel/Desktop/install-win11-linux.desktop <<'EOF'
[Desktop Entry]
Type=Application
Version=1.0
Name=Install Win11 Linux
Name[ar]=تثبيت النظام على الجهاز
Exec=sudo -E /usr/bin/calamares-launch-normal
TryExec=/usr/bin/calamares-launch-normal
Icon=system-software-install
Terminal=false
StartupNotify=true
EOF
chmod 755 /etc/skel/Desktop/install-win11-linux.desktop

# rebrand Calamares and drop casper from the installed system
sed -i -E 's/(productName:|shortProductName:|versionedName:|bootloaderEntryName:) +Kubuntu/\1 Win11 Linux/; s/shortVersionedName: +Kubuntu 24.04 LTS/shortVersionedName: Win11 Linux 24.04/' \
  /etc/calamares/branding/kubuntu/branding.desc
sed -i 's/^      - kubuntu-installer-prompt/      - kubuntu-installer-prompt\n      - casper/' /etc/calamares/modules/packages.conf
# no 32-bit architecture on the installed system (smaller attack surface)
sed -i 's/^\(\s*-\s*command:\s*"\/usr\/bin\/dpkg --add-architecture i386"\)/    # \1/' /etc/calamares/modules/shellprocess_add386arch.conf || true

# -------------------------------------------------------------- locale/keyboard
sed -i 's/^# *\(en_US.UTF-8\)/\1/; s/^# *\(ar_EG.UTF-8\)/\1/' /etc/locale.gen
locale-gen
printf 'LANG=en_US.UTF-8\n' > /etc/default/locale
cat > /etc/default/keyboard <<'EOF'
XKBMODEL="pc105"
XKBLAYOUT="us,ara"
XKBVARIANT=","
XKBOPTIONS="grp:alt_shift_toggle"
BACKSPACE="guess"
EOF
ln -sf /usr/share/zoneinfo/Africa/Cairo /etc/localtime
echo Africa/Cairo > /etc/timezone

# ============================================================ SECURITY HARDENING
cat > /etc/sysctl.d/99-win11linux-hardening.conf <<'EOF'
# network
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1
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
net.ipv4.conf.all.log_martians = 1
# kernel
kernel.kptr_restrict = 2
kernel.dmesg_restrict = 1
kernel.yama.ptrace_scope = 1
kernel.unprivileged_bpf_disabled = 1
net.core.bpf_jit_harden = 2
kernel.sysrq = 0
kernel.randomize_va_space = 2
# filesystem
fs.protected_hardlinks = 1
fs.protected_symlinks = 1
fs.protected_fifos = 2
fs.protected_regular = 2
fs.suid_dumpable = 0
EOF

cat > /etc/security/limits.d/10-no-coredumps.conf <<'EOF'
* hard core 0
EOF

cat > /etc/modprobe.d/win11linux-blacklist.conf <<'EOF'
# rarely needed protocols/filesystems that are common attack surface
install dccp /bin/true
install sctp /bin/true
install rds /bin/true
install tipc /bin/true
install cramfs /bin/true
install freevxfs /bin/true
install jffs2 /bin/true
install hfs /bin/true
install hfsplus /bin/true
# DMA attack surface
install firewire-core /bin/true
EOF

# firewall: deny all incoming, allow outgoing, enabled at boot
sed -i 's/^ENABLED=.*/ENABLED=yes/' /etc/ufw/ufw.conf
sed -i 's/^DEFAULT_INPUT_POLICY=.*/DEFAULT_INPUT_POLICY="DROP"/; s/^DEFAULT_FORWARD_POLICY=.*/DEFAULT_FORWARD_POLICY="DROP"/' /etc/default/ufw
systemctl enable ufw >/dev/null 2>&1 || true

# AppArmor on
systemctl enable apparmor >/dev/null 2>&1 || true

# automatic security updates
cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF

# kernel command-line hardening for the INSTALLED system (live ISO keeps its own)
mkdir -p /etc/default/grub.d
cat > /etc/default/grub.d/90-win11linux-hardening.cfg <<'EOF'
GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT slab_nomerge init_on_alloc=1 init_on_free=1 page_alloc.shuffle=1 randomize_kstack_offset=on"
EOF

# root account locked; no SSH server / telnet / avahi / cups installed
passwd -l root >/dev/null

# --------------------------------------------------------------------- cleanup
rm -rf /root/themes /root/stage*.sh
apt-get -y autoremove --purge
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*
: > /etc/machine-id
rm -f /var/lib/dbus/machine-id
echo STAGE_B_DONE
