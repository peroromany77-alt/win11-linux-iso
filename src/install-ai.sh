#!/usr/bin/env bash
# يضيف المساعد الذكي (Claude) لنظام Win11 Linux اللي متثبّت عندك (بدون ISO جديد).
# التشغيل:  sudo bash install-ai.sh   (محتاج إنترنت، والملف win11-ai جنب السكريبت)
set -euo pipefail
[ "$EUID" -eq 0 ] || { echo "شغّله بـ sudo"; exit 1; }
HERE="$(cd "$(dirname "$0")" && pwd)"
apt-get update -qq
apt-get install -y --no-install-recommends python3-pyqt5
install -m 755 "$HERE/win11-ai" /usr/local/bin/win11-ai
ln -sf win11-ai /usr/local/bin/ask
cat > /usr/share/applications/win11-ai.desktop <<'EOT'
[Desktop Entry]
Type=Application
Name=Claude Assistant
Name[ar]=المساعد الذكي
Comment=Ask Claude for help
Exec=win11-ai
Icon=help-browser
Terminal=false
Categories=Utility;Network;
EOT
echo "تم. افتح «Claude Assistant» من قائمة البداية، أو اكتب في الترمنال:  ask \"سؤالك\""
echo "أول مرة هيطلب مفتاح API (من console.anthropic.com)."
