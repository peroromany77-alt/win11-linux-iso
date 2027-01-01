// Windows 11 style taskbar: Start + Search + pinned apps centred, tray and clock on the right.
var panel = new Panel
panel.location = "bottom"
panel.height = 48
panel.floating = false

// fixed spacer on the left roughly equals the width of tray + clock on the right
var fixedSpacer = panel.addWidget("org.kde.plasma.panelspacer")
fixedSpacer.currentConfigGroup = ["General"]
fixedSpacer.writeConfig("expanding", false)
fixedSpacer.writeConfig("length", 190)

panel.addWidget("org.kde.plasma.panelspacer")

var start = panel.addWidget("win11start")
start.currentConfigGroup = ["Shortcuts"]
start.writeConfig("global", "Alt+F1")

panel.addWidget("win11search")

var tasks = panel.addWidget("org.kde.plasma.icontasks")
tasks.currentConfigGroup = ["General"]
tasks.writeConfig("launchers", [
    "applications:win11-taskview.desktop",
    "applications:win11-explorer.desktop",
    "applications:org.kde.falkon.desktop",
    "applications:org.raye.store.desktop",
    "applications:win11-settings.desktop",
    "applications:win11-ai.desktop"
])

panel.addWidget("org.kde.plasma.panelspacer")

panel.addWidget("org.kde.plasma.systemtray")

var clock = panel.addWidget("org.kde.plasma.digitalclock")
clock.currentConfigGroup = ["Appearance"]
clock.writeConfig("showDate", true)
clock.writeConfig("dateDisplayFormat", "BelowTime")
clock.writeConfig("dateFormat", "custom")
clock.writeConfig("customDateFormat", "M/d/yyyy")
clock.writeConfig("use24hFormat", 0)
clock.writeConfig("autoFontAndSize", false)
clock.writeConfig("fontFamily", "Inter")
clock.writeConfig("fontSize", 9)
clock.writeConfig("fontWeight", 400)

panel.addWidget("win11peek")

var all = desktopsForActivity(currentActivity());
for (var j = 0; j < all.length; j++) {
    var d = all[j];
    d.wallpaperPlugin = 'org.kde.image';
    d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    d.writeConfig("Image", "file:///usr/share/wallpapers/Win11OS-dark");
}
