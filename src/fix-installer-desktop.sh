# installer shortcut: our icon and name (runs inside the chroot)
F=/usr/share/applications/kubuntu-calamares.desktop
sed -i -E '/^GenericName(\[[^]]*\])?=/d; /^Comment(\[[^]]*\])?=/d; s/^Icon=.*/Icon=win11-start/; s/^\[Desktop Entry\]$/[Desktop Entry]\nGenericName=Install Win11 Linux\nComment=Install Win11 Linux on this computer/' $F
