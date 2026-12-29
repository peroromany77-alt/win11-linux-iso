#!/usr/bin/env bash
# Runs INSIDE the chroot: packages, kernel, desktop, installer.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

cat > /etc/apt/sources.list <<'EOF'
deb http://archive.ubuntu.com/ubuntu noble main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu noble-updates main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu noble-security main restricted universe multiverse
EOF
rm -f /etc/apt/sources.list.d/ubuntu.sources

echo win11-linux > /etc/hostname
cat > /etc/hosts <<'EOF'
127.0.0.1 localhost
127.0.1.1 win11-linux
::1 localhost ip6-localhost ip6-loopback
EOF

# debconf answers so nothing blocks
cat <<'EOF' | debconf-set-selections
grub-pc grub-pc/install_devices_empty boolean true
grub-pc grub-pc/install_devices string
keyboard-configuration keyboard-configuration/layoutcode string us
keyboard-configuration keyboard-configuration/variant select English (US)
tzdata tzdata/Areas select Africa
tzdata tzdata/Zones/Africa select Cairo
sddm shared/default-x-display-manager select sddm
EOF

apt-get update
apt-get -y dist-upgrade

BASE="systemd-sysv sudo locales tzdata dbus-user-session ca-certificates curl wget nano less \
bash-completion gnupg xz-utils zstd pciutils usbutils iproute2 iputils-ping net-tools \
network-manager wpasupplicant wireless-tools iw rfkill bluez \
pipewire pipewire-pulse pipewire-alsa wireplumber alsa-utils \
ufw apparmor apparmor-utils unattended-upgrades apt-listchanges \
plymouth plymouth-theme-spinner \
ntfs-3g exfatprogs parted gdisk e2fsprogs dosfstools btrfs-progs xfsprogs cryptsetup cryptsetup-initramfs \
xdg-utils xdg-user-dirs git"

KERNEL="linux-generic linux-firmware intel-microcode amd64-microcode casper"

BOOT="grub-pc grub-efi-amd64-signed shim-signed efibootmgr os-prober"

DESKTOP="xorg xserver-xorg-input-libinput \
plasma-desktop plasma-workspace plasma-workspace-wayland kwin-x11 sddm sddm-theme-breeze kde-config-sddm \
plasma-nm plasma-pa powerdevil bluedevil kscreen systemsettings kinfocenter xdg-desktop-portal-kde \
breeze breeze-gtk-theme breeze-icon-theme kde-config-gtk-style \
dolphin konsole kate ark gwenview kde-spectacle falkon plasma-discover \
fonts-noto-core fonts-noto-ui-core fonts-noto-color-emoji fonts-inter fonts-dejavu-core \
mesa-vulkan-drivers libgl1-mesa-dri"

INSTALLER="calamares calamares-settings-kubuntu"

LANGS="language-pack-en language-pack-ar language-pack-kde-en language-pack-kde-ar"

apt-get install -y --no-install-recommends $BASE $KERNEL $BOOT $DESKTOP $INSTALLER $LANGS

apt-get -y dist-upgrade
apt-get clean
echo STAGE_A_DONE
