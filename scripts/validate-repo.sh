#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${REPO_ROOT}"

echo "=== [1/7] Validación sintáctica de scripts Bash ==="
mapfile -t SH_FILES < <(find build_files live-env scripts -name '*.sh' | sort)
for f in "${SH_FILES[@]}"; do
    bash -n "${f}"
    echo "  OK bash -n: ${f}"
done

if command -v shellcheck >/dev/null 2>&1; then
    shellcheck -S warning "${SH_FILES[@]}"
    echo "  OK shellcheck"
else
    echo "  SKIP shellcheck (no instalado)"
fi

echo "=== [2/7] Validación sintáctica de Python ==="
PY_FILES=(
    scripts/generate-branding.py
    system_files/usr/lib/sosega/core.py
    system_files/usr/bin/sosega-welcome
    system_files/usr/bin/sosega-capture
    system_files/usr/bin/sosega-focus
    system_files/usr/bin/sosega-dev-mode
    system_files/usr/bin/sosega-catalog-install
    tests/test_sosega_apps.py
)
python3 -m py_compile "${PY_FILES[@]}"
echo "  OK py_compile (${#PY_FILES[@]} archivos)"

echo "=== [3/7] Pruebas unitarias (pytest) ==="
if command -v pytest >/dev/null 2>&1; then
    pytest -q tests/
else
    python3 -m unittest discover -s tests -v
fi

echo "=== [4/7] Validación de extensión GNOME 51 (JS ESM + metadata) ==="
if command -v node >/dev/null 2>&1; then
    node --input-type=module --check < system_files/usr/share/gnome-shell/extensions/sosega-calm@sosega.linux/extension.js
    echo "  OK node --check extension.js"
else
    echo "  SKIP node (no instalado)"
fi

echo "=== [5/7] Validación JSON, XML y archivos .desktop ==="
python3 - <<'PY'
import configparser
import json
import xml.etree.ElementTree as ET
from pathlib import Path

json_files = [
    Path("system_files/usr/share/gnome-shell/extensions/sosega-calm@sosega.linux/metadata.json"),
    Path("system_files/usr/lib64/firefox/distribution/policies.json"),
    Path("system_files/etc/firefox/policies/policies.json"),
]
for jf in json_files:
    data = json.loads(jf.read_text(encoding="utf-8"))
    if jf.name == "metadata.json":
        assert "51" in data["shell-version"], f"GNOME 51 missing in {jf}"
    print(f"  OK JSON: {jf}")

xml_files = [
    Path("system_files/usr/share/gnome-shell/extensions/sosega-calm@sosega.linux/schemas/org.gnome.shell.extensions.sosega-calm.gschema.xml"),
    Path("system_files/usr/share/gnome-background-properties/sosega.xml"),
    Path("system_files/usr/share/icons/hicolor/scalable/apps/sosega-logo-icon.svg"),
    Path("system_files/usr/share/backgrounds/sosega/sosega-bosque-dark.svg"),
    Path("system_files/usr/share/backgrounds/sosega/sosega-bosque-light.svg"),
]
for xf in xml_files:
    ET.parse(xf)
    print(f"  OK XML: {xf}")

for df in sorted(Path("system_files").rglob("*.desktop")):
    cp = configparser.ConfigParser(interpolation=None)
    cp.read(df, encoding="utf-8")
    assert "Desktop Entry" in cp, f"Missing [Desktop Entry] in {df}"
    for req in ("Type", "Name", "Exec"):
        assert cp["Desktop Entry"].get(req), f"Missing {req} in {df}"
    print(f"  OK desktop: {df}")

# Validate PNG assets exist and have valid PNG signature
for png in [
    Path("system_files/usr/share/pixmaps/sosega-logo-light.png"),
    Path("system_files/usr/share/pixmaps/sosega-logo-dark.png"),
    Path("system_files/usr/share/pixmaps/sosega-watermark.png"),
    Path("system_files/usr/share/backgrounds/sosega/sosega-bosque-dark.png"),
    Path("system_files/usr/share/backgrounds/sosega/sosega-bosque-light.png"),
]:
    header = png.read_bytes()[:8]
    assert header == b"\x89PNG\r\n\x1a\n", f"Invalid PNG header: {png}"
    print(f"  OK PNG: {png} ({png.stat().st_size} bytes)")
PY

echo "=== [6/7] Verificación de workflows GitHub Actions YAML ==="
python3 - <<'PY'
from pathlib import Path
try:
    import yaml
    has_yaml = True
except ImportError:
    has_yaml = False

for wf in sorted(Path(".github/workflows").glob("*.yml")):
    text = wf.read_text(encoding="utf-8")
    assert "jobs:" in text and "name:" in text, f"Malformed workflow: {wf}"
    if has_yaml:
        parsed = yaml.safe_load(text)
        assert isinstance(parsed, dict) and "jobs" in parsed, f"Invalid YAML structure: {wf}"
    print(f"  OK workflow: {wf}")
PY

echo "=== [7/7] Guardrail: verificar ausencia total de Euro-Office / Nextcloud Office y presencia de ONLYOFFICE ==="
if grep -rqiE --exclude-dir=__pycache__ --exclude='90-validate.sh' 'euro[-_]?office|nextcloud[-_]?office' build_files live-env system_files docs README.md .github 2>/dev/null; then
    echo "ERROR: Se encontraron referencias inesperadas a Euro-Office / Nextcloud Office." >&2
    exit 1
fi
grep -q '^org.onlyoffice.desktopeditors$' live-env/flatpaks.list
grep -q 'org.onlyoffice.desktopeditors' system_files/etc/flatpak/preinstall.d/sosega.preinstall
echo "  OK ONLYOFFICE presente y 0 referencias a Euro-Office"

echo "=== TODAS LAS VALIDACIONES LOCALES PASARON EXITOSAMENTE ==="
