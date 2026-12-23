#!/usr/bin/env bash
set -euo pipefail

CTX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=00-common.sh
source "${CTX_DIR}/00-common.sh"

log_step "Setting executable permissions on SOSEGA native apps and scripts"
chmod 0755 \
    /usr/bin/sosega-welcome \
    /usr/bin/sosega-capture \
    /usr/bin/sosega-focus \
    /usr/bin/sosega-dev-mode \
    /usr/bin/sosega-catalog-install

chmod 0644 /usr/lib/sosega/core.py

log_step "Verifying ujust extension file (60-custom.just), Flatpak preinstall.d, and Obsidian skel"
test -f /usr/share/ublue-os/just/60-custom.just
test -f /etc/flatpak/preinstall.d/sosega.preinstall
test -f /etc/skel/Documentos/Sosega-Notas/Inbox/Bienvenida.md
test -f /etc/xdg/autostart/sosega-welcome.desktop
