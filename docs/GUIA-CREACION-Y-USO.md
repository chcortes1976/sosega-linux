# Guía Paso a Paso: Crear, Probar e Instalar SOSEGA Linux 45

Esta guía está organizada en bloques cortos y verificables para que puedas obtener tus imágenes `.ISO` sin fricción.

> **Estado y transparencia:** SOSEGA Linux es un **proyecto actualmente en desarrollo** (*pre-release*): te recomendamos probarla primero en máquina virtual o USB en vivo y mantener respaldos antes de usarla como sistema diario. Además, fue construida mediante **agentes de inteligencia artificial** bajo dirección humana; todo el código y las recetas son 100 % abiertos y auditables, y no se ejecuta IA cerrada ni telemetría en tu PC. Ver [TRANSPARENCIA-IA.md](../TRANSPARENCIA-IA.md).

---

## 1. Descargar las `.ISO` generadas en GitHub Actions

1. Abre la pestaña **Releases** o **Actions → Build Live ISOs** del repositorio `chcortes1976/sosega-linux`.
2. Descarga la variante que corresponda a tu PC:
   - **AMD / Intel / laptops integradas**: `SOSEGA-Linux-45-standard-x86_64.iso`
   - **GPU NVIDIA moderna (Turing / RTX 20+)**: `SOSEGA-Linux-45-nvidia-x86_64.iso`
3. *(Si el archivo en Releases supera 2 GB, aparecerá dividido en partes `.part-aa`, `.part-ab`... junto a `reconstruir-iso.sh`)*:
   ```bash
   cat SOSEGA-Linux-45-standard-x86_64.iso.part-* > SOSEGA-Linux-45-standard-x86_64.iso
   sha256sum -c SHA256SUMS
   ```
4. Verifica que el resultado diga **`OK`** antes de grabar el USB.

---

## 2. Compilar las `.ISO` tú mismo en local (opcional)

Funciona en Linux nativo o **Windows 10/11 con WSL2 (Ubuntu 24.04)**.

### Requisitos previos
- Espacio libre en disco: **≥ 35 GB**.
- RAM recomendada: **≥ 16 GB** (en WSL2 configura `%USERPROFILE%\.wslconfig` con `memory=24GB` y `swap=8GB` para que `mksquashfs` no se quede sin memoria).
- Paquetes en tu equipo Linux/WSL2:
  ```bash
  sudo apt-get update && sudo apt-get install -y podman git qemu-system-x86 ovmf xorriso squashfs-tools
  ```

### Compilar
```bash
git clone https://github.com/chcortes1976/sosega-linux.git
cd sosega-linux

./scripts/validate-repo.sh
./scripts/build-iso-local.sh standard   # o nvidia
```
La imagen final y su suma `.sha256` quedarán en `output/`.

---

## 3. Probar la `.ISO` en Máquina Virtual antes de tocar un PC real

- **Con QEMU (incluido)**:
  ```bash
  ./scripts/test-iso-qemu.sh standard
  ```
- **Con VirtualBox / GNOME Boxes**:
  - Tipo: *Linux → Fedora (64-bit)*
  - Memoria: **4 GB a 6 GB RAM**
  - Disco virtual: **≥ 35 GB**
  - Activar **EFI / UEFI** y **aceleración 3D** (opcional).

---

## 4. Grabar la `.ISO` en un pendrive USB (≥ 8 GB)

Usa preferentemente una de estas herramientas de grabación directa:
- **Fedora Media Writer** (Windows / macOS / Linux) → *Seleccionar archivo `.iso`*.
- **Balena Etcher** (Windows / macOS / Linux).
- **Rufus** (Windows) → al preguntar, elige **«Escribir en modo imagen DD»** (no modo ISO).
- **Terminal Linux**:
  ```bash
  sudo dd if=SOSEGA-Linux-45-standard-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync
  ```
  *(reemplaza `/dev/sdX` por el dispositivo real de tu pendrive).*

> [!WARNING]
> **Compatibilidad con Ventoy:** las versiones de Ventoy anteriores a la `1.1.18` **no arrancan** ISOs basadas en **Fedora 45**, porque `Dracut 110+` movió los hooks de `/lib/dracut/hooks` a `/var/lib/dracut/hooks` (error `Warning: /dev/ventoy does not exist`). Si prefieres usar Ventoy, actualiza primero a **Ventoy 1.1.19+** y, si el arranque normal falla, prueba **«Boot in grub2 mode»**.

---

## 5. Probar en vivo e instalar en cualquier PC

1. Reinicia el PC y entra al menú de arranque (suele ser `F12`, `F11`, `F2` o `Esc`).
2. Selecciona tu USB y elige **`Probar e Instalar SOSEGA Linux 45 (En vivo)`**.
   - Si la pantalla falla con una GPU antigua, usa **`Graficos Basicos (nomodeset)`**.
3. Ya dentro del escritorio GNOME 51 puedes probar el temporizador Pomodoro, **Modo Enfoque**, **Captura rápida** y apps.
4. Cuando decidas instalar, haz clic en **`Instalar SOSEGA Linux`** en el dock o escritorio y sigue el asistente gráfico (Anaconda WebUI).
5. **Solo para equipos con GPU NVIDIA y Secure Boot activo**:
   - Al terminar la instalación, el instalador programa la clave MOK oficial de Universal Blue.
   - En el primer reinicio aparecerá la pantalla azul **MOK Manager**: elige *Enroll MOK → Continue → Yes* e ingresa la contraseña temporal **`universalblue`**.
   - Si alguna vez necesitas repetir este paso manualmente, abre una terminal y ejecuta `ujust sosega-enroll-secureboot`.

---

## 6. Uso diario y recuperación segura

- **Primer inicio**: se abrirá automáticamente **Centro SOSEGA** (4 pasos rápidos).
- **Atajos clave**:
  - `Super + Shift + N`: Captura rápida → Obsidian Inbox.
  - `Super + Shift + F`: Alternar Modo Enfoque (No Molestar + calma visual).
- **Activar Modo Técnico / Desarrollador**: desde *Centro SOSEGA → 4. Técnico* o ejecutando `ujust sosega-dev-mode`.
- **Apps opcionales de 1 clic** (Joplin, Logseq, Zen Browser): desde *Centro SOSEGA → 3. Catálogo* o `ujust sosega-catalog <app>`.
- **Volver atrás si algo falla**: al encender el PC elige la entrada anterior en el menú de arranque, o ejecuta:
  ```bash
  ujust sosega-rollback
  ```

---

## 7. Firma criptográfica de producción con Cosign (opcional)

Para firmar las imágenes OCI publicadas en GHCR:
```bash
COSIGN_PASSWORD="" cosign generate-key-pair
gh secret set SIGNING_SECRET < cosign.key
git add cosign.pub && git commit -m "chore: add cosign public key" && git push
```
*(Nunca subas `cosign.key` al repositorio; ya está incluido en `.gitignore`.)*
