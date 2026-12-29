#!/usr/bin/env bash
# Adds the Windows command translation layer and small fixes to an installed Win11 Linux (v6).
# Run:  bash update-commands.sh
# (generated from the files in apps/ - do not edit by hand)
set -e
if [ ! -f /usr/libexec/win11-cmd ]; then
  echo "This needs Win11 Linux v6 (Command Prompt was not found)." >&2
  exit 1
fi
[ "$(id -u)" = 0 ] || exec sudo bash "$0"
tmp=$(mktemp -d)
cat > "$tmp/win11translate.py" <<'WIN11_FILE_END'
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
        return [("open", ["systemsettings5"])]
    if name == "calc":
        return [("open", ["kcalc"])]
    if name == "winver":
        return [("run", ["hostnamectl"])]
    if name in ("devmgmt.msc", "msinfo32"):
        return [("open", ["kinfocenter"])]
    if name == "services.msc":
        return [("say", "Opening Task Manager: choose Services on the left."), ("open", ["win11-taskmgr"])]
    if name == "appwiz.cpl":
        return [("open", ["plasma-discover"])]
    if name == "ncpa.cpl":
        return [("open", ["kcmshell5", "kcm_networkmanagement"])]
    if name == "snippingtool":
        return [("open", ["spectacle"])]
    if name == "logoff":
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
WIN11_FILE_END
cat > "$tmp/win11-winfns.ps1" <<'WIN11_FILE_END'
# Windows commands for PowerShell on Win11 Linux: each one goes through the Command Prompt translation.
foreach ($name in 'ipconfig','ping','tracert','pathping','netstat','getmac','arp','route','nslookup','netsh',
                  'tasklist','taskkill','systeminfo','sfc','chkdsk','format','diskpart','driverquery','wmic',
                  'winget','net','reg','regedit','findstr','ver','tree','attrib','mklink','robocopy','powercfg',
                  'shutdown','taskmgr','notepad','explorer','runas','winver','control','logoff','tolinux') {
    Set-Item -Path "function:global:$name" -Value ([scriptblock]::Create(
        "if (`$MyInvocation.ExpectingInput) { `$input | & /usr/libexec/win11-cmd /x $name @args } " +
        "else { & /usr/libexec/win11-cmd /x $name @args }"))
}
WIN11_FILE_END
cat > "$tmp/win11-cmd" <<'WIN11_FILE_END'
#!/usr/bin/env python3
"""Command Prompt for Win11 Linux: Windows commands and paths on top of Linux.

Drive C: is the Linux root folder, and C:\\Users\\<you> is your home folder.
Anything that is not a Windows command runs as a normal Linux program.
"""
import contextlib
import fnmatch
import getpass
import glob
import io
import os
import platform
import readline
import re
import shlex
import shutil
import signal
import socket
import subprocess
import sys
import time

sys.path.insert(0, "/usr/share/win11")
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import win11translate  # noqa: E402

HOME = os.path.expanduser("~")
USER = getpass.getuser()
LAST = 0
OLD_DIR = HOME
SHOW_LINUX = True


# ---- paths ------------------------------------------------------------------
def to_linux(p):
    if not p:
        return p
    low = p.lower()
    if low.startswith("c:"):
        p = "/" + p[2:].replace("\\", "/").lstrip("/")
    else:
        p = p.replace("\\", "/")
    parts = p.split("/")
    if len(parts) >= 3 and parts[0] == "" and parts[1].lower() == "users":
        base = HOME if parts[2].lower() == USER.lower() else "/home/" + parts[2]
        p = "/".join([base] + parts[3:])
    if p == "~" or p.startswith("~/"):
        p = HOME + p[1:]
    return fix_case(p)


def fix_case(path):
    """Windows ignores case: find the real name of each part that does not exist as typed."""
    if os.path.lexists(path) or any(c in path for c in "*?"):
        return path
    built = "/" if path.startswith("/") else ""
    for part in [x for x in path.split("/") if x]:
        cand = os.path.join(built, part)
        if not os.path.lexists(cand):
            try:
                match = next((n for n in os.listdir(built or ".") if n.lower() == part.lower()), None)
            except OSError:
                match = None
            if match:
                cand = os.path.join(built, match)
        built = cand
    return built + ("/" if path.endswith("/") and not built.endswith("/") else "")


def to_windows(p):
    if p == HOME or p.startswith(HOME + "/"):
        p = "/Users/" + USER + p[len(HOME):]
    return "C:" + (p.replace("/", "\\") or "\\")


# ---- parsing ----------------------------------------------------------------
def expand_vars(s):
    out, i = "", 0
    special = {"cd": lambda: to_windows(os.getcwd()), "userprofile": lambda: to_windows(HOME),
               "username": lambda: USER, "computername": lambda: socket.gethostname().upper(),
               "errorlevel": lambda: str(LAST), "date": lambda: time.strftime("%d/%m/%Y"),
               "time": lambda: time.strftime("%H:%M:%S"), "os": lambda: "Windows_NT"}
    while i < len(s):
        if s[i] == "%":
            j = s.find("%", i + 1)
            if j > i + 1:
                name = s[i + 1:j]
                if name.lower() in special:
                    out += special[name.lower()]()
                    i = j + 1
                    continue
                if name.upper() in os.environ:
                    out += os.environ[name.upper()]
                    i = j + 1
                    continue
        out += s[i]
        i += 1
    return out


