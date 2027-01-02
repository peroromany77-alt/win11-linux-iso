#!/bin/sh
# Puts this version of Win11 Linux on the system. The win11-system package runs it after
# every update, so each step must be safe to run again.
S=${S:-/usr/share/win11-system}
LOG=/var/log/win11-update.log
first=
[ -e /var/lib/win11/applied ] || first=1
mkdir -p /var/lib/win11
failed=0

# step "what it is" command...  - a failed step is written down and the others still run
step() {
    what=$1; shift
    if "$@" >> "$LOG" 2>&1; then :; else
        echo "FAILED: $what" | tee -a "$LOG" >&2
        failed=$((failed + 1))
    fi
}
echo "== $(date -Is) apply $(cat $S/VERSION 2>/dev/null)" >> "$LOG"

# our boot splash stays
boot_splash() {
    splash=$(cat /var/lib/win11/splash 2>/dev/null)
    [ -f "$splash" ] || splash=/usr/share/plymouth/themes/bgrt/bgrt.plymouth
    [ ! -f "$splash" ] || update-alternatives --set default.plymouth "$splash"
    update-initramfs -u -k all
}

# the theme's own defaults become the system's (first time only)
theme_defaults() {
    for f in kdeglobals kwinrc kwinrulesrc plasmarc kcminputrc plasmaparc; do
        [ ! -f /etc/xdg/$f.dpkg-dist ] || mv /etc/xdg/$f.dpkg-dist /etc/xdg/$f
    done
    grep -q '^\[Desktops\]' /etc/xdg/kwinrc || printf '\n[Desktops]\nNumber=2\nRows=1\n' >> /etc/xdg/kwinrc
}

# Raye assumes Wayland for the sign-in screen; this system runs X11
x11_sign_in() {
    [ -f /etc/sddm.conf.d/sddm-raye.conf ] || return 0
    dpkg-divert --quiet --local --rename --divert /var/lib/win11/sddm-raye.conf --add /etc/sddm.conf.d/sddm-raye.conf
}

# Raye's window animations and Alt+Tab, for the X11 window manager
x11_effects() {
    for k in effects/raye_maximize effects/raye_popups effects/raye_windows tabbox/raye; do
        [ -d /usr/share/kwin-wayland/$k ] || continue
        mkdir -p /usr/share/kwin-x11/${k%/*}
        rm -rf /usr/share/kwin-x11/$k
        cp -r /usr/share/kwin-wayland/$k /usr/share/kwin-x11/$k
    done
}

# no holiday hat on the Start button
no_hat() {
    f=/usr/share/plasma/plasmoids/org.raye.start/contents/ui/christmasdates.js
    [ ! -f $f ] || sed -i 's/^const first = .*/const first = 0/; s/^const last = .*/const last = 0/' $f
}

taskbar() {
    for p in org.win11.widgets org.win11.inputbuttons org.win11.batterytext; do
        rm -rf /usr/share/plasma/plasmoids/$p
        cp -r $S/system/plasmoids/$p /usr/share/plasma/plasmoids/$p
    done
    chmod -R a+rX /usr/share/plasma/plasmoids
    for L in /usr/share/plasma/look-and-feel/com.github.yeyushengfan258.Win11OS-*/contents/layouts \
             /usr/share/plasma/look-and-feel/org.raye.night.desktop/contents/layouts \
             /usr/share/plasma/look-and-feel/org.raye.day.desktop/contents/layouts; do
        case $L in *\**) continue ;; esac
        install -D -m 644 $S/system/raye2/layout.js $L/org.kde.plasma.desktop-layout.js
    done
    install -D -m 644 $S/system/raye2/rayeshellrc /etc/skel/.config/rayeshellrc
    # a new account starts with all of this: the once-per-account follow-up is not for it
    mkdir -p /etc/skel/.config/win11
    echo 1 > /etc/skel/.config/win11/update-level
    printf '[Desktop Entry]\nType=Application\nName=Raye tray defaults\nHidden=true\n' > /etc/xdg/autostart/raye-tray-defaults.desktop
}

