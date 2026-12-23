#!/usr/bin/env bash
set -euo pipefail

CTX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=00-common.sh
source "${CTX_DIR}/00-common.sh"

FEDORA_VERSION="${FEDORA_VERSION:-45}"

log_step "Applying SOSEGA Linux system_files overlay"
cp -a "${CTX_DIR}/system_files/." /

log_step "Writing /usr/lib/os-release (Fedora Remix compliant)"
cat > /usr/lib/os-release <<EOF
NAME="SOSEGA Linux"
VERSION="${FEDORA_VERSION} (Bosque y Piedra)"
RELEASE_TYPE=stable
ID=sosega
ID_LIKE="fedora"
VERSION_ID=${FEDORA_VERSION}
VERSION_CODENAME="Bosque"
PLATFORM_ID="platform:f${FEDORA_VERSION}"
PRETTY_NAME="SOSEGA Linux ${FEDORA_VERSION} (Fedora Remix)"
ANSI_COLOR="0;38;2;122;154;126"
LOGO=sosega-logo-icon
CPE_NAME="cpe:/o:sosega:sosega_linux:${FEDORA_VERSION}"
HOME_URL="https://github.com/chcortes1976/sosega-linux"
SUPPORT_URL="https://github.com/chcortes1976/sosega-linux/issues"
BUG_REPORT_URL="https://github.com/chcortes1976/sosega-linux/issues"
VARIANT="Bosque y Piedra"
VARIANT_ID=sosega
OSTREE_VERSION='${FEDORA_VERSION}'
EOF

ln -sfn ../usr/lib/os-release /etc/os-release

log_step "Installing About panel wordmarks and Plymouth watermark"
mkdir -p /usr/share/pixmaps
cp -f /usr/share/pixmaps/sosega-logo-light.png /usr/share/pixmaps/fedora_logo_med.png
cp -f /usr/share/pixmaps/sosega-logo-dark.png /usr/share/pixmaps/fedora_whitelogo_med.png
cp -f /usr/share/pixmaps/sosega-logo-light.png /usr/share/pixmaps/fedora_logo.png
cp -f /usr/share/pixmaps/sosega-logo-dark.png /usr/share/pixmaps/fedora_whitelogo.png

if [[ -d /usr/share/plymouth/themes/spinner ]]; then
    cp -f /usr/share/pixmaps/sosega-watermark.png /usr/share/plymouth/themes/spinner/watermark.png
fi

log_step "Configuring default locale (es_CL.UTF-8), keyboard (la-latin1), and timezone (America/Santiago)"
cat > /etc/locale.conf <<'EOF'
LANG=es_CL.UTF-8
LC_ALL=es_CL.UTF-8
EOF

cat > /etc/vconsole.conf <<'EOF'
KEYMAP=la-latin1
FONT=eurlatgr
EOF

if [[ -f /usr/share/zoneinfo/America/Santiago ]]; then
    ln -sfn /usr/share/zoneinfo/America/Santiago /etc/localtime
fi

# Refresh icon cache if tool exists
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t /usr/share/icons/hicolor || true
fi