def tokenize(line):
    """-> list of (text, quoted). Operators | > >> < && || & are separate tokens."""
    toks, cur, quoted, started, i = [], "", False, False, 0

    def flush():
        nonlocal cur, quoted, started
        if started:
            toks.append((cur, quoted))
        cur, quoted, started = "", False, False

    while i < len(line):
        c = line[i]
        if c == '"':
            j = line.find('"', i + 1)
            j = len(line) if j < 0 else j
            cur += line[i + 1:j]
            quoted = started = True
            i = j + 1
            continue
        if c.isspace():
            flush()
        elif c == "2" and not started and line[i + 1:i + 2] == ">":
            two = "2>>" if line[i + 2:i + 3] == ">" else "2>"
            toks.append((two, False))
            i += len(two)
            continue
        elif c in "|&<>":
            flush()
            op = line[i:i + 2] if line[i:i + 2] in ("||", "&&", ">>") else c
            toks.append((op, False))
            i += len(op)
            continue
        else:
            cur += c
            started = True
        i += 1
    flush()
    return toks


OPERATORS = ("|", "||", "&", "&&", ">", ">>", "<", "2>", "2>>")


def is_op(tok, ops=OPERATORS):
    return not tok[1] and tok[0] in ops


def split_on(toks, ops):
    parts, seps, cur = [], [], []
    for t in toks:
        if is_op(t, ops):
            parts.append(cur)
            seps.append(t[0])
            cur = []
        else:
            cur.append(t)
    parts.append(cur)
    return parts, seps


def expand_args(args):
    out = []
    for text, quoted in args:
        if not quoted and any(c in text for c in "*?"):
            hits = sorted(glob.glob(to_linux(text)))
            if hits:
                out.extend(hits)
                continue
        out.append(text)
    return out


def switches(args, known):
    """Split /x switches from path arguments."""
    flags, rest = set(), []
    for a in args:
        if len(a) >= 2 and a[0] == "/" and a[1:].split(":")[0].lower() in known:
            flags.add(a[1:].lower())
        else:
            rest.append(a)
    return flags, rest


# ---- commands ---------------------------------------------------------------
class CmdError(Exception):
    pass


def need(args, n=1):
    if len(args) < n:
        raise CmdError("The syntax of the command is incorrect.")


def c_cd(args):
    global OLD_DIR
    _, rest = switches(args, {"d"})
    if not rest:
        print(to_windows(os.getcwd()))
        return 0
    target = " ".join(rest)
    target = OLD_DIR if target == "-" else to_linux(target)
    here = os.getcwd()
    try:
        os.chdir(target)
    except OSError:
        raise CmdError("The system cannot find the path specified.")
    OLD_DIR = here
    return 0


