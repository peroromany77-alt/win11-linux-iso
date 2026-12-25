#!/usr/bin/env bash
# Runs INSIDE the chroot: fix DNS. NetworkManager is configured to hand DNS to systemd-resolved,
# which was not installed, and /etc/resolv.conf was a leftover copy from the build host.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y --no-install-recommends systemd-resolved upower
systemctl enable systemd-resolved >/dev/null 2>&1 || true

# resolv.conf must point at the local stub resolver, never at the build host's copy
rm -f /etc/resolv.conf
ln -s ../run/systemd/resolve/stub-resolv.conf /etc/resolv.conf


# Ubuntu marks wired devices "unmanaged" unless this file is masked; without it there is no IP address.
mkdir -p /etc/NetworkManager/conf.d /etc/netplan
: > /etc/NetworkManager/conf.d/10-globally-managed-devices.conf
cat > /etc/netplan/01-network-manager-all.yaml <<'EON'
network:
  version: 2
  renderer: NetworkManager
EON
chmod 600 /etc/netplan/01-network-manager-all.yaml

apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*
: > /etc/machine-id
echo STAGE_E_DONE
