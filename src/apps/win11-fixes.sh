#!/bin/sh
# Small system fixes, used when the image is built and by update-commands.sh. Safe to run twice.
set -e

# 1) The password window agent (Run as administrator, Windows Update) is only given 5 seconds to
#    start; on a slow PC or virtual machine it then fails again and again.
install -d /etc/systemd/user/plasma-polkit-agent.service.d
printf '[Service]\nTimeoutStartSec=90\n' > /etc/systemd/user/plasma-polkit-agent.service.d/10-win11-timeout.conf

# 2) Login screen: Escape moved the cursor out of the password box, so typing did nothing.
f=/usr/share/sddm/themes/Win11OS-dark/Login.qml
[ ! -f "$f" ] || sed -i 's/mainStack\.currentItem\.forceActiveFocus();/passwordBox.text = "";/' "$f"
