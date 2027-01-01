# run inside the system being built: S=folder holding system/
set -e
D=$S/system/edge
install -D -m 755 $D/win11-edge-install /usr/libexec/win11-edge-install
install -D -m 755 $D/win11-edge /usr/bin/win11-edge
install -D -m 644 $D/microsoft-edge.desktop /usr/local/share/applications/microsoft-edge.desktop
install -D -m 644 $D/win11-edge-install.service /etc/systemd/system/win11-edge-install.service
install -D -m 644 $D/win11-edge-install.timer /etc/systemd/system/win11-edge-install.timer
install -D -m 755 $D/90-win11-edge /etc/NetworkManager/dispatcher.d/90-win11-edge
install -D -m 644 $D/org.win11.edge.policy /usr/share/polkit-1/actions/org.win11.edge.policy
install -D -m 644 $D/win11-edge.pref /etc/apt/preferences.d/win11-edge.pref
# keep Edge's package from rewriting the repository on its own
printf 'repo_add_once="false"\nrepo_reenable_on_distupgrade="false"\n' > /etc/default/microsoft-edge
systemctl enable win11-edge-install.timer
# inside a package update apt is busy: there the package itself declares that Falkon goes
if [ -z "$DPKG_MAINTSCRIPT_PACKAGE" ] && dpkg-query -W -f='${db:Status-Status}' falkon 2>/dev/null | grep -qx installed; then
    apt-get purge -y falkon
fi
rm -f /etc/apparmor.d/usr.bin.falkon /etc/apparmor.d/win11-falkon
# default browser
for f in /usr/share/applications/kde-mimeapps.list; do
  [ -f $f ] && sed -i 's/org\.kde\.falkon\.desktop/microsoft-edge.desktop/g' $f
done
for t in text/html application/xhtml+xml x-scheme-handler/http x-scheme-handler/https; do
  sed -i "\#^$t=#d" /etc/xdg/mimeapps.list
  sed -i "/^\[Default Applications\]/a $t=microsoft-edge.desktop" /etc/xdg/mimeapps.list
done
kwriteconfig6 --file /etc/xdg/kdeglobals --group General --key BrowserApplication microsoft-edge.desktop
command -v update-desktop-database >/dev/null && update-desktop-database -q /usr/local/share/applications || true
