"""Pure, testable business logic for SOSEGA Linux native ADHD utilities."""

from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Optional, Tuple

INBOX_REL_PATH = Path("Documentos/Sosega-Notas/Inbox")
ONBOARDING_MARKER_REL = Path(".config/sosega/onboarding-done")
LIVE_SESSION_MARKER = Path("/etc/sosega-live-session")
EXT_SCHEMA = "org.gnome.shell.extensions.sosega-calm"
NOTIF_SCHEMA = "org.gnome.desktop.notifications"
INTERFACE_SCHEMA = "org.gnome.desktop.interface"


@dataclass(frozen=True)
class CatalogApp:
    key: str
    name: str
    flatpak_id: str
    summary: str
    preinstalled: bool = False


CURATED_CATALOG: Tuple[CatalogApp, ...] = (
    CatalogApp(
        key="onlyoffice",
        name="ONLYOFFICE Desktop Editors",
        flatpak_id="org.onlyoffice.desktopeditors",
        summary="Suite de oficina offline compatible con DOCX, XLSX, PPTX y PDF.",
        preinstalled=True,
    ),
    CatalogApp(
        key="obsidian",
        name="Obsidian",
        flatpak_id="md.obsidian.Obsidian",
        summary="Segundo cerebro en Markdown conectado con Captura rápida.",
        preinstalled=True,
    ),
    CatalogApp(
        key="super-productivity",
        name="Super Productivity",
        flatpak_id="com.super_productivity.SuperProductivity",
        summary="Tareas con timeboxing, bloques de tiempo y Pomodoro.",
        preinstalled=True,
    ),
    CatalogApp(
        key="planify",
        name="Planify",
        flatpak_id="io.github.alainm23.planify",
        summary="Lista de tareas limpia e integrable con Todoist / Nextcloud.",
        preinstalled=True,
    ),
    CatalogApp(
        key="blanket",
        name="Blanket",
        flatpak_id="com.rafaelmardojai.Blanket",
        summary="Sonido ambiente (ruido marrón, lluvia y calma) para enfocarse.",
        preinstalled=True,
    ),
    CatalogApp(
        key="papers",
        name="Papers (Visor PDF)",
        flatpak_id="org.gnome.Papers",
        summary="Lector PDF rápido y minimalista.",
        preinstalled=True,
    ),
    CatalogApp(
        key="joplin",
        name="Joplin",
        flatpak_id="net.cozic.joplin_desktop",
        summary="Notas open-source organizadas en cuadernos simples (opcional).",
        preinstalled=False,
    ),
    CatalogApp(
        key="logseq",
        name="Logseq",
        flatpak_id="com.logseq.Logseq",
        summary="Notas open-source en formato diario/outliner (opcional).",
        preinstalled=False,
    ),
    CatalogApp(
        key="zen",
        name="Zen Browser",
        flatpak_id="app.zen_browser.zen",
        summary="Navegador con espacios de trabajo verticales y modo compacto (opcional).",
        preinstalled=False,
    ),
    CatalogApp(
        key="vscode",
        name="Visual Studio Code",
        flatpak_id="com.visualstudio.code",
        summary="Editor para el Modo Técnico / Desarrollador (opcional).",
        preinstalled=False,
    ),
)


def catalog_by_key() -> Dict[str, CatalogApp]:
    return {app.key: app for app in CURATED_CATALOG}


def resolve_catalog_app(identifier: str) -> Optional[CatalogApp]:
    needle = identifier.strip()
    if not needle:
        return None
    for app in CURATED_CATALOG:
        if app.key == needle.lower() or app.flatpak_id == needle:
            return app
    return None


def inbox_note_path(home: Path, when: Optional[datetime] = None) -> Path:
    now = when or datetime.now()
    return home / INBOX_REL_PATH / f"{now.strftime('%Y-%m-%d')}.md"


def format_capture_entry(text: str, tag: str = "", when: Optional[datetime] = None) -> str:
    cleaned = " ".join(text.strip().splitlines()).strip()
    if not cleaned:
        raise ValueError("El texto de captura rápida no puede estar vacío.")

    now = when or datetime.now()
    timestamp = now.strftime("%H:%M")
    tag_clean = tag.strip()
    if tag_clean and not tag_clean.startswith("#"):
        tag_clean = f"#{tag_clean}"
    suffix = f" {tag_clean}" if tag_clean else ""
    return f"- [ ] {timestamp} {cleaned}{suffix}\n"


def append_quick_capture(
    home: Path,
    text: str,
    tag: str = "",
    when: Optional[datetime] = None,
) -> Path:
    now = when or datetime.now()
    note_file = inbox_note_path(home, now)
    note_file.parent.mkdir(parents=True, exist_ok=True)

    entry = format_capture_entry(text, tag=tag, when=now)
    is_new = not note_file.exists() or note_file.stat().st_size == 0
    with note_file.open("a", encoding="utf-8") as handle:
        if is_new:
            handle.write(f"# Captura rápida — {now.strftime('%Y-%m-%d')}\n\n")
        handle.write(entry)
    return note_file


def build_focus_gsettings_commands(
    focus_mode: bool,
    grayscale: Optional[bool] = None,
) -> List[List[str]]:
    cmds = [
        ["gsettings", "set", EXT_SCHEMA, "focus-mode", "true" if focus_mode else "false"],
        ["gsettings", "set", NOTIF_SCHEMA, "show-banners", "false" if focus_mode else "true"],
    ]
    if grayscale is not None:
        cmds.append(
            ["gsettings", "set", EXT_SCHEMA, "grayscale-enabled", "true" if grayscale else "false"]
        )
    return cmds


def should_autostart_welcome(
    home: Path,
    live_marker: Path = LIVE_SESSION_MARKER,
) -> bool:
    if live_marker.exists():
        return False
    marker = home / ONBOARDING_MARKER_REL
    return not marker.exists()


def mark_onboarding_done(home: Path) -> Path:
    marker = home / ONBOARDING_MARKER_REL
    marker.parent.mkdir(parents=True, exist_ok=True)
    marker.write_text(f"completed={datetime.now().isoformat(timespec='seconds')}\n", encoding="utf-8")
    return marker


def build_starship_config() -> str:
    return """# SOSEGA Linux — Prompt Starship (Paleta Bosque y Piedra)
add_newline = false
format = "$directory$git_branch$git_status$character"

[directory]
style = "bold #7A9A7E"
truncation_length = 3

[git_branch]
symbol = " "
style = "#D4A373"

[git_status]
style = "#A3BFA6"

[character]
success_symbol = "[❯](#7A9A7E)"
error_symbol = "[❯](#D4A373)"
"""
