# SOSEGA Linux 45 (Fedora Remix)

Distribución Linux basada en **Fedora 45 Atomic (`bootc` / OCI)** con **GNOME 51**, diseñada especialmente para adultos con **TDAH** bajo una filosofía de **Calma Estructurada** y paleta visual **Bosque y Piedra**.

> [!IMPORTANT]
> **Transparencia: proyecto en desarrollo y construido con agentes de IA**
>
> - **Estado actual — En desarrollo (pre-release):** SOSEGA Linux está aún en proceso activo de desarrollo y pruebas. Puede contener errores o cambios importantes entre versiones; recomendamos probarla primero en máquina virtual o USB en vivo y mantener copias de seguridad antes de usarla como sistema principal.
> - **Construida con agentes de IA:** fue diseñada, escrita y empaquetada mediante **agentes de inteligencia artificial** bajo dirección y supervisión humana. No queremos engañar a quienes prefieren proyectos hechos 100 % a mano ni a quienes rechazan productos cerrados con IA: todo el código, recetas y workflows de compilación son públicos, reproducibles y auditables aquí, y **el sistema instalado no ejecuta ninguna IA cerrada, modelos propietarios ni telemetría en tu equipo**. Más detalles en [TRANSPARENCIA-IA.md](TRANSPARENCIA-IA.md).

## Pilares de diseño

- **Ceguera temporal (*Time Blindness*)**: extensión nativa GNOME 51 `sosega-calm@sosega.linux` con temporizador visual Pomodoro en la barra superior (`15 / 25 / 45 min` + pausas suaves).
- **Modo Enfoque de 1 clic (`Super+Shift+F`)**: activa No Molestar, filtro opcional de **Escala de grises** nativa en Wayland y acceso rápido a **Blanket** (ruido marrón).
- **Captura rápida (`Super+Shift+N`)**: ventana GTK4 flotante que guarda ideas con hora y etiqueta directamente en `~/Documentos/Sosega-Notas/Inbox/YYYY-MM-DD.md` (compatible con **Obsidian**).
- **Firefox preconfigurado para TDAH**: uBlock Origin, pestañas verticales y grupos de pestañas, sin feeds/noticias/Pocket/telemetría y página de inicio minimalista local.
- **Suite curada sin duplicados**: **ONLYOFFICE Desktop Editors**, **Obsidian**, **Super Productivity**, **Planify**, **Blanket** y **Papers**.
- **Perfil híbrido**: simple por defecto, con **Modo Técnico / Desarrollador de 1 clic** (VS Code, Ptyxis + Starship y contenedor Distrobox `dev`).
- **Dos variantes desde el inicio**:
  - `SOSEGA-Linux-45-standard-x86_64.iso` (AMD / Intel + UEFI Secure Boot nativo).
  - `SOSEGA-Linux-45-nvidia-x86_64.iso` (drivers NVIDIA abiertos precompilados y firmados mediante `akmods-nvidia-open:main-45`).
- **Inmutable y a prueba de fallos**: actualizaciones atómicas silenciosas (`bootc`) con *rollback* instantáneo.

## Guía rápida paso a paso

Consulta la guía completa en español en [docs/GUIA-CREACION-Y-USO.md](docs/GUIA-CREACION-Y-USO.md).

> [!WARNING]
> **Importante al grabar el USB (Ventoy y modo DD):**
> - **Método recomendado:** **Fedora Media Writer**, **Balena Etcher**, **Rufus en modo imagen DD** (no modo ISO) o `dd` (`bs=4M status=progress oflag=sync`).
> - **Ventoy:** las versiones anteriores a `1.1.18` fallan al arrancar ISOs de **Fedora 45** (`Dracut 110+` movió `/lib/dracut/hooks` a `/var/lib/dracut/hooks`, provocando `Warning: /dev/ventoy does not exist`). Si usas Ventoy, actualiza a **Ventoy 1.1.19+** y, si el arranque normal falla, elige **«Boot in grub2 mode»**.

### Comandos principales

```bash
./scripts/validate-repo.sh      # Validar código, JSON/XML, extensión GNOME 51 y tests
just build-all                  # Compilar ambas imágenes .ISO localmente (Linux o WSL2 + Podman)
just test-iso standard          # Probar la .ISO en QEMU (UEFI)
```

---

*Aviso legal: SOSEGA Linux es un **Fedora Remix** independiente que utiliza `generic-logos` y marca propia en cumplimiento con las guías de marca de Fedora. No está afiliado ni respaldado por el Proyecto Fedora ni por Red Hat.*
