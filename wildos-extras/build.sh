#!/bin/bash
# Builds win11-extras_<version>_all.deb: our Claude assistant and Windows
# commands, made to be installed on top of Wild OS.
#   bash wildos-extras/build.sh [output folder]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
src=$here/..
out=${1:-$here}
version=1.0
tree=$(mktemp -d)
trap 'rm -rf "${tree:?}"' EXIT

install -Dm755 "$src/win11-ai" "$tree/usr/bin/win11-ai"
ln -s win11-ai "$tree/usr/bin/ask"
install -Dm755 "$src/apps/win11-cmd" "$tree/usr/libexec/win11-cmd"
install -Dm755 "$src/apps/win11-terminal" "$tree/usr/libexec/win11-terminal"
install -Dm755 "$src/apps/win11-runas" "$tree/usr/libexec/win11-runas"
install -Dm644 "$src/apps/win11translate.py" "$tree/usr/share/win11/win11translate.py"
ln -s ../libexec/win11-cmd "$tree/usr/bin/cmd"

mkdir -p "$tree/usr/share/applications" "$tree/DEBIAN"
cat > "$tree/usr/share/applications/win11-ai.desktop" <<'EOT'
[Desktop Entry]
Type=Application
Name=Claude Assistant
Name[ar]=مساعد Claude
Comment=Ask Claude for help
Exec=win11-ai
Icon=help-browser
Terminal=false
Categories=Utility;Network;
EOT
cat > "$tree/usr/share/applications/win11-cmd.desktop" <<'EOT'
[Desktop Entry]
Type=Application
Name=Command Prompt
Name[ar]=موجه الأوامر
Comment=Use Windows commands (dir, ipconfig, winget...)
Exec=/usr/libexec/win11-terminal cmd
Icon=utilities-terminal
Terminal=false
Categories=System;TerminalEmulator;
EOT
cat > "$tree/DEBIAN/control" <<EOT
Package: win11-extras
Version: $version
Architecture: all
Maintainer: peroromany77-alt <noreply@github.com>
Depends: python3, python3-pyqt5
Section: utils
Priority: optional
Description: Claude assistant and Windows commands
 A Claude chat window and the "ask" command (needs your own Anthropic API
 key), and a Command Prompt that understands Windows commands.
EOT
# dpkg wants ordinary permissions on folders whatever the builder's umask is.
find "$tree" -type d -exec chmod 755 {} +
chmod 644 "$tree"/usr/share/applications/*.desktop "$tree/DEBIAN/control"
dpkg-deb --root-owner-group --build "$tree" "$out/win11-extras_${version}_all.deb"
