#!/usr/bin/env bash
# Runs INSIDE a separate build chroot: compile Raye Store (GPL-3.0-or-later) and run its tests.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
DEPS=$(python3 -I -c "
t=open('/root/raye/debian/control').read()
b=t.split('Build-Depends:')[1].split('Standards-Version')[0]
print(' '.join(x.split('(')[0].strip() for x in b.split(',') if x.strip() and not x.strip().startswith('debhelper')))
" 2>/dev/null) || DEPS=""
[ -n "$DEPS" ] || { apt-get install -y -qq --no-install-recommends python3; exec bash "$0"; }
apt-get install -y -qq --no-install-recommends build-essential ca-certificates file $DEPS
cd /root/raye
cmake -S . -B /root/raye-build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=ON
cmake --build /root/raye-build
rm -rf /root/raye-stage; DESTDIR=/root/raye-stage cmake --install /root/raye-build >/dev/null
echo BUILD_OK
cd /root/raye-build && CTEST_NO_TESTS_ACTION=error QT_QPA_PLATFORM=offscreen ctest --output-on-failure -j4 || echo TESTS_HAD_FAILURES
echo RAYE_DONE
