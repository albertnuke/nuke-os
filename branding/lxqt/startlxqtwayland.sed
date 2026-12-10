# LXQt's session start script: finish a layout reset before labwc starts the desktop.
/^ *exec \$COMPOSITOR -C \$XDG_CONFIG_HOME\/labwc -S lxqt-session$/i\
    /usr/lib/nukeos/finish-layout-reset || true   # Nuke OS: "Reset desktop layout" in Settings
