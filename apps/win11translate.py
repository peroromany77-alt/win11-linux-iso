"""Windows -> Linux command translation used by Command Prompt and PowerShell.

translate() only builds a list of steps; it never runs anything itself:
  ("say", text)      print a message
  ("run", argv)      run a program
  ("root", argv)     run a program as administrator (asks for permission)
  ("open", argv)     start a window
  ("confirm", text)  ask Y/N, stop if the answer is not yes
  ("package", name)  stop unless this exact package name exists
It returns None when it has no translation (Command Prompt then handles the command itself).
"""
import re
import shutil

# The same file also runs on Wild OS (the win11-extras package), which has its own apps.
WILDOS = shutil.which("wildos-settings") is not None
OS_NAME = "Wild OS" if WILDOS else "Win11 Linux"


def pick(*choices):
    """The first of these commands whose program is installed (else the last one)."""
    for argv in choices:
        if shutil.which(argv[0]):
            return list(argv)
    return list(choices[-1])


PKG = re.compile(r"^[a-z0-9]([a-z0-9.+-]*[a-z0-9+])?$")
NAME = re.compile(r"^[a-z_][a-z0-9_-]{0,30}$")
SERVICE = re.compile(r"^[A-Za-z0-9_.@][A-Za-z0-9_.@-]*$")

# Windows program names / winget ids -> Ubuntu package names
PACKAGES = {"videolan.vlc": "vlc", "git.git": "git", "gimp.gimp": "gimp", "python": "python3",
            "python.python.3": "python3", "7zip": "p7zip-full", "7zip.7zip": "p7zip-full",
            "obsproject.obsstudio": "obs-studio", "audacity.audacity": "audacity", "calc": "kcalc",
            "mspaint": "kolourpaint", "libreoffice": "libreoffice", "thedocumentfoundation.libreoffice": "libreoffice",
            "inkscape.inkscape": "inkscape", "blenderfoundation.blender": "blender"}

# name -> (what it does, Linux equivalent) for HELP and TOLINUX
SIMPLE = {"dir": "ls -l", "cd": "cd", "copy": "cp -i", "xcopy": "cp -r", "move": "mv -i", "del": "rm",
          "erase": "rm", "md": "mkdir -p", "mkdir": "mkdir -p", "rd": "rmdir   (rd /s = rm -r)",
          "rmdir": "rmdir", "ren": "mv", "rename": "mv", "type": "cat", "cls": "clear", "echo": "echo",
          "findstr": "grep", "ipconfig": "ip addr ; ip route", "ping": "ping -c 4", "tracert": "tracepath",
          "tasklist": "ps -e", "taskkill": "kill / pkill", "where": "which", "shutdown": "shutdown",
          "ver": "uname -r", "systeminfo": "hostnamectl ; free -h ; lscpu", "set": "env / export",
          "whoami": "whoami", "hostname": "hostname", "start": "xdg-open", "tree": "find",
          "pause": "read", "exit": "exit"}

# commands that exist only here (used by Command Prompt for TAB completion and HELP)
EXTRA = {
    "sfc": "Check system files (/scannow)", "chkdsk": "Disk space and file systems",
    "format": "Shows disks (does not format)", "diskpart": "Shows disks and partitions",
    "netsh": "Network: wlan / interface / advfirewall", "winget": "Install, search and update programs",
    "net": "Users and services (net user / start / stop)", "sc": "Services (sc query)",
    "netstat": "Network connections", "getmac": "Network card addresses", "arp": "Neighbours (arp -a)",
    "route": "Routing table (route print)", "nslookup": "Find the address of a site",
    "pathping": "Trace a route", "driverquery": "Loaded drivers", "wmic": "cpu, bios, logicaldisk, memorychip",
    "reg": "Registry of Windows (.exe) programs", "regedit": "Registry editor for .exe programs",
    "fc": "Compare two files", "attrib": "Read-only on/off (+r -r)", "mklink": "Make a link",
    "robocopy": "Copy folders (/e)", "powercfg": "/batteryreport", "runas": "Run as administrator",
    "timeout": "Wait (/t seconds)", "control": "Settings", "calc": "Calculator", "winver": "System version",
    "devmgmt.msc": "Devices", "msinfo32": "Computer information", "services.msc": "Services",
    "appwiz.cpl": "Programs", "ncpa.cpl": "Network settings", "snippingtool": "Screenshot",
    "logoff": "Sign out", "eventvwr": "Recent system errors", "gpupdate": "(not on Linux)",
    "gpedit.msc": "(not on Linux)", "bcdedit": "(not on Linux)", "defrag": "(not needed)",
    "takeown": "(use Run as administrator)", "icacls": "(use Run as administrator)", "cleanmgr": "Disk space",
    "rundll32": "user32.dll,LockWorkStation locks the screen",
}

