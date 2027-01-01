#!/usr/bin/env python3
# Make Raye's theme the system default with a Windows-blue accent and the Windows 11 icons.
import os, re, shutil, subprocess, glob, configparser

def read(path):
    """KConfig file -> {group: [lines]} keeping order."""
    groups, name = {"": []}, ""
    for line in open(path, encoding="utf-8").read().splitlines():
        if line.startswith("["):
            name = line.strip()
            groups.setdefault(name, [])
        elif line.strip() and not line.lstrip().startswith("#"):
            groups[name].append(line)
    return groups

def setkey(groups, group, key, value):
    lines = [l for l in groups.get(group, []) if l.split("=", 1)[0] != key]
    lines.append("%s=%s" % (key, value))
    groups[group] = lines

def write(path, groups):
    with open(path, "w", encoding="utf-8") as f:
        for g, lines in groups.items():
            if g:
                f.write(g + "\n")
            f.write("".join(l + "\n" for l in lines) + "\n")

for mode in ("RayeNight", "RayeDay"):
    home = "/tmp/accent-" + mode
    shutil.rmtree(home, ignore_errors=True)
    os.makedirs(home + "/.config")
    open(home + "/.config/kdeglobals", "w").write("[General]\nColorScheme=%s\n" % mode)
    env = dict(os.environ, HOME=home, XDG_CONFIG_HOME=home + "/.config", XDG_DATA_HOME=home + "/.local/share")
    subprocess.run(["/usr/libexec/raye-accent", "apply", "#0078D4"], env=env, check=False)
    made = home + "/.local/share/color-schemes/%sAccent.colors" % mode
    shutil.copy(made, "/usr/share/color-schemes/%sAccent.colors" % mode)
    os.chmod("/usr/share/color-schemes/%sAccent.colors" % mode, 0o644)
    shutil.rmtree(home)

scheme = read("/usr/share/color-schemes/RayeNightAccent.colors")
kg = read("/etc/xdg/kdeglobals")
for g, lines in scheme.items():
    if g.startswith(("[Colors:", "[ColorEffects:", "[WM]")):
        kg[g] = lines
setkey(kg, "[General]", "ColorScheme", "RayeNightAccent")
setkey(kg, "[Icons]", "Theme", "Win11-dark")
write("/etc/xdg/kdeglobals", kg)

for name, scheme_name, icons in (("org.raye.night.desktop", "RayeNightAccent", "Win11-dark"),
                                 ("org.raye.day.desktop", "RayeDayAccent", "Win11")):
    p = "/usr/share/plasma/look-and-feel/%s/contents/defaults" % name
    text = open(p).read()
    text = re.sub(r"(?m)^ColorScheme=.*$", "ColorScheme=" + scheme_name, text)
    text = re.sub(r"(\[kdeglobals\]\[Icons\]\nTheme=).*", r"\g<1>" + icons, text)
    open(p, "w").write(text)

for p in glob.glob("/usr/share/plasma/desktoptheme/raye/**/*", recursive=True):
    if os.path.isfile(p) and p.endswith(".svg"):
        t = open(p, encoding="utf-8").read()
        n = re.sub(r"(?i)#7b3cff", "#0078d4", re.sub(r"(?i)#c040ff", "#3399ff", t))
        if n != t:
            open(p, "w", encoding="utf-8").write(n)

# Raye Files draws its own title bar buttons: no second title bar on top (X11)
rules = read("/etc/xdg/kwinrulesrc")
names = [n for n in dict(l.split("=", 1) for l in rules["[General]"]).get("rules", "").split(",") if n]
if "win11-files" not in names:
    names.append("win11-files")
    setkey(rules, "[General]", "count", str(len(names)))
    setkey(rules, "[General]", "rules", ",".join(names))
    rules["[win11-files]"] = ["Description=File Explorer has its own window buttons", "wmclass=dolphin",
                              "wmclassmatch=1", "wmclasscomplete=false", "types=1",
                              "noborder=true", "noborderrule=2"]
    write("/etc/xdg/kwinrulesrc", rules)

# the Start logo is our four squares, at every size
for p in glob.glob("/usr/share/icons/hicolor/*x*/apps/raye-eye.png") + glob.glob("/usr/share/pixmaps/raye-eye.png"):
    subprocess.run(["dpkg-divert", "--quiet", "--local", "--rename", "--divert", p + ".raye", "--add", p], check=True)
    m = re.search(r"/(\d+)x\d+/", p)
    size = m.group(1) if m else "128"
    code = ("from PyQt5 import QtCore,QtGui,QtSvg;import sys;"
            "r=QtSvg.QSvgRenderer('/usr/share/icons/hicolor/scalable/apps/raye-eye.svg');"
            "i=QtGui.QImage(%s,%s,QtGui.QImage.Format_ARGB32);i.fill(0);p=QtGui.QPainter(i);r.render(p);p.end();"
            "i.save(sys.argv[1],'PNG')" % (size, size))
    subprocess.run(["python3", "-c", code, p], check=True)

# our own apps are Qt 5, which only reads the short form of a font; Qt 6 reads it too
kg = read("/etc/xdg/kdeglobals")
for g, lines in kg.items():
    for i, line in enumerate(lines):
        key, sep, value = line.partition("=")
        f = value.split(",")
        if sep and key.lower().endswith(("font", "fixed")) and len(f) > 10:
            lines[i] = "%s=%s,%s,-1,5,50,0,0,0,0,0" % (key, f[0], f[1])
write("/etc/xdg/kdeglobals", kg)
