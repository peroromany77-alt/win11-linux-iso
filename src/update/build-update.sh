#!/bin/bash
# build-update.sh: pack the current sources as a new version of the update channel.
#   1. raise the number in VERSION   2. run this   3. publish the folder it fills ($OUT)
# The signing key stays in $KEYS and never goes into a repository.
set -euo pipefail
U=$(cd "$(dirname "$0")" && pwd)
SRC=$U/..
OUT=${OUT:-$SRC/../updates-out}
KEYS=${KEYS:-$SRC/../keys}
export KEYS_ABS=$(cd "$KEYS" && pwd)
V=$(cat "$U/VERSION")
W=$(mktemp -d)    # left in /tmp: a few kilobytes
mkdir -p "$OUT"
gpg --homedir "$KEYS" --batch --list-secret-keys >/dev/null
KEYID=$(gpg --homedir "$KEYS" --batch --list-secret-keys --with-colons | awk -F: '/^fpr/{print $10; exit}')
gpg --homedir "$KEYS" --batch --export "$KEYID" > "$W/key.gpg"

# ---- win11-system
P=$W/sys
S=$P/usr/share/win11-system
mkdir -p "$P/DEBIAN" "$S/apps" "$P/usr/share/keyrings" "$P/etc/apt/sources.list.d" "$P/etc/apt/preferences.d"
tar -C "$SRC" --exclude=__pycache__ -cf - system | tar -C "$S" -xf -
for f in win11-run-exe win11-touchkeyboard win11-touchkeyboard.desktop win11-report win11-report.desktop \
         win11-user-migrate win11-user-migrate.desktop \
         win11-windows-programs.desktop; do cp "$SRC/apps/$f" "$S/apps/$f"; done
cp "$U/apply.sh" "$U/VERSION" "$S/"
cp "$W/key.gpg" "$P/usr/share/keyrings/win11-updates.gpg"
cp "$U/win11-updates.sources" "$P/etc/apt/sources.list.d/win11-updates.sources"
cp "$SRC/system/raye/win11-raye.pref" "$P/etc/apt/preferences.d/win11-raye"
cat > "$P/DEBIAN/control" <<CONTROL
Package: win11-system
Version: $V
Architecture: amd64
Maintainer: Win11 Linux <updates@win11-linux.invalid>
Section: metapackages
Priority: optional
Depends: raye-archive-keyring, raye-shell, raye-settings, raye-theme, raye-icon-theme, raye-first-run,
 plasma-desktop (>= 4:6.6.7-0ubuntu0.1+raye8), plasma-desktop-data, plasma-workspace (>= 4:6.6.7-0ubuntu0.1+raye9),
 dxvk, dxvk-wine64, libvkd3d1, gamescope, steam-devices, vulkan-tools, cabextract, lutris, libxtst6,
 x11-xkb-utils, mesa-vulkan-drivers, libvulkan1, librsvg2-common, win11-gl32,
 raye-community, raye-account, raye-kernel, kwalletmanager, python3-pyqt5, pciutils, curl, gpg,
 libbatterycontrol6 (>= 4:6.6.7-0ubuntu0.1+raye9),
 libkfontinst6 (>= 4:6.6.7-0ubuntu0.1+raye9),
 libkfontinstui6 (>= 4:6.6.7-0ubuntu0.1+raye9),
 libklookandfeel6 (>= 4:6.6.7-0ubuntu0.1+raye9),
 libkmpris6 (>= 4:6.6.7-0ubuntu0.1+raye9),
 libkworkspace6-6 (>= 4:6.6.7-0ubuntu0.1+raye9),
 libtaskmanager6 (>= 4:6.6.7-0ubuntu0.1+raye9),
 libnotificationmanager1 (>= 4:6.6.7-0ubuntu0.1+raye9)
Conflicts: falkon, onboard
Description: Win11 Linux system updates
 The Windows 11 style desktop, its tools and settings. A new version of this
 package is how changes reach computers that are already installed.
CONTROL
# /etc files are deliberately not marked as configuration files: a new version replaces them
cat > "$P/DEBIAN/postinst" <<'POSTINST'
#!/bin/sh
set -e
case "$1" in
    configure|triggered) sh /usr/share/win11-system/apply.sh ;;
esac
POSTINST
# a Raye update of the theme or taskbar puts its own files back: apply ours again afterwards
printf 'interest-noawait /usr/share/plasma/look-and-feel\ninterest-noawait /usr/share/plasma/desktoptheme/raye\ninterest-noawait /usr/share/plasma/plasmoids/org.raye.start\ninterest-noawait /usr/libexec/raye-update\n' > "$P/DEBIAN/triggers"
chmod -R u=rwX,go=rX "$P"; chmod 755 "$P/DEBIAN/postinst"
dpkg-deb --root-owner-group -Zxz --build "$P" "$OUT/win11-system_${V}_amd64.deb" >/dev/null

# ---- win11-gl32: the 32-bit graphics libraries 32-bit Windows games need
G=$W/gl32
mkdir -p "$G/DEBIAN" "$G/usr/share/doc/win11-gl32"
echo "32-bit graphics libraries for Windows programs (a dependency package)." > "$G/usr/share/doc/win11-gl32/README"
cat > "$G/DEBIAN/control" <<CONTROL
Package: win11-gl32
Version: 1
Architecture: i386
Multi-Arch: foreign
Maintainer: Win11 Linux <updates@win11-linux.invalid>
Section: metapackages
Priority: optional
Depends: libgl1-mesa-dri, mesa-vulkan-drivers, libvulkan1
Description: 32-bit graphics libraries for Windows games
CONTROL
chmod -R u=rwX,go=rX "$G"
[ -f "$OUT/win11-gl32_1_i386.deb" ] || dpkg-deb --root-owner-group -Zxz --build "$G" "$OUT/win11-gl32_1_i386.deb" >/dev/null

# ---- index and sign (older package versions stay in the channel)
(
    cd "$OUT"
    apt-ftparchive packages . > ../Packages.tmp && mv ../Packages.tmp Packages
    gzip -9nc Packages > Packages.gz
    apt-ftparchive -o APT::FTPArchive::Release::Origin=Win11Linux -o APT::FTPArchive::Release::Label=Win11Linux \
        -o APT::FTPArchive::Release::Acquire-By-Hash=yes release . > ../Release.tmp && mv ../Release.tmp Release
    # older copies stay, so a server cache that is a few minutes behind still finds its files
    for h in SHA256:sha256sum SHA512:sha512sum; do
        mkdir -p "by-hash/${h%:*}"
        for f in Packages Packages.gz; do cp "$f" "by-hash/${h%:*}/$(${h#*:} "$f" | cut -d' ' -f1)"; done
    done
    gpg --homedir "$KEYS_ABS" --batch --yes --local-user "$KEYID" --clearsign -o InRelease Release
    gpg --homedir "$KEYS_ABS" --batch --yes --local-user "$KEYID" -abs -o Release.gpg Release
)
# ---- the one-time script for computers installed from an older ISO
python3 - "$U/install-updates.sh.in" "$W/key.gpg" "$SRC/system/raye/win11-raye.pref" "$OUT/install-updates.sh" <<'PY'
import base64, sys
tpl, key, pref, out = sys.argv[1:]
text = open(tpl).read()
text = text.replace("@KEY@", base64.encodebytes(open(key, "rb").read()).decode().strip())
text = text.replace("@PREF@", open(pref).read().rstrip("\n"))
open(out, "w").write(text)
PY
cp "$U/README-updates.md" "$OUT/README.md"
echo "built version $V in $OUT"
