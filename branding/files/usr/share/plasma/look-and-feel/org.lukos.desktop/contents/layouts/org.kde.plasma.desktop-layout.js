for (const desktop of desktopsForActivity(currentActivity())) {
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", "file:///usr/share/wallpapers/LukOS");
}

const taskbar = new Panel;
taskbar.location = "bottom";
taskbar.height = 2 * Math.ceil(gridUnit * 2.6 / 2);
taskbar.floating = true;

const launcher = taskbar.addWidget("org.lukos.launcher");
launcher.globalShortcut = "Alt+F1";

const tasks = taskbar.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", [
    "preferred://filemanager",
    "preferred://browser",
    "applications:steam.desktop",
    "applications:org.lukos.store.desktop",
    "applications:org.kde.konsole.desktop",
]);

// The tray keeps the icons of applications. Quick settings replaces these:
const replaced = ["battery", "bluetooth", "brightness", "networkmanagement", "volume"].map(
    name => `org.kde.plasma.${name}`);
const tray = taskbar.addWidget("org.kde.plasma.systemtray");
tray.currentConfigGroup = ["General"];
const read = key => String(tray.readConfig(key, "")).split(",").filter(Boolean);
// The tray turns on every widget that it does not know yet.
tray.writeConfig("knownItems", [...new Set([...read("knownItems"), ...replaced])]);
tray.writeConfig("extraItems", read("extraItems").filter(name => !replaced.includes(name)));

const quickSettings = taskbar.addWidget("org.lukos.quicksettings");
quickSettings.globalShortcut = "Meta+A";

taskbar.addWidget("org.kde.plasma.digitalclock");
