#!/usr/bin/env bash
set -euo pipefail

CTX_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=00-common.sh
source "${CTX_DIR}/00-common.sh"

log_step "Installing core desktop, Spanish localization, printing, and CLI packages"
dnf5 -y install --setopt=install_weak_deps=False --skip-unavailable \
    firefox \
    python3-gobject \
    gtk4 \
    libadwaita \
    ptyxis \
    gnome-tweaks \
    glibc-langpack-es \
    langpacks-es \
    hunspell-es \
    cups \
    system-config-printer \
    bluez \
    sane-backends \
    git \
    ripgrep \
    fd-find \
    bat \
    jq \
    fzf \
    tmux \
    just \
    podman \
    distrobox

log_step "Installing high-legibility ADHD-friendly fonts (Atkinson Hyperlegible)"
if ! dnf5 -y install --setopt=install_weak_deps=False atkinson-hyperlegible-fonts; then
    echo "INFO: atkinson-hyperlegible-fonts not found in repo, trying google-fonts / fallback download"
    mkdir -p /usr/share/fonts/sosega
    for weight in Regular Bold Italic BoldItalic; do
        url="https://github.com/googlefonts/atkinson-hyperlegible/raw/main/fonts/ttf/AtkinsonHyperlegible-${weight}.ttf"
        retry_curl "${url}" "/usr/share/fonts/sosega/AtkinsonHyperlegible-${weight}.ttf" || \
            echo "WARN: Could not download AtkinsonHyperlegible-${weight}.ttf; system font fallback will be used."
    done
    fc-cache -f /usr/share/fonts/sosega || true
fi

log_step "Installing Starship prompt (for 1-click Developer Mode)"
if ! command -v starship >/dev/null 2>&1; then
    TMP_STARSHIP="$(mktemp -d)"
    if retry_curl "https://github.com/starship/starship/releases/latest/download/starship-x86_64-unknown-linux-gnu.tar.gz" "${TMP_STARSHIP}/starship.tar.gz"; then
        tar -xzf "${TMP_STARSHIP}/starship.tar.gz" -C "${TMP_STARSHIP}"
        install -m 0755 "${TMP_STARSHIP}/starship" /usr/bin/starship
    else
        echo "WARN: Could not fetch starship binary; Developer Mode will skip Starship prompt setup if missing."
    fi
    rm -rf "${TMP_STARSHIP}"
fi

log_step "Ensuring Flatpak remote configuration points to Flathub"
mkdir -p /etc/flatpak/remotes.d
if [[ ! -f /etc/flatpak/remotes.d/flathub.flatpakrepo ]]; then
    retry_curl "https://dl.flathub.org/repo/flathub.flatpakrepo" /etc/flatpak/remotes.d/flathub.flatpakrepo || \
        echo "WARN: Could not prefetch flathub.flatpakrepo during base build."
fi

log_step "Cleaning dnf5 cache"
dnf5 clean all
