#!/bin/bash
# Creates a Windows virtual machine inside Win11 Linux from YOUR OWN Windows ISO.
# Usage (normal user, not sudo):  bash setup-windows-vm.sh [/path/to/Windows.iso]
# Needs: internet, virtualization enabled, 8 GB RAM or more, 50 GB free disk or more.
set -euo pipefail

NAME=windows
DIR=/var/lib/libvirt/images
die() { echo "ERROR: $*" >&2; exit 1; }
open_console() { sg libvirt -c "virt-manager --connect qemu:///system --show-domain-console $NAME"; }

[ "$(id -u)" -ne 0 ] || die "run this as your normal user, without sudo"

grep -Eq 'vmx|svm' /proc/cpuinfo || die "virtualization is off.
VMware: shut down this VM, then Settings > Processors > tick 'Virtualize Intel VT-x/EPT or AMD-V/RVI'.
Real PC: enable Intel VT-x / AMD SVM in the BIOS."

if command -v virsh >/dev/null && sudo virsh dominfo "$NAME" >/dev/null 2>&1; then
    echo "The '$NAME' virtual machine already exists, opening it."
    sudo virsh start "$NAME" 2>/dev/null || true
    open_console
    exit 0
fi

ISO="${1:-}"
if [ -z "$ISO" ] && command -v kdialog >/dev/null; then
    ISO=$(kdialog --title "Choose your Windows ISO" --getopenfilename "$HOME" "*.iso") || true
fi
[ -f "$ISO" ] || die "Windows ISO not found. Usage: bash $0 /path/to/Windows.iso"

mem_mb=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
[ "$mem_mb" -ge 7500 ] || die "not enough RAM (${mem_mb} MB). Give this machine at least 8 GB."
vm_mem=$((mem_mb / 2))
[ "$vm_mem" -gt 8192 ] && vm_mem=8192
[ "$vm_mem" -lt 4096 ] && vm_mem=4096
cpus=$(nproc)
[ "$cpus" -gt 4 ] && cpus=4

iso_mb=$(( $(stat -c %s "$ISO") / 1048576 ))
free_mb=$(df -Pm /var/lib | awk 'NR==2 {print $4}')
[ "$free_mb" -ge $((iso_mb + 40000)) ] || die "not enough free disk (${free_mb} MB). About $(( (iso_mb + 40000) / 1024 )) GB or more is needed."

echo "Installing virtualization tools (needs internet)..."
sudo apt-get update
sudo apt-get install -y qemu-system-x86 qemu-system-gui qemu-system-modules-spice qemu-utils libvirt-daemon-system libvirt-clients \
    virtinst virt-manager ovmf swtpm swtpm-tools
[ -e /dev/kvm ] || die "/dev/kvm is missing: virtualization is not really available to this system."
sudo systemctl enable --now libvirtd
sudo usermod -aG libvirt,kvm "$USER"
sudo virsh net-autostart default
sudo virsh net-start default 2>/dev/null || true

echo "Copying the ISO (the virtual machine cannot read your home folder)..."
sudo install -m 644 "$ISO" "$DIR/windows-install.iso"

# SATA disk and e1000e network: Windows has these drivers built in.
sudo virt-install --connect qemu:///system --name "$NAME" \
    --memory "$vm_mem" --vcpus "$cpus" --cpu host-passthrough \
    --os-variant win11 --import \
    --boot uefi \
    --disk "path=$DIR/windows.qcow2,size=64,format=qcow2,bus=sata,boot.order=1" \
    --disk "path=$DIR/windows-install.iso,device=cdrom,bus=sata,boot.order=2" \
    --tpm backend.type=emulator,backend.version=2.0,model=tpm-crb \
    --network network=default,model=e1000e \
    --graphics spice --video qxl --noautoconsole

echo
echo "Done. A window will open now."
echo "If you see 'Press any key to boot from CD', click inside the window and press a key."
echo "If you missed it: menu Virtual Machine > Shut Down > Force Reset, then press a key."
open_console
