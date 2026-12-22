// Vanta panel layout.
// Bottom panel, start menu (Kickoff) at the bottom left, icon-only task bar,
// system tray, digital clock and "show desktop" at the right.
// The user can move, resize and edit this panel at any time in Edit Mode.
var panel = new Panel
var panelScreen = panel.screen

// Same height as the Breeze default panel: a comfortable, even number.
panel.height = 2 * Math.floor(gridUnit * 2.5 / 2)

// Keep the panel a sensible width on very wide monitors.
const maximumAspectRatio = 21 / 9;
if (panel.formFactor === "horizontal") {
    const geo = screenGeometry(panelScreen);
    const maximumWidth = Math.ceil(geo.height * maximumAspectRatio);

    if (geo.width > maximumWidth) {
        panel.alignment = "center";
        panel.minimumLength = maximumWidth;
        panel.maximumLength = maximumWidth;
    }
}

panel.addWidget("org.kde.plasma.kickoff")
panel.addWidget("org.kde.plasma.pager")
panel.addWidget("org.kde.plasma.icontasks")
panel.addWidget("org.kde.plasma.marginsseparator")
panel.addWidget("org.kde.plasma.systemtray")
panel.addWidget("org.kde.plasma.digitalclock")
panel.addWidget("org.kde.plasma.showdesktop")
