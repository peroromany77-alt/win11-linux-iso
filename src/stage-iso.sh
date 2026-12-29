#!/usr/bin/env bash
# Host-side: turn the prepared chroot into a hybrid BIOS + UEFI (Secure-Boot chain) live ISO.
set -euo pipefail
W=${W:-/home/claude/os26}
CH=$W/root
ISO=$W/iso
OUT=${OUT:-$W/Win11-Linux-26.04-amd64.iso}
LABEL="WIN11_LINUX"

[ -n "${KEEP_SQUASH:-}" ] || rm -rf "$ISO"
rm -rf "$W/efi.img" "$ISO/boot" "$ISO/EFI" "$ISO/md5sum.txt"
mkdir -p "$ISO"/{casper,.disk,boot/grub/i386-pc,boot/grub/fonts}

if [ -z "${KEEP_SQUASH:-}" ]; then
echo "== kernel + initrd"
cp -L "$CH/boot/vmlinuz"   "$ISO/casper/vmlinuz"
cp -L "$CH/boot/initrd.img" "$ISO/casper/initrd"

echo "== manifest"
chroot "$CH" dpkg-query -W --showformat='${Package} ${Version}\n' > "$ISO/casper/filesystem.manifest"
du -sx --block-size=1 "$CH" | cut -f1 > "$ISO/casper/filesystem.size"

echo "== squashfs (zstd: much faster to boot and install than xz) - this is the slow part"
mksquashfs "$CH" "$ISO/casper/filesystem.squashfs" -comp zstd -Xcompression-level 19 -b 1M -noappend -no-progress \
  -wildcards -e 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*' 'var/cache/apt/archives/*.deb' 'root/.bash_history' 'root/*.sh'

fi
echo "== disk info"
echo "Win11 Linux 26.04 LTS amd64 (release $(date +%Y%m%d))" > "$ISO/.disk/info"
echo "full_cd/single" > "$ISO/.disk/cd_type"

echo "== grub config"
cat > "$ISO/boot/grub/grub.cfg" <<'EOF'
set default=0
set timeout=8
search --no-floppy --set=root --file /.disk/info
# Signed GRUB (Secure Boot) may not load extra modules: keep UEFI plain, like Ubuntu's own disc
if [ "$grub_platform" = "pc" ]; then
    insmod all_video
    insmod gfxterm
    if loadfont /boot/grub/fonts/unicode.pf2; then
        set gfxmode=auto
        terminal_output gfxterm
    fi
fi
set menu_color_normal=white/black
set menu_color_highlight=black/light-gray

menuentry "Win11 Linux - Try or install" {
    set gfxpayload=keep
    linux /casper/vmlinuz boot=casper quiet splash ---
    initrd /casper/initrd
}
menuentry "Win11 Linux - Safe graphics (nomodeset)" {
    set gfxpayload=keep
    linux /casper/vmlinuz boot=casper nomodeset ---
    initrd /casper/initrd
}
EOF
cp /usr/share/grub/unicode.pf2 "$ISO/boot/grub/fonts/"

echo "== BIOS boot image"
cp /usr/lib/grub/i386-pc/*.mod /usr/lib/grub/i386-pc/*.lst "$ISO/boot/grub/i386-pc/" 2>/dev/null || true
grub-mkimage -O i386-pc-eltorito -p /boot/grub -o "$ISO/boot/grub/i386-pc/eltorito.img" \
  biosdisk iso9660 normal configfile linux search search_fs_file search_fs_uuid search_label \
  ls cat echo test all_video gfxterm font gettext part_gpt part_msdos

echo "== UEFI boot image (shim + signed grub)"
truncate -s 12M "$W/efi.img"
mkfs.vfat -n WIN11EFI "$W/efi.img" >/dev/null
cat > "$W/grub-efi.cfg" <<'EOF'
search --no-floppy --set=root --file /.disk/info
set prefix=($root)/boot/grub
configfile $prefix/grub.cfg
EOF
# signed GRUB (prefix = (cd0)/EFI/ubuntu) reads its config from the ISO9660 filesystem itself
mkdir -p "$ISO/EFI/ubuntu" "$ISO/EFI/boot"
cp "$W/grub-efi.cfg" "$ISO/EFI/ubuntu/grub.cfg"
cp "$W/grub-efi.cfg" "$ISO/EFI/boot/grub.cfg"
mmd   -i "$W/efi.img" ::/EFI ::/EFI/boot ::/EFI/ubuntu ::/boot ::/boot/grub
mcopy -i "$W/efi.img" "$CH/usr/lib/shim/shimx64.efi.signed.latest"            ::/EFI/boot/BOOTX64.EFI
mcopy -i "$W/efi.img" "$CH/usr/lib/shim/mmx64.efi"                            ::/EFI/boot/mmx64.efi
mcopy -i "$W/efi.img" "$CH/usr/lib/grub/x86_64-efi-signed/grubx64.efi.signed" ::/EFI/boot/grubx64.efi
# signed GRUB looks for its config relative to its own prefix; provide it in every place it may look
mcopy -i "$W/efi.img" "$W/grub-efi.cfg" ::/EFI/boot/grub.cfg
mcopy -i "$W/efi.img" "$W/grub-efi.cfg" ::/EFI/ubuntu/grub.cfg
mcopy -i "$W/efi.img" "$W/grub-efi.cfg" ::/boot/grub/grub.cfg

echo "== md5sum.txt (used by casper-md5check)"
( cd "$ISO" && find . -type f ! -name md5sum.txt ! -name boot.catalog -print0 | sort -z | xargs -0 md5sum > md5sum.txt )

echo "== xorriso"
xorriso -as mkisofs -r -V "$LABEL" -o "$OUT" -J -joliet-long -iso-level 3 \
  --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img \
  -partition_offset 16 \
  --mbr-force-bootable \
  -append_partition 2 0xef "$W/efi.img" \
  -appended_part_as_gpt \
  -iso_mbr_part_type a2a0d0ebe5b9334487c068b6b72699c7 \
  -c boot.catalog \
  -b boot/grub/i386-pc/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
  -eltorito-alt-boot -e '--interval:appended_partition_2:all::' -no-emul-boot \
  "$ISO"

( cd "$(dirname "$OUT")" && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256" )
ls -lh "$OUT"
echo ISO_DONE
