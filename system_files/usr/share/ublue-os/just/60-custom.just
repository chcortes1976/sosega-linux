# SOSEGA Linux 45 — Recetas ujust (cargado vía import? desde 00-entry.just)

# Activa el Modo Técnico / Desarrollador (VS Code, Starship, Distrobox dev)
sosega-dev-mode:
    /usr/bin/sosega-dev-mode

# Abre el asistente y Catálogo TDAH (Centro SOSEGA)
sosega-welcome:
    /usr/bin/sosega-welcome

# Instala una app opcional del catálogo TDAH (joplin | logseq | zen | vscode)
sosega-catalog app:
    /usr/bin/sosega-catalog-install "{{app}}"

# Registra la clave MOK oficial de Universal Blue para Secure Boot (variante NVIDIA)
sosega-enroll-secureboot:
    #!/usr/bin/env bash
    set -euo pipefail
    KEY="/usr/share/ublue-os/sb_pubkey.der"
    if [[ ! -f "${KEY}" ]]; then
        echo "Descargando clave pública oficial de Universal Blue..."
        sudo mkdir -p /usr/share/ublue-os
        sudo curl -fsSL "https://github.com/ublue-os/akmods/raw/main/certs/public_key.der" -o "${KEY}"
    fi
    echo "Al reiniciar se abrirá MOK Manager. Contraseña temporal: universalblue"
    sudo mokutil --import "${KEY}"

# Revierte el sistema operativo a la versión anterior de forma segura
sosega-rollback:
    sudo bootc rollback

# Muestra diagnóstico rápido de SOSEGA Linux
sosega-diagnostics:
    #!/usr/bin/env bash
    echo "=== OS ==="
    cat /usr/lib/os-release | grep -E '^(PRETTY_NAME|VERSION_ID|VARIANT_ID)='
    echo "=== bootc ==="
    bootc status || true
    echo "=== Flatpaks ==="
    flatpak list --app || true
    echo "=== Extension ==="
    gnome-extensions info sosega-calm@sosega.linux || true
