"""Unit tests for SOSEGA Linux native ADHD utilities (core.py)."""

from __future__ import annotations

import importlib.util
from datetime import datetime
from pathlib import Path
import tempfile
import unittest


CORE_PATH = Path(__file__).resolve().parent.parent / "system_files/usr/lib/sosega/core.py"
SPEC = importlib.util.spec_from_file_location("sosega_core", CORE_PATH)
assert SPEC and SPEC.loader
core = importlib.util.module_from_spec(SPEC)
import sys
sys.modules["sosega_core"] = core
SPEC.loader.exec_module(core)


class TestSosegaCore(unittest.TestCase):
    def test_append_quick_capture_creates_daily_markdown_and_appends(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            when1 = datetime(2026, 12, 23, 9, 15)
            when2 = datetime(2026, 12, 23, 14, 5)

            p1 = core.append_quick_capture(home, "Comprar cuaderno de puntos", tag="tarea", when=when1)
            p2 = core.append_quick_capture(home, "Llamar al dentista\npor la tarde", tag="#pendiente", when=when2)

            self.assertEqual(p1, p2)
            self.assertTrue(p1.exists())
            content = p1.read_text(encoding="utf-8")
            self.assertIn("# Captura rápida — 2026-12-23", content)
            self.assertIn("- [ ] 09:15 Comprar cuaderno de puntos #tarea\n", content)
            self.assertIn("- [ ] 14:05 Llamar al dentista por la tarde #pendiente\n", content)

    def test_format_capture_rejects_blank(self) -> None:
        with self.assertRaises(ValueError):
            core.format_capture_entry("   \n  ")

    def test_focus_mode_commands(self) -> None:
        cmds_on = core.build_focus_gsettings_commands(True, grayscale=True)
        self.assertEqual(
            cmds_on,
            [
                ["gsettings", "set", core.EXT_SCHEMA, "focus-mode", "true"],
                ["gsettings", "set", core.NOTIF_SCHEMA, "show-banners", "false"],
                ["gsettings", "set", core.EXT_SCHEMA, "grayscale-enabled", "true"],
            ],
        )

        cmds_off = core.build_focus_gsettings_commands(False, grayscale=None)
        self.assertEqual(len(cmds_off), 2)
        self.assertEqual(cmds_off[1][-1], "true")

    def test_catalog_contains_onlyoffice_and_no_euro_office(self) -> None:
        keys = {app.key for app in core.CURATED_CATALOG}
        ids = {app.flatpak_id for app in core.CURATED_CATALOG}

        self.assertIn("onlyoffice", keys)
        self.assertIn("org.onlyoffice.desktopeditors", ids)
        self.assertIn("md.obsidian.Obsidian", ids)
        self.assertIn("com.super_productivity.SuperProductivity", ids)
        self.assertIn("io.github.alainm23.planify", ids)
        self.assertIn("com.rafaelmardojai.Blanket", ids)

        for app in core.CURATED_CATALOG:
            self.assertNotIn("euro", app.key.lower())
            self.assertNotIn("euro", app.name.lower())
            self.assertNotIn("nextcloud-office", app.flatpak_id.lower())

        self.assertEqual(core.resolve_catalog_app("joplin").flatpak_id, "net.cozic.joplin_desktop")
        self.assertIsNone(core.resolve_catalog_app("no-existe"))

    def test_onboarding_autostart_respects_live_and_marker(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "user"
            home.mkdir()
            live_marker = Path(tmp) / "live-session"

            self.assertTrue(core.should_autostart_welcome(home, live_marker=live_marker))

            live_marker.write_text("", encoding="utf-8")
            self.assertFalse(core.should_autostart_welcome(home, live_marker=live_marker))

            live_marker.unlink()
            core.mark_onboarding_done(home)
            self.assertFalse(core.should_autostart_welcome(home, live_marker=live_marker))

    def test_starship_config_uses_bosque_palette(self) -> None:
        cfg = core.build_starship_config()
        self.assertIn("#7A9A7E", cfg)
        self.assertIn("#D4A373", cfg)


if __name__ == "__main__":
    unittest.main()
