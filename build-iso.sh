#!/usr/bin/env bash
# Builds the Win11-style Ubuntu 24.04 ISO from scratch. Run on Ubuntu 24.04 as root, ~12 GB free, internet needed.
#   sudo bash build-iso.sh
set -euo pipefail
[ "$EUID" -eq 0 ] || { echo "run with sudo"; exit 1; }
HERE="$(cd "$(dirname "$0")" && pwd)"
export W="${W:-$HERE/iso-build}"
mkdir -p "$W"
apt-get update
apt-get install -y --no-install-recommends debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin mtools dosfstools git rsync
[ -d "$W/chroot/bin" ] || debootstrap --arch=amd64 --variant=minbase --components=main,universe noble "$W/chroot" http://archive.ubuntu.com/ubuntu
cp "$HERE/stageA.sh" "$W/chroot/root/"; bash "$HERE/chroot-stage.sh" "$W/chroot" /bin/bash /root/stageA.sh
mkdir -p "$W/chroot/root/themes"
git clone --depth=1 https://github.com/yeyushengfan258/Win11-icon-theme.git "$W/chroot/root/themes/Win11-icon-theme-src"
git clone --depth=1 https://github.com/yeyushengfan258/Win11OS-kde.git      "$W/chroot/root/themes/Win11OS-kde-src"
cp "$HERE/stageB.sh" "$W/chroot/root/"; bash "$HERE/chroot-stage.sh" "$W/chroot" /bin/bash /root/stageB.sh
cp "$HERE/stageD.sh" "$W/chroot/root/"; bash "$HERE/chroot-stage.sh" "$W/chroot" /bin/bash /root/stageD.sh
cp "$HERE/stageE.sh" "$W/chroot/root/"; bash "$HERE/chroot-stage.sh" "$W/chroot" /bin/bash /root/stageE.sh
cp "$HERE/win11-ai" "$W/chroot/root/win11-ai"; cp "$HERE/stageF.sh" "$W/chroot/root/"; bash "$HERE/chroot-stage.sh" "$W/chroot" /bin/bash /root/stageF.sh
cp "$HERE/stageG.sh" "$W/chroot/root/"; bash "$HERE/chroot-stage.sh" "$W/chroot" /bin/bash /root/stageG.sh
cp "$HERE/stageH.sh" "$W/chroot/root/"; bash "$HERE/chroot-stage.sh" "$W/chroot" /bin/bash /root/stageH.sh
git clone --depth=1 https://github.com/prateekmedia/Menu11.git "$W/chroot/root/Menu11"
cp "$HERE/stageI.sh" "$W/chroot/root/"; bash "$HERE/chroot-stage.sh" "$W/chroot" /bin/bash /root/stageI.sh
cp "$HERE/stageJ.sh" "$W/chroot/root/"; bash "$HERE/chroot-stage.sh" "$W/chroot" /bin/bash /root/stageJ.sh
mkdir -p "$W/chroot/root/branding"; cp "$HERE"/assets/branding/* "$W/chroot/root/branding/"
cp "$HERE/stageK.sh" "$W/chroot/root/"; bash "$HERE/chroot-stage.sh" "$W/chroot" /bin/bash /root/stageK.sh
PWSH_URL=https://github.com/PowerShell/PowerShell/releases/download/v7.4.6/powershell_7.4.6-1.deb_amd64.deb
PWSH_SHA=79642721f0bc9baf07dafaab68ece1cbd822f86722492acf9b4031d41029a735
[ -s "$W/pwsh.deb" ] || { apt-get install -y curl ca-certificates; curl -fL -o "$W/pwsh.deb" "$PWSH_URL"; }
echo "$PWSH_SHA  $W/pwsh.deb" | sha256sum -c -
rm -rf "$W/chroot/root/apps"; cp -r "$HERE/apps" "$W/chroot/root/apps"; cp "$HERE/win11-ai" "$W/chroot/root/win11-ai"; cp "$W/pwsh.deb" "$W/chroot/root/pwsh.deb"
cp "$HERE/stageL.sh" "$W/chroot/root/"; bash "$HERE/chroot-stage.sh" "$W/chroot" /bin/bash /root/stageL.sh
rm -f "$W"/chroot/boot/*.old
bash "$HERE/stageC-iso.sh"
echo "الـ ISO جاهز في: $W/Win11-Linux-24.04-amd64.iso"
