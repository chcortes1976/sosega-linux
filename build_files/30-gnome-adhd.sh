#!/usr/bin/env bash
set -euo pipefail

CTX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=00-common.sh
source "${CTX_DIR}/00-common.sh"

EXT_DIR="/usr/share/gnome-shell/extensions/sosega-calm@sosega.linux"

log_step "Compiling sosega-calm@sosega.linux GNOME Shell extension schema"
glib-compile-schemas "${EXT_DIR}/schemas"

# Use Atkinson Hyperlegible when installed; otherwise fall back cleanly to Adwaita Sans
UI_FONT="Adwaita Sans 11"
if fc-list : family 2>/dev/null | grep -i "Atkinson Hyperlegible" >/dev/null; then
    UI_FONT="Atkinson Hyperlegible 11"
fi
echo "Selected default UI font: ${UI_FONT}"

log_step "Writing zz1-sosega.gschema.override (Calma Estructurada + Bosque y Piedra)"
cat > /usr/share/glib-2.0/schemas/zz1-sosega.gschema.override <<EOF
[org.gnome.desktop.interface]
color-scheme='prefer-dark'
accent-color='green'
font-name='${UI_FONT}'
document-font-name='${UI_FONT}'
clock-show-weekday=true
enable-hot-corners=false

[org.gnome.desktop.background]
picture-uri='file:///usr/share/backgrounds/sosega/sosega-bosque-light.png'
picture-uri-dark='file:///usr/share/backgrounds/sosega/sosega-bosque-dark.png'
picture-options='zoom'

[org.gnome.desktop.screensaver]
picture-uri='file:///usr/share/backgrounds/sosega/sosega-bosque-dark.png'
picture-options='zoom'

[org.gnome.settings-daemon.plugins.color]
night-light-enabled=true
night-light-temperature=uint32 3700

[org.gnome.desktop.peripherals.touchpad]
tap-to-click=true

[org.gnome.desktop.input-sources]
sources=[('xkb', 'latam')]

[org.gnome.shell]
enabled-extensions=['sosega-calm@sosega.linux']
favorite-apps=['firefox.desktop', 'org.onlyoffice.desktopeditors.desktop', 'md.obsidian.Obsidian.desktop', 'com.super_productivity.SuperProductivity.desktop', 'com.rafaelmardojai.Blanket.desktop', 'sosega-welcome.desktop', 'org.gnome.Nautilus.desktop']
EOF

log_step "Compiling system GLib schemas"
glib-compile-schemas /usr/share/glib-2.0/schemas

log_step "Updating dconf distro database (keybindings & extension defaults)"
dconf update
