# Ports our Plasma 5 tools to Plasma 6 (Ubuntu 26.04). Each replacement must match, or it stops.
def edit(path, pairs):
    s = open(path, encoding='utf-8').read()
    for old, new, *count in pairs:
        n = s.count(old)
        want = count[0] if count else 1
        assert n == want or (want == 0 and n > 0), (path, old, n)
        s = s.replace(old, new)
    open(path, 'w', encoding='utf-8').write(s)

edit('apps/win11-settings', [
    ('["kcmshell5", module]', '["kcmshell6", module]'),
    ('"qdbus", "org.kde.plasmashell"', '"qdbus6", "org.kde.plasmashell"'),
    ('or ["5"])', 'or ["6"])'),
    ('kcm("proxy")', 'kcm("kcm_proxy")'),
    ('start("systemsettings5", "screenlocker")', 'kcm("kcm_screenlocker")', 2),
    ('start("plasma-discover")),', 'start("raye-store")),'),
    ('"See and remove your apps", start("plasma-discover", "--mode", "installed")),',
     '"See and remove your apps", start("raye-store")),'),
    ('start("plasma-discover", "--mode", "update")),', 'start("raye-store")),'),
    ('start("systemsettings5")),', 'start("systemsettings")),'),
    ('plasmadiscover|system-software-install', 'org.raye.store|system-software-install'),
    ('system-software-install|plasmadiscover', 'org.raye.store|system-software-install'),
    ('"kreadconfig5"', '"kreadconfig6"'),
    ('kwriteconfig5 --group', 'kwriteconfig6 --group'),
    ('"qdbus org.kde.KWin /KWin reconfigure"', '"qdbus6 org.kde.KWin /KWin reconfigure"'),
    ('''    if len(sys.argv) > 1:
        wanted = sys.argv[1].lstrip("-").lower()
''', '''    args = [x for x in sys.argv[1:] if x != "--page"]
    if args:
        wanted = args[0].lstrip("-").lower()
'''),
])
edit('apps/win11-theme', [('kwriteconfig5', 'kwriteconfig6', 0), ('qdbus org.kde.KWin', 'qdbus6 org.kde.KWin')])
edit('apps/win11translate.py', [
    ('pick(["wildos-settings"], ["systemsettings5"])', 'pick(["win11-settings"])'),
    ('pick(["wildos-settings", "--page", "installedapps"], ["plasma-discover"])', 'pick(["win11-settings", "--page", "apps"])'),
    ('pick(["wildos-settings", "--page", "network"], ["kcmshell5", "kcm_networkmanagement"])', 'pick(["win11-settings", "--page", "network"])'),
    ('''        if WILDOS:  # Plasma 6
            return [("run", ["busctl", "--user", "call", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown", "logout"])]
        return [("run", ["qdbus", "org.kde.ksmserver", "/KSMServer", "logout", "0", "0", "0"])]''',
     '''        return [("run", ["busctl", "--user", "call", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown", "logout"])]'''),
])
edit('apps/win11-cmd', [
    ('"Win11 Linux 24.04"', '"Win11 Linux 26.04"'),
    ('pick(["wildos-settings"], ["systemsettings5"])', 'pick(["win11-settings"])'),
])
edit('apps/win11-taskmgr', [('"control": "systemsettings5"}', '"control": "win11-settings"}')])
edit('apps/win11-update', [('(Ubuntu 24.04)', '(Ubuntu 26.04)')])
edit('win11-ai', [('Ubuntu 24.04 with KDE Plasma', 'Ubuntu 26.04 with KDE Plasma 6')])
