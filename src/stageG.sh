#!/usr/bin/env bash
# Runs INSIDE the chroot: make the Calamares installer work with NO internet, and add VMware guest tools.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
C=/etc/calamares

# 1) EFI step ran `apt-cdrom add`, deleted the http apt sources and ran `apt-get update`.
#    This ISO has no package pool and grub-efi/shim are already inside the image, so do nothing.
cat > $C/modules/before_bootloader_context.conf <<'EOF'
---
firmwareType:
    bios: "-/bin/true"
    "*": "-/bin/true"
EOF

# 2) no `apt-get update` during install; removal of missing packages must not abort the install
sed -i 's/^update_db: true/update_db: false/' $C/modules/packages.conf
sed -i 's/^  - remove:/  - try_remove:/' $C/modules/packages.conf

# 3) automirror needs the internet to rewrite apt sources; our sources are already correct
sed -i '/^  - automirror$/d' $C/settings.conf

# 4) do not warn (or nag) about missing internet; it was never required
sed -i '/^        - internet$/d' $C/modules/welcome.conf

# 4b) ROOT CAUSE of "rsync failed with error code 127": unpackfs copies the system with rsync, which was missing.
#     Also drop the "Customize" page (pkgselect): its Minimal/extra options run apt commands that need the internet.
sed -i '/^  - pkgselect$/d' $C/settings.conf
sed -i '/^  - contextualprocess@pkgselect_action$/d;/^  - contextualprocess@pkgselect_snap_action$/d' $C/settings.conf
# default timezone: Cairo
sed -i 's/^region: .*/region: "Africa"/;s/^zone: .*/zone: "Cairo"/' $C/modules/locale.conf

# 4c) BROWSER FIX: Ubuntu 24.04 blocks the Chromium sandbox (QtWebEngine/Falkon) via AppArmor
#     (kernel.apparmor_restrict_unprivileged_userns=1) -> Falkon crashed on start.
#     Keep the restriction ON system-wide, and grant userns only to the browser binaries.
cat > /etc/apparmor.d/win11-falkon <<'AAEOF'
abi <abi/4.0>,
include <tunables/global>

profile win11-falkon /usr/bin/falkon flags=(unconfined) {
  userns,
}

profile win11-qtwebengine /usr/lib/x86_64-linux-gnu/qt5/libexec/QtWebEngineProcess flags=(unconfined) {
  userns,
}
AAEOF

# Ubuntu's apparmor.service is deliberately skipped on a live ISO (ConditionPathExists=!/run/live/overlay/work),
# so in the live session the browser profile above would never load. Load it with our own unit (live + installed).
cat > /etc/systemd/system/win11-browser-aa.service <<'AAEOF'
[Unit]
Description=Load AppArmor profile that lets the web browser sandbox start
ConditionSecurity=apparmor
Before=display-manager.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c '/sbin/apparmor_parser -r /etc/apparmor.d/win11-falkon || true'

[Install]
WantedBy=multi-user.target
AAEOF
systemctl enable win11-browser-aa.service

# 4d) LIVE SESSION ONLY: no auto-lock / no screen blanking while installing.
#     Test showed the live session locking itself after ~40 min idle, asking for a password nobody knows.
#     Done by a boot-time unit that only runs on the live ISO (ConditionKernelCommandLine=boot=casper) and writes
#     files into the RAM overlay; Calamares copies from the squashfs, so the installed system keeps normal locking.
cat > /usr/libexec/win11-live-tweaks <<'LTEOF'
#!/bin/sh
mkdir -p /etc/xdg
printf '[Daemon]\nAutolock=false\nLockOnResume=false\n' > /etc/xdg/kscreenlockerrc
exit 0
LTEOF
chmod 755 /usr/libexec/win11-live-tweaks
cat > /etc/systemd/system/win11-live-tweaks.service <<'LTEOF'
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
LTEOF
systemctl enable win11-live-tweaks.service
# stop powerdevil from blanking the screen in the live session only
cat > /etc/xdg/autostart/win11-live-tweaks.desktop <<'LTEOF'
[Desktop Entry]
Type=Application
Name=Win11 live session tweaks
Exec=sh -c "grep -q boot=casper /proc/cmdline && systemctl --user stop plasma-powerdevil.service"
OnlyShowIn=KDE;
NoDisplay=true
X-KDE-autostart-phase=2
LTEOF

# 4e) The installer's log-copy step (calamares-logs-helper, set -e) aborted the WHOLE install when any log file
#     was missing ("External command finished with errors" at 36/38). Logs are optional: never fail the install.
cat > $C/modules/shellprocess_logs.conf <<'LGEOF'
---
dontChroot: true
timeout: 120
script:
    - "calamares-logs-helper ${ROOT} || true"
LGEOF

# 5) VMware guest tools: screen resize, clipboard, drag and drop
apt-get update -qq
apt-get install -y --no-install-recommends rsync open-vm-tools open-vm-tools-desktop

# keep the stub resolver symlink and a clean image
rm -f /etc/resolv.conf && ln -s ../run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*
: > /etc/machine-id
echo STAGE_G_DONE
