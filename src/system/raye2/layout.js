// Windows 11 style taskbar with Raye Linux's shell: Start and the taskbar
// (with its search box) centred, tray, Quick Settings and clock on the right.
var panel = new Panel
panel.location = "bottom"
panel.height = 48
panel.floating = false

// no spacers: the Raye Start widget itself leaves the room that centres the group
// far left: weather and widgets, as in Windows 11
panel.addWidget("org.win11.widgets")

var start = panel.addWidget("org.raye.start")
// the Windows key opens Start
start.globalShortcut = "Meta"

panel.addWidget("org.raye.taskbar")

var tray = panel.addWidget("org.kde.plasma.systemtray")

panel.addWidget("org.win11.inputbuttons")

panel.addWidget("org.raye.quicksettings")
panel.addWidget("org.win11.batterytext")

// network, volume and battery are shown by the Quick Settings button
var id = tray.readConfig("SystrayContainmentId", "");
var box = id ? desktopById(parseInt(id, 10)) : tray;
if (box) {
    box.currentConfigGroup = ["General"];
    box.writeConfig("hiddenItems", ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume",
        "org.kde.plasma.battery", "org.kde.plasma.bluetooth", "org.kde.plasma.brightness",
        "org.kde.plasma.mediacontroller", "org.kde.kdeconnect", "org.kde.plasma.keyboardlayout",
        "org.raye.touchkeyboard", "org.kde.kscreen", "org.kde.plasma.clipboard", "org.kde.plasma.devicenotifier",
        "org.kde.plasma.printmanager", "org.kde.plasma.cameraindicator"]);
}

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

var all = desktopsForActivity(currentActivity());
for (var j = 0; j < all.length; j++) {
    var d = all[j];
    d.wallpaperPlugin = 'org.kde.image';
    d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    d.writeConfig("Image", "file:///usr/share/wallpapers/Win11OS-dark");
}