DISKS = ["lsblk", "-o", "NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT,MODEL"]


def _bad(text="The syntax of the command is incorrect."):
    return [("say", text)]


def _value(args, key):
    """netsh style key=value."""
    for a in args:
        if a.lower().startswith(key + "="):
            return a[len(key) + 1:].strip('"')
    return None


def _netsh(args, wifi):
    low = [a.lower() for a in args]
    head = " ".join(low)
    if low[:3] in (["wlan", "show", "profiles"], ["wlan", "show", "profile"]):
        name = _value(args, "name") or (args[3] if len(args) > 3 and "=" not in args[3] else None)
        if not name:
            return [("run", ["nmcli", "-f", "NAME,TYPE,DEVICE", "connection", "show"])]
        secret = ["-s"] if "key=clear" in low else []
        return [("run", ["nmcli"] + secret + ["connection", "show", "id", name])]
    if low[:3] == ["wlan", "show", "networks"]:
        return [("run", ["nmcli", "device", "wifi", "list"])]
    if low[:3] == ["wlan", "show", "interfaces"] or head.startswith("interface show"):
        return [("run", ["nmcli", "device", "status"])]
    if low[:2] == ["wlan", "connect"]:
        name = _value(args, "name") or _value(args, "ssid")
        return [("run", ["nmcli", "connection", "up", "id", name])] if name else _bad("Use: netsh wlan connect name=NAME")
    if low[:2] == ["wlan", "disconnect"]:
        return [("run", ["nmcli", "device", "disconnect", d]) for d in wifi] or _bad("No Wi-Fi card was found.")
    if low[:3] in (["interface", "ip", "show"], ["int", "ip", "show"]):
        return [("run", ["nmcli", "device", "show"])]
    if low[:2] == ["winsock", "reset"] or low[:3] in (["int", "ip", "reset"], ["interface", "ip", "reset"]):
        return [("root", ["systemctl", "restart", "NetworkManager"])]
    if low[:2] == ["advfirewall", "show"]:
        return [("root", ["ufw", "status", "verbose"])]
    if low[:2] == ["advfirewall", "set"] and low[-1] in ("on", "off") and "state" in low:
        return [("root", ["ufw", "enable" if low[-1] == "on" else "disable"])]
    return _bad("Supported: netsh wlan show profiles | show networks | show interfaces | connect name=X | disconnect\n"
                "           netsh interface show interface | netsh winsock reset\n"
                "           netsh advfirewall show allprofiles | set allprofiles state on/off")


def _winget(args, has_lists):
    if not args or args[0].lower() in ("--help", "-?", "/?", "help"):
        return _bad("winget search NAME | show NAME | install NAME | uninstall NAME | list | upgrade [--all] | source update")
    verb = args[0].lower()
    words, skip = [], False
    for a in args[1:]:
        low = a.lower()
        if low in ("--source", "-s", "--version", "-v"):
            skip = True
        elif skip:
            skip = False
        elif not a.startswith("-"):
            words.append(low)
    if verb == "source" and words[:1] == ["update"]:
        return [("root", ["apt-get", "update"])]
    if verb in ("upgrade", "update"):
        if any(a.lower() in ("--all", "-r") for a in args):
            return [("root", ["sh", "-c", "apt-get update && apt-get upgrade"])]
        if not words:
            return [("run", ["apt", "list", "--upgradable"])]
    if verb == "list":
        fmt = ["dpkg-query", "-W", "-f=${Package} ${Version}\\n"]
        return [("run", fmt + (["*%s*" % words[0]] if words and PKG.match(words[0]) else []))]
    if verb not in ("search", "find", "show", "install", "add", "uninstall", "remove", "rm", "upgrade", "update"):
        return _bad("Unknown winget command: %s" % args[0])
    if not words:
        return _bad("Which program? Example: winget %s vlc" % verb)
    name = PACKAGES.get(words[0], words[0])
    if not PKG.match(name):
        return _bad("'%s' is not a valid program name." % words[0])
    if verb in ("search", "find"):
        steps = [] if has_lists else [("root", ["apt-get", "update"])]
        return steps + [("run", ["apt-cache", "search", "--", name])]
    if verb == "show":
        return [("package", name), ("run", ["apt-cache", "show", "--no-all-versions", name])]
    if verb in ("uninstall", "remove", "rm"):
        return [("package", name), ("confirm", "Remove %s" % name), ("root", ["apt-get", "remove", name])]
    extra = ["--only-upgrade"] if verb in ("upgrade", "update") else []
    if not has_lists:
        script = 'apt-get update && apt-get install "$@"'
        return [("root", ["sh", "-c", script, "winget"] + extra + [name])]
    return [("package", name), ("root", ["apt-get", "install"] + extra + [name])]


