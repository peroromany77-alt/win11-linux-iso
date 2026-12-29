#!/usr/bin/env bash
# Runs INSIDE the chroot: Ubuntu 26.04 base, KDE Plasma 6 desktop, installer, Windows support.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
echo win11-linux > /etc/hostname
printf '127.0.0.1 localhost\n127.0.1.1 win11-linux\n::1 localhost ip6-localhost ip6-loopback\n' > /etc/hosts
cat <<'EOF' | debconf-set-selections
grub-pc grub-pc/install_devices_empty boolean true
grub-pc grub-pc/install_devices string
keyboard-configuration keyboard-configuration/layoutcode string us
keyboard-configuration keyboard-configuration/variant select English (US)
tzdata tzdata/Areas select Africa
tzdata tzdata/Zones/Africa select Cairo
sddm shared/default-x-display-manager select sddm
EOF
dpkg --add-architecture i386
apt-get update -qq
apt-get -y dist-upgrade

BASE="systemd-sysv sudo locales tzdata dbus-user-session ca-certificates curl wget nano less bash-completion gnupg xz-utils zstd \
pciutils usbutils iproute2 iputils-ping iputils-tracepath net-tools network-manager wpasupplicant iw rfkill bluez systemd-resolved upower \
pipewire pipewire-pulse pipewire-alsa wireplumber alsa-utils ufw apparmor apparmor-utils unattended-upgrades \
plymouth plymouth-theme-spinner ntfs-3g exfatprogs parted gdisk e2fsprogs dosfstools btrfs-progs xfsprogs cryptsetup cryptsetup-initramfs \
xdg-utils xdg-user-dirs git rsync file pkexec"
KERNEL="linux-generic linux-firmware intel-microcode amd64-microcode firmware-sof-signed casper ubuntu-drivers-common fwupd"
BOOT="grub-pc grub-efi-amd64-signed shim-signed efibootmgr os-prober"
DESKTOP="xorg xserver-xorg-input-libinput plasma-desktop plasma-workspace plasma-session-x11 kwin-x11 sddm sddm-theme-breeze kde-config-sddm \
plasma-nm plasma-pa powerdevil bluedevil kscreen systemsettings kinfocenter xdg-desktop-portal-kde breeze breeze-gtk-theme breeze-icon-theme \
kde-config-gtk-style plasma-widgets-addons konsole kate ark gwenview kde-spectacle falkon elisa vlc \
qt6-style-kvantum qdbus-qt6 qml6-module-org-kde-plasma-plasma5support qml6-module-qt5compat-graphicaleffects \
fonts-noto-core fonts-noto-ui-core fonts-noto-color-emoji fonts-inter fonts-dejavu-core fonts-liberation fonts-crosextra-carlito fonts-crosextra-caladea \
mesa-vulkan-drivers libgl1-mesa-dri open-vm-tools open-vm-tools-desktop cups cups-filters print-manager"
INSTALLER="console-setup calamares calamares-settings-kubuntu"
LANGS="language-pack-en language-pack-ar language-pack-kde-en language-pack-kde-ar"
TOOLS="python3-pyqt5 python3-pyqt5.qtsvg python3-dbus python3-psutil wmctrl xdotool x11-utils"
WINE="wine wine64 wine32:i386 libwine libwine:i386 fonts-wine winetricks cabextract binfmt-support"
mkdir -p /usr/share/qt5   # falkon postinst expects it
apt-get install -y --no-install-recommends $BASE $KERNEL $BOOT $DESKTOP $INSTALLER $LANGS $TOOLS $WINE
apt-get clean
echo STAGE1_DONE
