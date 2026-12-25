#!/usr/bin/env bash
# Helper: run a command inside the build chroot with proper mounts.
# usage: chroot-stage.sh <chroot> <script-file-inside-or-command...>
set -euo pipefail
CH="$1"; shift

cleanup() {
  for m in dev/pts dev proc sys run; do
    mountpoint -q "$CH/$m" && umount -lf "$CH/$m" || true
  done
}
trap cleanup EXIT

mount --bind /dev  "$CH/dev"
mount -t devpts devpts "$CH/dev/pts"
mount -t proc proc "$CH/proc"
mount -t sysfs sysfs "$CH/sys"
mount -t tmpfs tmpfs "$CH/run"

# keep services from starting inside the chroot
printf '#!/bin/sh\nexit 101\n' > "$CH/usr/sbin/policy-rc.d"
chmod +x "$CH/usr/sbin/policy-rc.d"

rm -f "$CH/etc/resolv.conf"; cp -L /etc/resolv.conf "$CH/etc/resolv.conf" 2>/dev/null || true

env -i HOME=/root TERM=xterm LANG=C.UTF-8 DEBIAN_FRONTEND=noninteractive \
    PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    chroot "$CH" "$@"

rm -f "$CH/usr/sbin/policy-rc.d"

# never ship the build host's resolv.conf: point back at systemd-resolved's stub
if [ -e "$CH/usr/lib/systemd/system/systemd-resolved.service" ]; then
  rm -f "$CH/etc/resolv.conf"
  ln -s ../run/systemd/resolve/stub-resolv.conf "$CH/etc/resolv.conf"
fi