def c_dir(args):
    flags, rest = switches(args, {"a", "b", "s", "w", "o", "p"})
    pattern = "*"
    path = to_linux(rest[0]) if rest else "."
    if not os.path.isdir(path):
        pattern = os.path.basename(path)
        path = os.path.dirname(path) or "."
    if not os.path.isdir(path):
        raise CmdError("The system cannot find the path specified.")
    total_files = total_bytes = total_dirs = 0
    walker = os.walk(path) if "s" in flags else [(path, None, None)]
    for folder, _, _ in walker:
        try:
            entries = sorted(os.scandir(folder), key=lambda e: e.name.lower())
        except OSError:
            continue
        entries = [e for e in entries if fnmatch.fnmatch(e.name.lower(), pattern.lower())
                   and ("a" in flags or not e.name.startswith("."))]
        if "b" in flags:
            for e in entries:
                print(to_windows(os.path.abspath(e.path)) if "s" in flags else e.name)
            total_files += len(entries)
            continue
        if not entries and "s" in flags:
            continue
        print("\n Directory of %s\n" % to_windows(os.path.abspath(folder)))
        if "w" in flags:
            names = ["[%s]" % e.name if e.is_dir() else e.name for e in entries]
            width = max([len(n) for n in names] or [1]) + 2
            per = max(1, shutil.get_terminal_size().columns // width)
            for i in range(0, len(names), per):
                print("".join(n.ljust(width) for n in names[i:i + per]))
        for e in entries:
            try:
                st = e.stat()
            except OSError:
                st = e.stat(follow_symlinks=False)
            stamp = time.strftime("%d/%m/%Y  %I:%M %p", time.localtime(st.st_mtime))
            if e.is_dir():
                total_dirs += 1
                if "w" not in flags:
                    print("%s    <DIR>          %s" % (stamp, e.name))
            else:
                total_files += 1
                total_bytes += st.st_size
                if "w" not in flags:
                    print("%s    %14s %s" % (stamp, format(st.st_size, ","), e.name))
    if "b" not in flags:
        print("%16d File(s) %14s bytes" % (total_files, format(total_bytes, ",")))
        print("%16d Dir(s)  %14s bytes free" % (total_dirs, format(shutil.disk_usage(path).free, ",")))
    elif not total_files:
        return 1
    return 0


def confirm(question):
    try:
        return input(question + " (Y/N)? ").strip().lower().startswith("y")
    except (EOFError, KeyboardInterrupt):
        print()
        return False


def transfer(args, move):
    flags, rest = switches(args, {"y", "e", "i", "s", "h", "q"})
    need(rest, 1)
    dest = to_linux(rest[-1]) if len(rest) > 1 else "."
    sources = [to_linux(s) for s in rest[:-1] or rest[:1]]
    if len(sources) > 1 and not os.path.isdir(dest):
        raise CmdError("The destination must be a folder.")
    count = 0
    for s in sources:
        if not os.path.lexists(s):
            raise CmdError("The system cannot find the file specified.")
        out = os.path.join(dest, os.path.basename(s.rstrip("/"))) if os.path.isdir(dest) else dest
        if os.path.exists(out) and os.path.samefile(s, out):
            raise CmdError("The file cannot be copied onto itself.")
        if os.path.isfile(out) and "y" not in flags and not confirm("Overwrite %s" % to_windows(os.path.abspath(out))):
            continue
        if move:
            shutil.move(s, out)
        elif os.path.isdir(s):
            shutil.copytree(s, out, dirs_exist_ok=True)
        else:
            shutil.copy2(s, out)
        count += 1
    print("        %d item(s) %s." % (count, "moved" if move else "copied"))
    return 0


def c_copy(args):
    return transfer(args, False)


def c_move(args):
    return transfer(args, True)


def c_del(args):
    flags, rest = switches(args, {"q", "f", "s", "p"})
    need(rest)
    for raw in rest:
        path = to_linux(raw)
        if os.path.isdir(path):
            if "q" not in flags and not confirm("%s\\*, Are you sure" % to_windows(os.path.abspath(path))):
                continue
            for name in os.listdir(path):
                full = os.path.join(path, name)
                if os.path.isfile(full) or os.path.islink(full):
                    os.remove(full)
        elif os.path.lexists(path):
            if "p" in flags and not confirm("Delete %s" % raw):
                continue
            os.remove(path)
        else:
            raise CmdError("Could Not Find " + to_windows(os.path.abspath(path)))
    return 0


def c_md(args):
    need(args)
    for a in args:
        path = to_linux(a)
        if os.path.exists(path):
            raise CmdError("A subdirectory or file %s already exists." % a)
        os.makedirs(path)
    return 0


def c_rd(args):
    flags, rest = switches(args, {"s", "q"})
    need(rest)
    for a in rest:
        path = to_linux(a)
        if not os.path.isdir(path):
            raise CmdError("The system cannot find the file specified.")
        real = os.path.realpath(path)
        if "s" in flags:
            if real in ("/", HOME) or os.path.dirname(real) in ("/", "/home"):
                raise CmdError("Access is denied. (protected system folder)")
            if "q" not in flags and not confirm("%s, Are you sure" % a):
                continue
            shutil.rmtree(path)
        else:
            try:
                os.rmdir(path)
            except OSError:
                raise CmdError("The directory is not empty.")
    return 0


def c_ren(args):
    need(args, 2)
    src = to_linux(args[0])
    if "/" in args[1] or "\\" in args[1]:
        raise CmdError("The syntax of the command is incorrect.")
    dst = os.path.join(os.path.dirname(src), args[1])
    if not os.path.lexists(src):
        raise CmdError("The system cannot find the file specified.")
    if os.path.lexists(dst):
        raise CmdError("A duplicate file name exists, or the file cannot be found.")
    os.rename(src, dst)
    return 0


def c_type(args):
    need(args)
    for a in args:
        path = to_linux(a)
        if not os.path.isfile(path):
            raise CmdError("The system cannot find the file specified.")
        with open(path, errors="replace") as f:
            shutil.copyfileobj(f, sys.stdout)
    return 0


def c_cls(args):
    print("\033[H\033[2J\033[3J", end="")
    return 0


def c_ver(args):
    name = "Win11 Linux"
    try:
        with open("/etc/os-release") as f:
            for line in f:
                if line.startswith("VERSION_ID="):
                    name += " " + line.split("=")[1].strip().strip('"')
    except OSError:
        pass
    print("\n%s [Kernel %s]" % (name, platform.release()))
    return 0


def c_echo(args, raw=""):
    text = raw.strip()
    if not text:
        print("ECHO is on.")
    elif text == ".":
        print()
    else:
        print(text[1:] if text.startswith(".") else text.replace('"', ""))
    return 0


def c_ipconfig(args):
    full = any(a.lower() == "/all" for a in args)
    print("\nWindows IP Configuration\n")
    import json
    links = json.loads(subprocess.run(["ip", "-j", "addr"], capture_output=True, text=True).stdout or "[]")
    routes = json.loads(subprocess.run(["ip", "-j", "route"], capture_output=True, text=True).stdout or "[]")
    for link in links:
        name = link.get("ifname", "")
        if name == "lo":
            continue
        kind = "Wireless LAN" if name.startswith("wl") else "Ethernet"
        print("%s adapter %s:\n" % (kind, name))
        if full:
            print("   Physical Address. . . . . : %s" % link.get("address", "").upper().replace(":", "-"))
        if "UP" not in link.get("flags", []) or not link.get("addr_info"):
            print("   Media State . . . . . . . : Media disconnected\n")
            continue
        for a in link["addr_info"]:
            label = "IPv4 Address" if a["family"] == "inet" else "IPv6 Address"
            print("   %s. . . . . . . . . : %s/%s" % (label, a["local"], a["prefixlen"]))
        gw = next((r.get("gateway") for r in routes if r.get("dst") == "default" and r.get("dev") == name), "")
        print("   Default Gateway . . . . . : %s\n" % (gw or ""))
    if full:
        external(["resolvectl", "dns"])
    return 0


def c_ping(args):
    count, rest, forever, i = "4", [], False, 0
    while i < len(args):
        if args[i].lower() in ("-n", "/n") and i + 1 < len(args):
            count = args[i + 1]
            i += 2
            continue
        if args[i].lower() in ("-t", "/t"):
            forever = True
        else:
            rest.append(args[i])
        i += 1
    need(rest)
    return external(["ping"] + ([] if forever else ["-c", count]) + rest)


def c_tracert(args):
    tool = "tracepath" if not shutil.which("traceroute") else "traceroute"
    return external([tool] + args)


def c_tasklist(args):
    print("\n%-30s %8s %-12s %12s" % ("Image Name", "PID", "User", "Mem Usage"))
    print("=" * 30, "=" * 8, "=" * 12, "=" * 12)
    out = subprocess.run(["ps", "-eo", "comm=,pid=,user=,rss="], capture_output=True, text=True).stdout
    for line in out.splitlines():
        name, pid, user, rss = line.rsplit(None, 3)
        if int(rss):
            print("%-30s %8s %-12s %10s K" % (name[:30], pid, user[:12], format(int(rss), ",")))
    return 0


def c_taskkill(args):
    low = [a.lower() for a in args]
    sig = signal.SIGKILL if "/f" in low else signal.SIGTERM
    pids = []
    for i, a in enumerate(low[:-1]):
        if a == "/pid" and args[i + 1].isdigit():
            pids.append(int(args[i + 1]))
        elif a == "/im":
            name = args[i + 1][:-4] if args[i + 1].lower().endswith(".exe") else args[i + 1]
            out = subprocess.run(["pgrep", "-i", "-x", name[:15]], capture_output=True, text=True).stdout
            pids += [int(x) for x in out.split()]
    if not pids:
        raise CmdError("ERROR: The process was not found. Use: taskkill /im name  or  taskkill /pid number")
    for pid in pids:
        if pid <= 1 or pid == os.getpid():
            continue
        try:
            os.kill(pid, sig)
            print("SUCCESS: Sent termination signal to the process with PID %d." % pid)
        except OSError as e:
            raise CmdError("ERROR: PID %d: %s" % (pid, e.strerror))
    return 0


def c_systeminfo(args):
    def first(path, key):
        try:
            with open(path) as f:
                for line in f:
                    if line.startswith(key):
                        return line.split(":", 1)[1].strip()
        except OSError:
            pass
        return ""

    def dmi(name):
        try:
            with open("/sys/class/dmi/id/" + name) as f:
                return f.read().strip()
        except OSError:
            return ""

    with open("/proc/uptime") as f:
        boot = time.time() - float(f.read().split()[0])
    rows = [("Host Name", socket.gethostname().upper()), ("OS Name", "Win11 Linux 24.04"),
            ("Kernel Version", platform.release()), ("System Manufacturer", dmi("sys_vendor")),
            ("System Model", dmi("product_name")), ("Processor", first("/proc/cpuinfo", "model name")),
            ("BIOS Version", dmi("bios_version")),
            ("Boot Mode", "UEFI" if os.path.isdir("/sys/firmware/efi") else "Legacy BIOS"),
            ("Total Physical Memory", "%d MB" % (int(first("/proc/meminfo", "MemTotal").split()[0]) // 1024)),
            ("Available Physical Memory", "%d MB" % (int(first("/proc/meminfo", "MemAvailable").split()[0]) // 1024)),
            ("System Boot Time", time.strftime("%d/%m/%Y, %H:%M:%S", time.localtime(boot)))]
    print()
    for k, v in rows:
        print("%-28s %s" % (k + ":", v))
    return 0


def c_shutdown(args):
    low = [a.lower() for a in args]
    if "/a" in low:
        return external(["shutdown", "-c"])
    delay = "now"
    if "/t" in low and low.index("/t") + 1 < len(low):
        secs = int(low[low.index("/t") + 1])
        delay = "now" if secs < 30 else "+%d" % max(1, round(secs / 60))
    if "/r" in low:
        return external(["shutdown", "-r", delay])
    if "/s" in low:
        return external(["shutdown", "-h", delay])
    if "/l" in low:
        return external(["qdbus", "org.kde.ksmserver", "/KSMServer", "logout", "0", "0", "0"])
    print("Usage: shutdown /s (turn off) | /r (restart) | /l (sign out) | /t seconds | /a (cancel)")
    return 1


def c_findstr(args):
    flags, rest = switches(args, {"i", "v", "n", "r", "s", "c"})
    opts = ["-" + f for f in ("i", "v", "n", "r") if f in flags]
    pattern = [f[2:] for f in flags if f.startswith("c:")]
    if not pattern:
        need(rest)
        pattern, rest = rest[:1], rest[1:]
    return external(["grep"] + opts + ["-e", pattern[0]] + [to_linux(f) for f in rest])


def opener(cmd):
    subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    return 0


def c_start(args):
    args = [a for a in args if a != ""]
    if not args:
        return opener(["/usr/libexec/win11-terminal", "cmd", os.getcwd()])
    what = args[0]
    alias = {"cmd": ["/usr/libexec/win11-terminal", "cmd", os.getcwd()],
             "powershell": ["/usr/libexec/win11-terminal", "powershell", os.getcwd()],
             "taskmgr": ["win11-taskmgr"], "explorer": ["win11-explorer"], "notepad": ["kate"],
             "control": ["systemsettings5"]}.get(what.lower().replace(".exe", ""))
    if alias:
        return opener(alias + [to_linux(a) for a in args[1:]])
    if "://" in what or os.path.exists(to_linux(what)):
        target = to_linux(what)
        if target.lower().endswith((".exe", ".msi", ".bat")):
            return opener(["/usr/libexec/win11-run-exe", target])
        return opener(["xdg-open", target])
    if shutil.which(what):
        return opener(args)
    raise CmdError("Windows cannot find '%s'." % what)


def c_explorer(args):
    return opener(["win11-explorer", to_linux(args[0]) if args else os.getcwd()])


def c_notepad(args):
    return opener(["kate"] + [to_linux(a) for a in args])


def c_taskmgr(args):
    return opener(["win11-taskmgr"])


def c_where(args):
    need(args)
    found = shutil.which(args[0])
    if not found:
        raise CmdError("INFO: Could not find files for the given pattern(s).")
    print(to_windows(found))
    return 0


def c_set(args):
    if not args:
        for k in sorted(os.environ):
            print("%s=%s" % (k, os.environ[k]))
        return 0
    text = " ".join(args)
    if "=" in text:
        k, v = text.split("=", 1)
        if v:
            os.environ[k.upper()] = v
        else:
            os.environ.pop(k.upper(), None)
    else:
        for k in sorted(os.environ):
            if k.upper().startswith(text.upper()):
                print("%s=%s" % (k, os.environ[k]))
    return 0


def c_date(args):
    print("The current date is: " + time.strftime("%a %d/%m/%Y"))
    return 0


def c_time(args):
    print("The current time is: " + time.strftime("%H:%M:%S"))
    return 0


def c_title(args):
    print("\033]30;%s\007" % " ".join(args), end="")
    return 0


def c_whoami(args):
    print("%s\\%s" % (socket.gethostname().lower(), USER))
    return 0


def c_hostname(args):
    print(socket.gethostname())
    return 0


def c_cipher(args):
    raise CmdError("This command is not available on Win11 Linux.")


# ---- translated commands ----------------------------------------------------
def wifi_cards():
    base = "/sys/class/net"
    try:
        return [n for n in sorted(os.listdir(base)) if os.path.isdir(os.path.join(base, n, "wireless"))]
    except OSError:
        return []


def plan(name, args):
    return win11translate.translate(name, args, path=to_linux, wifi=wifi_cards(),
                                    has_lists=bool(glob.glob("/var/lib/apt/lists/*_Packages*")),
                                    admin=os.geteuid() == 0)


def show_command(kind, argv):
    words = (["sudo"] if kind == "root" else []) + argv
    return " ".join(shlex.quote(w) for w in words)


def run_step(argv):
    """Run a program so that its output also follows | and > in Command Prompt."""
    if sys.stdout is sys.__stdout__:
        sys.stdout.flush()
        return external(argv)
    try:
        res = subprocess.run(argv, stdout=subprocess.PIPE, text=True, errors="replace")
    except FileNotFoundError:
        print("'%s' is not installed." % argv[0], file=sys.stderr)
        return 9009
    sys.stdout.write(res.stdout)
    return res.returncode


def run_plan(steps):
    status = 0
    for step in steps:
        kind, value = step[0], step[1]
        if kind == "say":
            print(value, flush=True)
        elif kind == "confirm":
            if not confirm(value):
                return 1
        elif kind == "package":
            names = subprocess.run(["apt-cache", "pkgnames", value], capture_output=True, text=True).stdout.split()
            if value not in names:
                print("No program found with the name '%s'. Try: winget search %s" % (value, value), file=sys.stderr)
                return 1
        else:
            if SHOW_LINUX:
                print("  [Linux] " + show_command(kind, value), file=sys.stderr, flush=True)
            if kind == "open":
                if not shutil.which(value[0]):
                    print("'%s' is not installed. Try: winget install %s" % (value[0], value[0]), file=sys.stderr)
                    return 9009
                status = opener(value)
            elif kind == "root" and os.geteuid() != 0:
                status = run_step(["pkexec"] + value)
            else:
                status = run_step(value)
            # diff (fc) and dpkg --verify (sfc) use a non-zero result to say "there are differences"
            if status and value[0] not in ("diff", "dpkg"):
                return status
    return status


def c_tolinux(args):
    """Show what a Windows command becomes on Linux, without running it."""
    need(args)
    name = args[0].lower()
    steps = plan(name, args[1:])
    if steps is not None:
        for step in steps:
            if step[0] in ("run", "root", "open"):
                print(show_command(step[0], step[1]))
            elif step[0] == "say":
                print("# " + step[1].replace("\n", "\n# "))
    elif name in win11translate.SIMPLE:
        print(win11translate.SIMPLE[name])
    else:
        print("No Windows translation: '%s' is run as a Linux program." % args[0])
    return 0


def c_showlinux(args):
    global SHOW_LINUX
    if args and args[0].lower() in ("on", "off"):
        SHOW_LINUX = args[0].lower() == "on"
    print("Showing the Linux command is %s." % ("on" if SHOW_LINUX else "off"))
    return 0


def c_tree(args):
    _, rest = switches(args, {"f", "a"})
    show_files = any(a.lower() == "/f" for a in args)
    top = to_linux(rest[0]) if rest else "."
    if not os.path.isdir(top):
        raise CmdError("The system cannot find the path specified.")
    print(to_windows(os.path.abspath(top)))

    def walk(folder, lead):
        try:
            entries = sorted(os.scandir(folder), key=lambda e: e.name.lower())
        except OSError:
            return
        entries = [e for e in entries if not e.name.startswith(".")
                   and (show_files or e.is_dir(follow_symlinks=False))]
        for i, e in enumerate(entries):
            last = i == len(entries) - 1
            print(lead + ("\u2514\u2500\u2500 " if last else "\u251c\u2500\u2500 ") + e.name)
            if e.is_dir(follow_symlinks=False):
                walk(e.path, lead + ("    " if last else "\u2502   "))

    walk(top, "")
    return 0


def c_pause(args):
    try:
        input("Press Enter to continue . . . ")
    except EOFError:
        print()
    return 0


def c_exit(args):
    raise SystemExit(int(args[-1]) if args and args[-1].isdigit() else LAST)


HELP = [("CD", "Change folder"), ("DIR", "List files (/b /s /w /a)"), ("CLS", "Clear the screen"),
        ("COPY", "Copy files"), ("MOVE", "Move files"), ("DEL", "Delete files (permanently)"),
        ("REN", "Rename a file"), ("MD", "Make a folder"), ("RD", "Remove a folder (/s for everything inside)"),
        ("TYPE", "Show a text file"), ("ECHO", "Print text"), ("FINDSTR", "Search for text"),
        ("IPCONFIG", "Network addresses (/all, /flushdns)"), ("PING", "Test a connection"), ("TRACERT", "Trace a route"),
        ("TASKLIST", "Running programs"), ("TASKKILL", "End a program (/im name or /pid n, /f)"),
        ("SYSTEMINFO", "Computer details"), ("SHUTDOWN", "/s turn off, /r restart, /l sign out"),
        ("START", "Open a program, file or web page"), ("EXPLORER", "Open File Explorer"),
        ("NOTEPAD", "Open the text editor"), ("TASKMGR", "Open Task Manager"), ("WHERE", "Find a program"),
        ("SET", "Environment variables"), ("VER", "System version"), ("WHOAMI", "Current user"),
        ("POWERSHELL", "Start Windows PowerShell"), ("TREE", "Show folders (/f with files)"),
        ("PAUSE", "Wait for Enter"), ("TOLINUX", "Show the Linux form of a command, e.g. tolinux netstat"),
        ("SHOWLINUX", "on / off: show the Linux command being run"), ("EXIT", "Close Command Prompt")]
HELP[-1:-1] = [(n.upper(), text) for n, text in win11translate.EXTRA.items()]


def c_help(args):
    print("For a Linux program, just type its name. Available Windows commands:\n")
    for name, text in HELP:
        print("%-12s %s" % (name, text))
    return 0


BUILTINS = {
    "cd": c_cd, "chdir": c_cd, "dir": c_dir, "cls": c_cls, "copy": c_copy, "xcopy": c_copy, "move": c_move,
    "del": c_del, "erase": c_del, "md": c_md, "mkdir": c_md, "rd": c_rd, "rmdir": c_rd, "ren": c_ren,
    "rename": c_ren, "type": c_type, "ver": c_ver, "echo": c_echo, "ipconfig": c_ipconfig, "ping": c_ping,
    "tracert": c_tracert, "tasklist": c_tasklist, "taskkill": c_taskkill, "systeminfo": c_systeminfo,
    "shutdown": c_shutdown, "findstr": c_findstr, "start": c_start, "explorer": c_explorer, "notepad": c_notepad,
    "taskmgr": c_taskmgr, "where": c_where, "set": c_set, "date": c_date, "time": c_time, "title": c_title,
    "whoami": c_whoami, "hostname": c_hostname, "cipher": c_cipher, "help": c_help, "exit": c_exit,
    "tolinux": c_tolinux, "showlinux": c_showlinux, "tree": c_tree, "pause": c_pause,
}
ALIASES = {"powershell": "pwsh", "powershell.exe": "pwsh", "cls.exe": "clear"}


def external(cmd, stdin=None, stdout=None, stderr=None, data=None):
    try:
        if data is not None:
            return subprocess.run(cmd, input=data, stdout=stdout, stderr=stderr).returncode
        return subprocess.run(cmd, stdin=stdin, stdout=stdout, stderr=stderr).returncode
    except FileNotFoundError:
        print("'%s' is not recognized as an internal or external command,\noperable program or batch file." % cmd[0],
              file=sys.stderr)
        return 9009
    except PermissionError:
        print("Access is denied.", file=sys.stderr)
        return 5


def linux_args(args):
    out = []
    for a in args:
        if a.lower().startswith("c:") or ("\\" in a and os.path.exists(to_linux(a))):
            a = to_linux(a)
        out.append(a)
    return out


def run_pipeline(toks, line_after_echo):
    """One command, possibly with pipes and redirections."""
    stages, _ = split_on(toks, ("|",))
    data = None
    status = 0
    for n, stage in enumerate(stages):
        words, out_path, mode, in_path, err_path = [], None, "w", None, None
        i = 0
        while i < len(stage):
            if is_op(stage[i], (">", ">>", "<", "2>", "2>>")):
                if i + 1 >= len(stage):
                    raise CmdError("The syntax of the command is incorrect.")
                op, target = stage[i][0], stage[i + 1][0]
                target = os.devnull if target.lower() == "nul" else to_linux(target)
                if op == "<":
                    in_path = target
                elif op.startswith("2"):
                    err_path = target
                else:
                    out_path, mode = target, "a" if op == ">>" else "w"
                i += 2
                continue
            words.append(stage[i])
            i += 1
        if not words:
            raise CmdError("The syntax of the command is incorrect.")
        name = words[0][0]
        low = name.lower()
        args = expand_args(words[1:])
        if low.endswith(".exe") and (low[:-4] in BUILTINS or low[:-4] in win11translate.EXTRA) \
                and not os.path.exists(to_linux(name)):
            low = low[:-4]
        # FIND "text" file is Windows; anything else is the Linux find program
        if low == "find":
            plain = [w for w in words[1:] if not (not w[1] and re.match(r"^/[ivcn]$", w[0].lower()))]
            if plain and plain[0][1]:
                opts = ["-" + w[0][1].lower() for w in words[1:] if w not in plain]
                name = low = "grep"
                args = opts + ["-F", "-e", plain[0][0]] + [to_linux(w[0]) for w in plain[1:]]
        # cd.. and cd\ are accepted like in Windows
        if low in ("cd..", "cd\\", "cd/"):
            low, args = "cd", [name[2:]] + args
        last = n == len(stages) - 1
        if in_path:
            with open(in_path, "rb") as f:
                data = f.read()
        out_file = open(out_path, mode) if out_path else None
        err_file = open(err_path, "w") if err_path else None
        try:
            if low.endswith(":") and len(low) == 2 and not args:
                if low != "c:":
                    raise CmdError("The system cannot find the drive specified.")
                status = 0
            elif low in win11translate.EXTRA or (low == "ipconfig" and plan(low, args) is not None):
                steps = plan(low, args)
                if last:
                    with contextlib.redirect_stdout(out_file or sys.stdout):
                        status = run_plan(steps)
                    data = None
                else:
                    buf = io.StringIO()
                    with contextlib.redirect_stdout(buf):
                        status = run_plan(steps)
                    data = buf.getvalue().encode()
            elif low in BUILTINS:
                buf = io.StringIO()
                sink = buf if not last else out_file or sys.stdout
                old_stdin = sys.stdin
                if data is not None and low == "findstr":
                    flags, rest = switches(args, {"i", "v", "n", "r", "c"})
                    opts = ["-" + f for f in ("i", "v", "n", "r") if f in flags]
                    pats = [f[2:] for f in flags if f.startswith("c:")] or rest[:1]
                    need(pats)
                    res = subprocess.run(["grep"] + opts + ["-e", pats[0]], input=data,
                                         stdout=subprocess.PIPE if not last else out_file)
                    status = res.returncode
                    data = res.stdout
                    continue
                try:
                    with contextlib.redirect_stdout(sink):
                        status = c_echo(args, line_after_echo if len(stages) == 1 and not out_path else
                                        " ".join(w[0] for w in words[1:])) if low == "echo" else BUILTINS[low](args)
                finally:
                    sys.stdin = old_stdin
                data = buf.getvalue().encode() if not last else None
            else:
                cmd = [ALIASES.get(low, name if shutil.which(name) or "/" in name else low)] + linux_args(args)
                if cmd[0].lower().endswith((".exe", ".msi", ".bat")) and os.path.exists(to_linux(cmd[0])):
                    cmd = ["/usr/libexec/win11-run-exe", to_linux(cmd[0])] + cmd[1:]
                elif "\\" in cmd[0] or cmd[0].lower().startswith("c:"):
                    cmd[0] = to_linux(cmd[0])
                if not last:
                    res = subprocess.run(cmd, input=data, stdout=subprocess.PIPE, stderr=err_file)
                    status, data = res.returncode, res.stdout
                else:
                    status = external(cmd, stdout=out_file, stderr=err_file, data=data)
                    data = None
        finally:
            if out_file:
                out_file.close()
            if err_file:
                err_file.close()
    return status


def execute(line):
    global LAST
    line = expand_vars(line.strip())
    if not line or line.startswith(("::", "rem ", "REM ")):
        return
    after_echo = line[4:].lstrip(" ") if line[:4].lower() == "echo" else ""
    if line[:5].lower() == "echo.":
        after_echo = line[4:]
        line = "echo " + line[4:]
    toks = tokenize(line)
    groups, seps = split_on(toks, ("&&", "||", "&"))
    for i, group in enumerate(groups):
        if i and ((seps[i - 1] == "&&" and LAST != 0) or (seps[i - 1] == "||" and LAST == 0)):
            continue
        if not group:
            continue
        try:
            LAST = run_pipeline(group, after_echo if len(groups) == 1 else " ".join(t[0] for t in group[1:])) or 0
        except CmdError as e:
            print(e, file=sys.stderr)
            LAST = 1
        except FileNotFoundError as e:
            print("The system cannot find the file specified: %s" % (e.filename or ""), file=sys.stderr)
            LAST = 1
        except PermissionError:
            print("Access is denied.", file=sys.stderr)
            LAST = 5
        except (OSError, shutil.Error, ValueError) as e:
            print(e, file=sys.stderr)
            LAST = 1


def complete(text, state):
    buf = readline.get_line_buffer()
    if not buf[:readline.get_begidx()].strip():
        options = sorted(c for c in set(BUILTINS) | set(win11translate.EXTRA) if c.startswith(text.lower()))
    else:
        base = to_linux(text) if text else ""
        folder, prefix = os.path.split(base)
        head = text[:len(text) - len(prefix)]
        try:
            options = [head + n + ("\\" if os.path.isdir(os.path.join(folder or ".", n)) else "")
                       for n in os.listdir(folder or ".") if n.lower().startswith(prefix.lower())]
        except OSError:
            options = []
    return options[state] if state < len(options) else None


def main():
    os.environ.setdefault("TERM", "xterm-256color")
    if len(sys.argv) > 2 and sys.argv[1].lower() == "/x":
        # used by PowerShell: arguments arrive already split, do not parse them again
        global SHOW_LINUX
        SHOW_LINUX = False
        try:
            return run_pipeline([(sys.argv[2], False)] + [(a, True) for a in sys.argv[3:]], " ".join(sys.argv[3:]))
        except CmdError as e:
            print(e, file=sys.stderr)
            return 1
        except KeyboardInterrupt:
            return 130
    if len(sys.argv) > 2 and sys.argv[1].lower() in ("/c", "-c"):
        execute(" ".join(sys.argv[2:]))
        return LAST
    signal.signal(signal.SIGINT, signal.default_int_handler)
    readline.set_completer(complete)
    readline.set_completer_delims(" \t\n\"|<>&")
    readline.parse_and_bind("tab: complete")
    history = os.path.join(HOME, ".cache", "win11-cmd-history")
    try:
        os.makedirs(os.path.dirname(history), exist_ok=True)
        readline.read_history_file(history)
    except OSError:
        pass
    c_ver([])
    print("(c) Win11 Linux. Type HELP to see the commands.\n")
    while True:
        try:
            line = input("%s>" % to_windows(os.getcwd()))
        except EOFError:
            print()
            break
        except KeyboardInterrupt:
            print("^C")
            continue
        try:
            execute(line)
        except KeyboardInterrupt:
            print("^C")
        except SystemExit:
            break
        except FileNotFoundError:
            os.chdir(HOME)
        try:
            readline.set_history_length(500)
            readline.write_history_file(history)
        except OSError:
            pass
        print()
    return 0


if __name__ == "__main__":
    sys.exit(main())
WIN11_FILE_END
cat > "$tmp/win11-fixes.sh" <<'WIN11_FILE_END'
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

# 3) Never run Windows programs as administrator (root).
f=/usr/libexec/win11-run-exe
if [ -f "$f" ] && ! grep -q 'id -u' "$f"; then
  sed -i '1a [ "$(id -u)" != 0 ] || { echo "Windows programs are not run as administrator. Use a normal window." >\&2; exit 1; }' "$f"
fi
WIN11_FILE_END
install -D -m 644 "$tmp/win11translate.py" /usr/share/win11/win11translate.py
install -D -m 644 "$tmp/win11-winfns.ps1" /usr/share/win11/win11-winfns.ps1
install -D -m 755 "$tmp/win11-cmd" /usr/libexec/win11-cmd
sh "$tmp/win11-fixes.sh"
p=/opt/microsoft/powershell/7/profile.ps1
if [ -f "$p" ] && ! grep -q win11-winfns "$p"; then
  echo '. /usr/share/win11/win11-winfns.ps1' >> "$p"
fi
echo "Done. Restart the computer."
