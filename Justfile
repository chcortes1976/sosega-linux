set dotenv-load := false

FEDORA_VERSION := "45"
IMAGE_PREFIX := "sosega"
GHCR_ORG := "chcortes1976"

# Lista las recetas disponibles
default:
    @just --list

# Ejecuta toda la validación estática y pruebas unitarias locales
validate:
    ./scripts/validate-repo.sh

# Regenera los assets visuales PNG de Bosque y Piedra
branding:
    python3 ./scripts/generate-branding.py

# Compila la imagen OCI del sistema base (standard | nvidia)
build-image variant="standard":
    sudo podman build \
      --target "{{variant}}" \
      --build-arg "FEDORA_VERSION={{FEDORA_VERSION}}" \
      -t "localhost/{{IMAGE_PREFIX}}-{{variant}}:{{FEDORA_VERSION}}" \
      .

# Construye la capa Live ISO + Anaconda WebUI + Flatpaks offline (standard | nvidia)
build-live-payload variant="standard":
    sudo podman build \
      --cap-add sys_admin \
      --security-opt label=disable \
      --build-arg "TARGET_IMAGE=localhost/{{IMAGE_PREFIX}}-{{variant}}:{{FEDORA_VERSION}}" \
      --build-arg "VARIANT={{variant}}" \
      --build-arg "FEDORA_VERSION={{FEDORA_VERSION}}" \
      -t "localhost/{{IMAGE_PREFIX}}-{{variant}}-live:{{FEDORA_VERSION}}" \
      ./live-env

# Genera la imagen .ISO Live instalable con Titanoboa (standard | nvidia)
build-iso variant="standard":
    ./scripts/build-iso-local.sh "{{variant}}"

# Compila ambas variantes y genera ambas .ISO
build-all:
    just build-iso standard
    just build-iso nvidia

# Arranca la .ISO en QEMU con firmware UEFI (OVMF)
test-iso variant="standard":
    ./scripts/test-iso-qemu.sh "{{variant}}"
