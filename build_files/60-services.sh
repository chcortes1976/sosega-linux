#!/usr/bin/env bash
set -euo pipefail

CTX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=00-common.sh
source "${CTX_DIR}/00-common.sh"

log_step "Enabling background atomic updates and desktop hardware services"
for unit in \
    bootc-fetch-apply-updates.timer \
    flatpak-preinstall.service \
    cups.socket \
    bluetooth.service; do
    if systemctl list-unit-files "${unit}" >/dev/null 2>&1 || \
       [[ -f "/usr/lib/systemd/system/${unit}" ]]; then
        systemctl enable "${unit}" || echo "WARN: Could not enable ${unit}"
    else
        echo "INFO: Unit ${unit} not present on this image; skipping."
    fi
done

log_step "Masking legacy systemd-remount-fs.service (composefs root)"
ln -sf /dev/null /etc/systemd/system/systemd-remount-fs.service
