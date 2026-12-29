#!/bin/sh
# Runs inside the chroot after stage3: Raye Linux's updater, store and apps,
# from its signed repository. Set RAYE_MIRROR=file:///path to build from a copy
# of the repository (the signature is checked the same way).
set -e
S=${S:-/root/s3}
export DEBIAN_FRONTEND=noninteractive
KEYRING_DEB=$(ls $S/raye/raye-archive-keyring_*.deb | tail -1)
install -m 644 $S/system/raye/win11-raye.pref /etc/apt/preferences.d/win11-raye

# files of a store built from source would otherwise stay behind the package
if [ -f $S/raye/built-files ]; then
  while read -r f; do
    [ -f "$f" ] && ! dpkg -S "$f" >/dev/null 2>&1 && rm -f -- "$f"
  done < $S/raye/built-files
fi

dpkg -i "$KEYRING_DEB"
[ -z "$RAYE_MIRROR" ] || printf '%s/\tpriority:1\n' "${RAYE_MIRROR%/}" > /etc/apt/mirrors/raye.list

# no passwordless installs
install -D -m 644 $S/system/raye/40-win11-raye-store.rules /etc/polkit-1/rules.d/40-win11-raye-store.rules

# hide store entries that could not install here, also after store updates
install -m 755 $S/system/raye/win11-store-filter /usr/libexec/win11-store-filter
install -m 644 $S/system/raye/99win11-store-filter /etc/apt/apt.conf.d/99win11-store-filter

apt-get update -q
apt-get install -y -q --no-install-recommends -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold \
  raye-archive-keyring raye-update raye-store raye-taskmanager raye-clock raye-calendar
# put the real mirror list back, exactly as the keyring package ships it
dpkg-deb --fsys-tarfile "$KEYRING_DEB" | tar -xO ./etc/apt/mirrors/raye.list > /etc/apt/mirrors/raye.list


# Raye's Task Manager replaces ours: same menu entry, same Ctrl+Shift+Esc
printf '#!/bin/sh\nexec /usr/bin/raye-taskmanager "$@"\n' > /usr/bin/win11-taskmgr
chmod 755 /usr/bin/win11-taskmgr
for f in /usr/share/applications/win11-taskmgr.desktop /usr/share/kglobalaccel/win11-taskmgr.desktop; do
  sed -i 's/^Exec=win11-taskmgr$/Exec=raye-taskmanager/; s/^StartupWMClass=Task Manager$/StartupWMClass=raye-taskmanager/' $f
done
# entries that would show twice, or configure a style this system does not use
mkdir -p /usr/local/share/applications
for n in org.raye.taskmanager rayestyleconfig kcm_rayedecoration; do
  [ -f /usr/share/applications/$n.desktop ] || continue
  sed '/^NoDisplay=/d; s/^\[Desktop Entry\]$/[Desktop Entry]\nNoDisplay=true/' /usr/share/applications/$n.desktop \
    > /usr/local/share/applications/$n.desktop
done

# the store's one-time move of Flatpak apps and its Steam drive helper stay off
systemctl mask raye-store-migrate.service >/dev/null 2>&1
for f in /etc/xdg/autostart/raye-store-migration-note.desktop /etc/xdg/autostart/raye-store-steam-drives.desktop; do
  grep -q '^Hidden=true' $f || sed -i '0,/^\[Desktop Entry\]$/s//[Desktop Entry]\nHidden=true/' $f
done
# a live session must not download updates into memory
for u in raye-update.service raye-update-restart.service raye-update-catch-up.service; do
  mkdir -p /etc/systemd/system/$u.d
  printf '[Unit]\nConditionKernelCommandLine=!boot=casper\n' > /etc/systemd/system/$u.d/10-win11-live.conf
done
systemctl enable raye-update.timer raye-update-restart.timer raye-store-catalog.timer >/dev/null 2>&1
apt-get clean
