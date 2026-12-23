# Transparencia: SOSEGA Linux y el uso de agentes de IA

## Declaración directa

**SOSEGA Linux** fue diseñada, escrita y empaquetada mediante **agentes de inteligencia artificial** bajo dirección, criterio y supervisión humana.

## Estado actual: en desarrollo

SOSEGA Linux se encuentra actualmente en **proceso activo de desarrollo** (versión temprana / *pre-release*). Todavía no es una distribución madura de producción: puede presentar errores, detalles por pulir o cambios entre compilaciones. Recomendamos probar las imágenes `.ISO` primero en una máquina virtual o en modo Live USB y mantener respaldos antes de instalarla en un equipo principal.

## Por qué lo decimos de frente

Respetamos a la comunidad de Linux y del software libre, incluidas las personas que prefieren distribuciones creadas íntegramente a mano por equipos humanos o que desconfían de los productos cerrados con IA. No buscamos ocultar cómo se construyó este proyecto ni engañar a nadie: queremos que quien decida probar, auditar o usar SOSEGA Linux lo haga con información completa y honesta desde el primer minuto.

## Qué generó la IA en este repositorio

Bajo las decisiones de arquitectura, diseño y producto definidas por su responsable humano, los agentes de IA generaron y ajustaron:

- La estructura de compilación y empaquetado (`Containerfile`, `build_files/`, `live-env/`, `Justfile`, `scripts/` y workflows de GitHub Actions).
- La extensión nativa para GNOME 51 (`sosega-calm@sosega.linux`).
- Las utilidades GTK4/Libadwaita (`sosega-welcome`, `sosega-capture`, `sosega-focus`, `sosega-dev-mode`, `sosega-catalog-install` y `core.py`).
- Las políticas de configuración de Firefox, los ajustes de GNOME/dconf, la página de inicio local, los assets visuales generados (`scripts/generate-branding.py`) y la documentación.

## Qué corre realmente en tu PC (cero IA cerrada)

Construir el proyecto con ayuda de agentes de IA **no** significa meter IA cerrada dentro del sistema operativo:

- **Base estándar y verificable**: Fedora 45 Atomic / Universal Blue (`silverblue-main:45` y `akmods-nvidia-open:main-45`), GNOME 51, Firefox, ONLYOFFICE Desktop Editors, Obsidian, Super Productivity, Planify, Blanket y Papers.
- **Sin cajas negras**: todo el código fuente, las recetas de imagen y los workflows de CI/CD que generan las imágenes `.ISO` son públicos, legibles, reproducibles y **100 % auditables** en este repositorio.
- **Sin IA residente ni telemetría**: el sistema operativo instalado no incluye asistentes de IA propietarios, modelos cerrados en segundo plano ni envío de datos de uso.

---

Si prefieres no usar una distribución ensamblada con agentes de IA, lo entendemos completamente. Si quieres revisarla, auditar cada script, mejorarla o bifurcarla (*fork*), todo está abierto aquí.
