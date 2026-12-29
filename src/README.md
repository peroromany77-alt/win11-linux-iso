# Win11 Linux ISO

Ubuntu 24.04 (KDE Plasma) styled like Windows 11. Boots on BIOS and UEFI.

Download the repository as ZIP (Code > Download ZIP), unzip it, and double-click `make-iso.bat`. It joins the parts into one `Win11-Linux-24.04-amd64.iso` and checks it. Then write the ISO to a USB stick with Rufus.

SHA-256: `c7509357d73a7015c23fc4557e51f5f1a576b5bd9cd593b1fd013bb89604f243`

Build scripts: `build-iso.sh` plus the `stage*.sh` files (run on Ubuntu 24.04 with `sudo bash build-iso.sh`).

## AI assistant (Claude)

The newest build scripts add a chat window ("Claude Assistant", on the taskbar) and a terminal command `ask "question"`.
It needs internet and your own Anthropic API key (console.anthropic.com), entered on first run and stored only on your computer.
It answers questions only; it never runs commands on your machine.

To add it to an already installed system: `sudo bash install-ai.sh` (needs `win11-ai` in the same folder).

## Update (v3) - fixes found by a full install test
- Installer failed with "rsync failed with error code 127" -> rsync was missing from the ISO (fixed).
- Installer aborted at the very end while copying logs (fixed, non-fatal now).
- Installer no longer needs internet (no apt-cdrom / apt update / mirror steps); the "Customize" page was removed.
- Web browser (Falkon) crashed at start because of Ubuntu 24.04's AppArmor user-namespace restriction (fixed with a narrow AppArmor profile; system-wide restriction stays ON).
- Live session no longer auto-locks or blanks the screen during a long install.
- VMware tools (open-vm-tools) included; default time zone is Africa/Cairo.
- Login: type the **login name in lower case** (e.g. `tester`) on a text console; on the graphical login screen just pick the user and type the password.

## Update (v4) - Windows apps + closer Windows 11 look
- **Run Windows programs (.exe / .msi)**: Wine 9 (64-bit and 32-bit) is built in. Open an .exe from the file manager (a "Execute" prompt appears; choose Execute). The first launch after install prepares a Wine profile automatically in the background (about a minute on a real PC).
  Limits: games with anti-cheat, kernel drivers, and some DRM/protected installers do not work under Wine.
- **Look**: Windows 11 style Start menu (Menu11, centered, search, Pinned / Recommended), Inter font, Windows-like cursor, stacked time/date clock, Recycle Bin and This PC icons on the desktop, rounded blurred windows.
- Tested in an emulator (offline): full install, login with the password you set, Start menu, Falkon, 32-bit and 64-bit .exe via double-click / Execute, Wine profile auto-creation. Not tested on real VMware, real Wi-Fi, or Secure Boot.
- The ISO is now about 2 GB (22 parts). Use **Download ZIP** (not `git clone`).

## Update (v5) - Android-style music card
- A media card in the system tray (click the play icon next to the clock while music/video is playing): rounded card, cover art, title and artist, seek bar, previous / play-pause / next. It works with any player that supports MPRIS (VLC, Elisa, many browsers' media keys).
- A small "Now playing" notification appears when the track changes.
- Music player (Elisa) and VLC are included. VLC no longer shows the first-run privacy prompt.
- Installer now shows Win11 Linux branding (welcome image and slides) instead of Kubuntu; disk label is `win11_linux`.
- `file` command added (fixes `xdg-open` on .exe from some terminals).
- The ISO is about 2.1 GB (23 parts). Use **Download ZIP** (not `git clone`).

## Update (v7) - Windows commands and fixes
- Windows commands are translated to their Linux form in Command Prompt and PowerShell (see below).
- The password window (Run as administrator, Windows Update) now has time to start on slow PCs and virtual machines.
- Login screen: pressing Esc no longer stops you from typing the password.
- Windows programs (.exe, `reg`) are not run as administrator.

## Update (v6) - big desktop update
- **Keyboard**: after installing, English and Arabic are both set up. Switch with **Alt+Shift** or **Win+Space** (also on the lock screen).
- **File Explorer** replaces Dolphin (tabs, address bar, search, This PC, Recycle Bin, Run as administrator). Win+E.
- **Task Manager** in the Windows 11 style (processes, performance, startup apps, users, services). Ctrl+Shift+Esc.
- **Command Prompt** and **PowerShell 7** instead of the Linux terminal. Command Prompt understands common Windows commands; anything else is passed to Linux.
- **Run as administrator** (asks for your password; in the live session leave it empty).
- **Snap layouts** (Win+Z) and snap assist. **Virtual desktops**: Win+Ctrl+D new, Win+Ctrl+F4 close, Win+Tab overview.
- **Dynamic Island** at the top of the screen: now playing, charging, low battery, network, USB, keyboard language.
- **Windows Update** window: check / install updates, automatic security updates switch, driver check, and "Ask Claude" (needs your own API key; Claude only explains and advises, you press the buttons).
- Installer restyled to look closer to Windows Setup (white and blue). It is still the Calamares installer, not Microsoft's.
- New boot logo, more animations, security updates applied, old kernel removed.
- The ISO is about 2.2 GB (25 parts). Use **Download ZIP** (not `git clone`).

Tested in an emulator (UEFI Secure Boot, NVMe disk): live boot, full install, login, Arabic typing, the new apps and shortcuts. **Not** tested: real hardware, VMware, Win+Ctrl+F4, downloading updates or drivers, the "Ask Claude" button, printing, and the Command Prompt delete commands (`del`, `rd`) including their protection of system folders.

Real hardware: most PCs should work. Try the live USB first (nothing is written to the disk), check Wi-Fi, sound and graphics, and back up your files before installing.

## Windows commands (translation layer)
Command Prompt and PowerShell translate many Windows commands to their Linux form (`netsh`, `winget`, `sfc`, `chkdsk`, `net`, `netstat`, `robocopy`, ...). In Command Prompt type `help` for the list, or `tolinux <command>` to see the Linux form without running it. `format` and `diskpart` only list disks.

The current ISO (v7) includes it. On a system installed from v6, download `update-commands.sh`, run `bash update-commands.sh` and restart.

## Windows inside Win11 Linux (virtual machine)
The Windows kernel cannot be merged into Linux, and Windows is not included here. `setup-windows-vm.sh` creates a Windows virtual machine from **your own** Windows ISO (download it from Microsoft; you need your own license).

1. In VMware, shut down this machine, then Settings > Processors > tick **Virtualize Intel VT-x/EPT or AMD-V/RVI**. Give it at least 8 GB RAM and a disk with 50 GB or more free (64 GB+ extra is comfortable).
2. Inside Win11 Linux (installed, not live), download `setup-windows-vm.sh` and copy your Windows ISO into the system.
3. Run `bash setup-windows-vm.sh` (needs internet) and choose the ISO.
4. When "Press any key to boot from CD" appears, click the window and press a key.

The script was checked here by creating and starting the virtual machine definition in an emulator. A full Windows installation with it has **not** been tested.
