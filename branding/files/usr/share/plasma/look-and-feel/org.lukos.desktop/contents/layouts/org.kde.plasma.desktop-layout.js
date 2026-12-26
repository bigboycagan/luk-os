for (const desktop of desktopsForActivity(currentActivity())) {
    desktop.wallpaperPlugin = "org.kde.image";
    desktop.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktop.writeConfig("Image", "file:///usr/share/wallpapers/LukOS");
}

// Until the LUK OS taskbar exists, this arranges Plasma's own widgets.
const taskbar = new Panel;
taskbar.location = "bottom";
taskbar.height = 2 * Math.ceil(gridUnit * 2.6 / 2);
taskbar.floating = true;

const launcher = taskbar.addWidget("org.kde.plasma.kickoff");
launcher.currentConfigGroup = ["General"];
launcher.writeConfig("icon", "luk-os-logo");
launcher.currentConfigGroup = ["Shortcuts"];
launcher.writeConfig("global", "Alt+F1");

const tasks = taskbar.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", [
    "preferred://filemanager",
    "preferred://browser",
    "applications:steam.desktop",
    "applications:org.kde.konsole.desktop",
]);

taskbar.addWidget("org.kde.plasma.systemtray");
taskbar.addWidget("org.kde.plasma.digitalclock");
