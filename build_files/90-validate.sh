#!/usr/bin/env bash
set -euo pipefail

CTX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=00-common.sh
source "${CTX_DIR}/00-common.sh"

log_step "Running in-image build quality gates"

# 1. Identity check
grep -q '^ID=sosega$' /usr/lib/os-release
grep -q 'SOSEGA Linux' /usr/lib/os-release
test -L /etc/os-release

# 2. Branding assets check
test -s /usr/share/pixmaps/sosega-logo-light.png
test -s /usr/share/pixmaps/sosega-logo-dark.png
test -s /usr/share/pixmaps/fedora_logo_med.png
test -s /usr/share/pixmaps/fedora_whitelogo_med.png
test -s /usr/share/backgrounds/sosega/sosega-bosque-dark.png
test -s /usr/share/backgrounds/sosega/sosega-bosque-light.png

# 3. GNOME 51 extension check
EXT_DIR="/usr/share/gnome-shell/extensions/sosega-calm@sosega.linux"
python3 - <<PY
import json
from pathlib import Path
meta = json.loads(Path("${EXT_DIR}/metadata.json").read_text(encoding="utf-8"))
assert meta["uuid"] == "sosega-calm@sosega.linux", meta
assert "51" in meta["shell-version"], meta
PY
test -f "${EXT_DIR}/schemas/gschemas.compiled"
test -f /usr/share/glib-2.0/schemas/gschemas.compiled
test -f /etc/dconf/db/local

# 4. Python syntax verification
python3 -m py_compile \
    /usr/lib/sosega/core.py \
    /usr/bin/sosega-welcome \
    /usr/bin/sosega-capture \
    /usr/bin/sosega-focus \
    /usr/bin/sosega-dev-mode \
    /usr/bin/sosega-catalog-install

# 5. Firefox policies check
python3 -m json.tool /usr/lib64/firefox/distribution/policies.json >/dev/null
python3 -m json.tool /etc/firefox/policies/policies.json >/dev/null

# 6. Ensure NO Euro-Office references crept in
if grep -rqiE 'euro[-_]?office|nextcloud[-_]?office' /usr/share/sosega /usr/lib/sosega /etc/flatpak/preinstall.d /usr/share/ublue-os/just/60-custom.just 2>/dev/null; then
    echo "ERROR: Unexpected Euro-Office reference detected!" >&2
    exit 1
fi

# 7. Static systemd ordering-cycle check
if command -v systemd-analyze >/dev/null 2>&1; then
    SYSTEMD_OFFLINE=1 systemd-analyze verify default.target 2>&1 | tee /tmp/systemd-verify.log || true
    if grep -qi "ordering cycle" /tmp/systemd-verify.log; then
        echo "ERROR: systemd ordering cycle detected!" >&2
        exit 1
    fi
fi

echo "All SOSEGA Linux build validation gates passed."
