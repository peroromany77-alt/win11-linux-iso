#!/bin/sh
# Win11 Linux: connect an installed copy to the update channel and bring it up to date.
# Run once:  sudo sh install-updates.sh
# Later versions then arrive by themselves in Windows Update.
set -e
URL=${WIN11_UPDATE_URL:-https://raw.githubusercontent.com/peroromany77-alt/win11-linux-iso/updates}
stop() { echo; echo "STOPPED: $*" >&2; exit 1; }

[ "$(id -u)" = 0 ] || stop "run it like this:  sudo sh install-updates.sh"
. /etc/os-release
[ "$VERSION_ID" = 26.04 ] && dpkg -s raye-shell >/dev/null 2>&1 ||
    stop "this is not Win11 Linux 26.04 with the Raye features. The old 24.04 version cannot be updated: install the new ISO."
grep -q 'boot=casper' /proc/cmdline && stop "you are running from the USB stick. Install the system first, then update it."
[ "$(df --output=avail -k / | tail -1)" -ge 4000000 ] || stop "less than 4 GB is free on the system disk."

echo "1/4  Adding the update key and channel"
base64 -d > /usr/share/keyrings/win11-updates.gpg <<'KEY'
mDMEazdRZhYJKwYBBAHaRw8BAQdAauWckM2+YWDQasJ4XJe0V8qPeL8uI9Z96uLZRdecmZ+0MVdp
bjExIExpbnV4IHVwZGF0ZXMgPHVwZGF0ZXNAd2luMTEtbGludXguaW52YWxpZD6IkwQTFgoAOxYh
BKQZ9jWHSd+HTOzA6VHj0Bveak0KBQJrN1FmAhsDBQsJCAcCAiICBhUKCQgLAgQWAgMBAh4HAheA
AAoJEFHj0Bveak0KtpYA/0WAV4o8Sqm6hVl+JBagIA5G/3TXBo8KTWKUDQ4rz0g2AQDyl2lVZ7VK
Eqpz1G7ue8WmaXjwrcJJn/0o4Fy26khsAg==
KEY
chmod 644 /usr/share/keyrings/win11-updates.gpg
cat > /etc/apt/sources.list.d/win11-updates.sources <<SOURCES
Types: deb
URIs: $URL
Suites: ./
Signed-By: /usr/share/keyrings/win11-updates.gpg
SOURCES
cat > /etc/apt/preferences.d/win11-raye <<'PREF'
# Only these may come from the Raye repository. The rest of its system
# is never installed, so an update cannot replace ours.
Package: *
Pin: release o=Raye
Pin-Priority: -1

Package: raye-archive-keyring raye-update raye-store raye-style raye-taskmanager raye-clock raye-calendar raye-settings raye-files libraye-archive0 raye-archive raye-controlpanel raye-regedit raye-graphics raye-scan raye-shell raye-cursor-theme raye-sound-theme raye-app-identity xdg-desktop-portal-raye raye-wine raye-wine-i386 raye-wine-mono raye-wine-gecko raye-wine-gecko-i386 raye-wine-extras raye-theme raye-icon-theme raye-first-run qml6-module-org-raye-setup plymouth-theme-raye raye-proton raye-scx raye-kernel raye-community raye-account qml6-module-org-raye-account 
Pin: release o=Raye
Pin-Priority: 500

# Raye's build of Plasma, which its theme needs
Package: src:plasma-desktop src:plasma-workspace
Pin: release o=Raye
Pin-Priority: 500

# Raye's kernel. Installed only when you turn it on (Settings, or Raye Update).
Package: linux-raye linux-image-raye linux-headers-raye linux-image-*-raye linux-headers-*-raye linux-modules-*-raye
Pin: release o=Raye
Pin-Priority: 500
PREF
mkdir -p /var/lib/win11
[ -s /var/lib/win11/splash ] || readlink -f /etc/alternatives/default.plymouth > /var/lib/win11/splash

echo "2/4  Looking for updates"
dpkg --add-architecture i386
apt-get update
apt-cache policy win11-system | grep -q 'Candidate: [0-9]' ||
    stop "the update channel could not be read. Check the internet connection and run this again."

echo "3/4  Downloading and installing (this can take a while; keep the computer on)"
export DEBIAN_FRONTEND=noninteractive
apt-get install -y --no-install-recommends -o DPkg::Lock::Timeout=300 \
    -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold win11-system ||
    stop "the installation did not finish. Run this again; if it stops again, send a photo of this window."

echo "4/4  Finishing"
systemctl daemon-reload 2>/dev/null || true
systemctl start --no-block win11-edge-install.timer 2>/dev/null || true
echo
echo "Done. Win11 Linux is now version $(cat /var/lib/win11/version 2>/dev/null)."
grep -q '^FAILED' /var/log/win11-update.log 2>/dev/null &&
    echo "Some steps failed, see /var/log/win11-update.log (or run: win11-report)."
echo "Restart the computer now."