def _net(args):
    low = [a.lower() for a in args]
    if low[:1] == ["user"]:
        rest = [a for a in low[1:] if not a.startswith("/")]
        if not rest:
            return [("run", ["awk", "-F:", "$3 >= 1000 && $3 < 60000 {print $1}", "/etc/passwd"])]
        user = rest[0]
        if not NAME.match(user):
            return _bad("That is not a valid user name.")
        if "/add" in low:
            return [("root", ["useradd", "-m", "-s", "/bin/bash", user]),
                    ("say", "Now type the password for %s:" % user), ("root", ["passwd", user])]
        if "/delete" in low:
            return [("confirm", "Delete the user %s (the home folder is kept)" % user), ("root", ["userdel", user])]
        return [("run", ["id", user])]
    if low[:1] in (["start"], ["stop"]):
        if len(args) < 2:
            return [("run", ["systemctl", "list-units", "--type=service", "--state=running", "--no-pager"])]
        if not SERVICE.match(args[1]):
            return _bad("That is not a valid service name.")
        return [("root", ["systemctl", low[0], args[1]])]
    return _bad("Supported: net user [name] [/add | /delete] | net start [service] | net stop service")


def translate(name, args, path=lambda p: p, wifi=(), has_lists=True, admin=False):
    name = name.lower()
    low = [a.lower() for a in args]
    if name == "ipconfig":
        if "/flushdns" in low:
            return [("run", ["resolvectl", "flush-caches"])]
        if "/release" in low:
            return [("run", ["nmcli", "networking", "off"])]
        if "/renew" in low:
            return [("run", ["nmcli", "networking", "off"]), ("run", ["nmcli", "networking", "on"])]
        return None
    if name == "sfc":
        if not set(low) & {"/scannow", "/verifyonly"}:
            return _bad("Use: sfc /scannow")
        return [("say", "Checking installed system files (this takes a few minutes, nothing is changed)...\n"
                        "Lines marked 'c' are settings files; changes there are normal."),
                ("run", ["dpkg", "--verify"]), ("say", "Check finished.")]
    if name == "chkdsk":
        note = [("say", "This only shows information. Linux checks the system disk by itself when the computer starts.")] \
            if set(low) & {"/f", "/r", "/x"} else []
        return note + [("run", ["df", "-hT", "/"]), ("run", DISKS)]
    if name in ("format", "diskpart"):
        return [("say", "To protect your files, Command Prompt does not change or format disks. Your disks:"),
                ("run", DISKS)]
    if name == "netsh":
        return _netsh(args, list(wifi))
    if name == "winget":
        return _winget(args, has_lists)
    if name == "net":
        return _net(args)
    if name == "sc":
        if low[:1] in (["query"], []):
            if len(args) > 1:
                return [("run", ["systemctl", "status", "--no-pager", "--", args[1]])]
            return [("run", ["systemctl", "list-units", "--type=service", "--no-pager"])]
        if low[0] in ("start", "stop"):
            return _net(args[:2])
        return _bad("Supported: sc query [service] | sc start service | sc stop service")
    if name == "netstat":
        return [("run", ["ss", "-tunap"])]
    if name == "getmac":
        return [("run", ["ip", "-br", "link"])]
    if name == "arp":
        return [("run", ["ip", "neigh", "show"])]
    if name == "route":
        return [("run", ["ip", "route", "show"])] if low[:1] in (["print"], []) else _bad("Supported: route print")
    if name == "nslookup":
        hosts = [a for a in args if not a.startswith("-")]
        return [("run", ["resolvectl", "query", "--", hosts[0]])] if hosts else _bad("Use: nslookup example.com")
    if name == "pathping":
        hosts = [a for a in args if not a.startswith(("-", "/"))]
        return [("run", ["tracepath", hosts[-1]])] if hosts else _bad()
    if name == "driverquery":
        return [("run", ["lsmod"])]
    if name == "wmic":
        what = low[0] if low else ""
        table = {"cpu": ["lscpu"], "logicaldisk": ["df", "-h"], "diskdrive": DISKS, "memorychip": ["free", "-h"],
                 "os": ["hostnamectl"], "bios": ["grep", "-s", "", "/sys/class/dmi/id/bios_vendor",
                                                 "/sys/class/dmi/id/bios_version", "/sys/class/dmi/id/bios_date"],
                 "product": ["dpkg-query", "-W"], "process": ["ps", "-e"]}
        return [("run", table[what])] if what in table else _bad("Supported: wmic " + " | ".join(table))
    if name in ("reg", "regedit"):
        if admin:
            return _bad("This works in a normal (not administrator) Command Prompt only.")
        note = ("say", "Note: this is the registry of Windows (.exe) programs run through Wine.")
        if name == "regedit":
            return [note, ("open", ["wine", "regedit"])]
        return [note, ("run", ["env", "WINEDEBUG=-all", "wine", "reg"] + args)]
    if name == "fc":
        files = [a for a in args if not a.startswith("/")]
        return [("run", ["diff", "-u", "--", path(files[0]), path(files[1])])] if len(files) == 2 else _bad()
    if name == "attrib":
        flags = [a for a in low if a[:1] in "+-" and len(a) == 2]
        files = [path(a) for a in args if a.lower() not in flags and not a.startswith("/")]
        if not flags:
            return [("run", ["ls", "-l", "--"] + (files or ["."]))]
        if not files or not set(flags) <= {"+r", "-r"}:
            return _bad("Supported: attrib +r file | attrib -r file")
        return [("run", ["chmod", "a-w" if flags[-1] == "+r" else "u+w", "--"] + files)]
    if name == "mklink":
        rest = [a for a in args if a.lower() not in ("/d", "/h", "/j")]
        if len(rest) != 2:
            return _bad("Use: mklink [/d] link target")
        soft = [] if "/h" in low else ["-s"]
        target = path(rest[1])
        return [("run", ["ln"] + soft + ["--", target, path(rest[0])])]
    if name == "robocopy":
        if set(low) & {"/mir", "/purge", "/mov", "/move"}:
            return _bad("/MIR, /PURGE and /MOVE are not supported because they delete files.")
        folders = [path(a) for a in args if not re.match(r"^/[a-z]+(:\S*)?$", a.lower())]
        if len(folders) != 2:
            return _bad("Use: robocopy source destination [/e]")
        only_files = [] if set(low) & {"/e", "/s"} else ["--exclude=*/"]
        return [("run", ["rsync", "-a", "-v"] + only_files + ["--", folders[0].rstrip("/") + "/", folders[1]])]
    if name == "powercfg":
        if set(low) & {"/batteryreport", "/energy", "-batteryreport"}:
            return [("run", ["upower", "-d"])]
        return _bad("Supported: powercfg /batteryreport")
    if name == "runas":
        rest = [a for a in args if not a.startswith("/")]
        if not rest:
            return _bad("Use: runas program   (for example: runas cmd)")
        shell = rest[0].lower().replace(".exe", "")
        if shell in ("cmd", "powershell"):
            return [("open", ["/usr/libexec/win11-runas", "--terminal", shell])]
        return [("open", ["/usr/libexec/win11-runas", path(rest[0])] + rest[1:])]
    if name == "timeout":
        nums = [a for a in low if a.isdigit()]
        return [("run", ["sleep", nums[0]])] if nums else _bad("Use: timeout /t 5")
    if name == "control":
        return [("open", pick(["wildos-settings"], ["systemsettings5"]))]
    if name == "calc":
        return [("open", ["kcalc"])]
    if name == "winver":
        return [("run", ["hostnamectl"])]
    if name in ("devmgmt.msc", "msinfo32"):
        return [("open", ["kinfocenter"])]
    if name == "services.msc":
        return [("say", "Opening Task Manager: choose Services on the left."), ("open", pick(["wildos-taskmanager"], ["win11-taskmgr"]))]
    if name == "appwiz.cpl":
        return [("open", pick(["wildos-settings", "--page", "installedapps"], ["plasma-discover"]))]
    if name == "ncpa.cpl":
        return [("open", pick(["wildos-settings", "--page", "network"], ["kcmshell5", "kcm_networkmanagement"]))]
    if name == "snippingtool":
        return [("open", pick(["wildos-screenshot"], ["spectacle"]))]
    if name == "logoff":
        if WILDOS:  # Plasma 6
            return [("run", ["busctl", "--user", "call", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown", "logout"])]
        return [("run", ["qdbus", "org.kde.ksmserver", "/KSMServer", "logout", "0", "0", "0"])]
    if name == "rundll32":
        if "lockworkstation" in " ".join(low):
            return [("run", ["loginctl", "lock-session"])]
        return _bad("Only rundll32 user32.dll,LockWorkStation is supported.")
    if name == "eventvwr":
        return [("run", ["journalctl", "-b", "-p", "warning", "-n", "100", "--no-pager"])]
    if name == "cleanmgr":
        return [("say", "Nothing is deleted automatically. Disk space:"), ("run", ["df", "-h", "/"])]
    if name in ("gpupdate", "gpedit.msc", "bcdedit"):
        return _bad("%s does not exist on Linux." % name)
    if name == "defrag":
        return _bad("Linux disks do not need defragmenting.")
    if name in ("takeown", "icacls"):
        return _bad("Use 'runas cmd' for an administrator window (Linux permissions: chmod and chown).")
    return None