windows_programs() {
    install -m 755 $S/system/games/win11-dxvk /usr/libexec/win11-dxvk
    install -m 755 $S/system/games/win11-gaming /usr/bin/win11-gaming
    install -m 644 $S/system/games/win11-gaming.desktop /usr/share/applications/win11-gaming.desktop
    install -m 755 $S/apps/win11-run-exe /usr/libexec/win11-run-exe
    install -m 644 $S/apps/win11-windows-programs.desktop /usr/share/applications/win11-windows-programs.desktop
}

keyboard() {
    install -m 755 $S/apps/win11-touchkeyboard /usr/bin/win11-touchkeyboard
    install -m 644 $S/apps/win11-touchkeyboard.desktop /usr/share/applications/win11-touchkeyboard.desktop
}

edge() {
    S=$S sh $S/system/edge/install-edge-support.sh || return 1
    # Edge is already here: the "not installed yet" entry must not cover it
    if [ -x /usr/bin/microsoft-edge-stable ]; then rm -f /usr/local/share/applications/microsoft-edge.desktop; fi
}

# tty1 back from the boot splash before the sign-in screen starts (black screen otherwise)
sign_in_screen() {
    install -m755 $S/system/raye3/win11-release-console /usr/libexec/win11-release-console
    mkdir -p /etc/systemd/system/sddm.service.d
    printf '[Service]\nExecStartPre=-/usr/libexec/win11-release-console\n' > /etc/systemd/system/sddm.service.d/10-win11-release-console.conf
}

# weak graphics: start the window manager without effects instead of looping on a black screen
weak_graphics() {
    install -m755 $S/system/kwin/win11-kwin-fallback /usr/libexec/win11-kwin-fallback
    install -D -m644 $S/system/kwin/10-win11-gl-fallback.conf /etc/systemd/user/plasma-kwin_x11.service.d/10-win11-gl-fallback.conf
}

report_and_migration() {
    install -m 755 $S/apps/win11-report /usr/bin/win11-report
    install -m 644 $S/apps/win11-report.desktop /usr/share/applications/win11-report.desktop
    install -m 755 $S/apps/win11-user-migrate /usr/libexec/win11-user-migrate
    install -m 644 $S/apps/win11-user-migrate.desktop /etc/xdg/autostart/win11-user-migrate.desktop
}

# Windows Update (Raye Update) leaves out anything that is not from Ubuntu or Raye:
# teach it that this system's own channel is a system update too
own_updates() {
    f=/usr/libexec/raye-update
    [ -f $f ] || return 0
    grep -q '"Win11Linux"' $f ||
        sed -i 's/in ("Ubuntu", "Raye") for o in origins)/in ("Ubuntu", "Raye", "Win11Linux") for o in origins)/' $f
    grep -q '"Win11Linux"' $f
}

if [ -n "$first" ]; then
    step "theme defaults" theme_defaults
    step "boot splash" boot_splash
fi
step "updates in Windows Update" own_updates
step "X11 sign-in screen" x11_sign_in
step "window effects" x11_effects
step "Start button" no_hat
[ ! -x /usr/libexec/raye-accent ] || step "blue accent" python3 $S/system/raye3/blue-theme.py
step "taskbar" taskbar
step "Windows programs" windows_programs
step "touch keyboard" keyboard
step "Microsoft Edge" edge
step "sign-in screen" sign_in_screen
step "weak graphics fallback" weak_graphics
step "report tool" report_and_migration
# Raye Linux moves to its kernel by itself; here it stays the user's choice
step "kernel choice" systemctl mask raye-update-kernel-switch.service
[ ! -d /usr/share/applications ] || update-desktop-database -q /usr/share/applications 2>/dev/null

[ $failed -ne 0 ] || touch /var/lib/win11/applied
cp $S/VERSION /var/lib/win11/version 2>/dev/null
echo "== done, $failed failed step(s)" >> "$LOG"
exit 0
