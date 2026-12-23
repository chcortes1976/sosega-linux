#!/usr/bin/env bash
set -euo pipefail

VARIANT="${1:-standard}"
if [[ "${VARIANT}" != "standard" && "${VARIANT}" != "nvidia" ]]; then
    echo "Uso: $0 [standard|nvidia]" >&2
    exit 1
fi

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../sosega.env
source "${REPO_ROOT}/sosega.env"

LOCAL_BASE="localhost/${IMAGE_PREFIX}-${VARIANT}:${FEDORA_VERSION}"
LOCAL_LIVE="localhost/${IMAGE_PREFIX}-${VARIANT}-live:${FEDORA_VERSION}"
OUTPUT_DIR="${REPO_ROOT}/output"
TITANOBOA_DIR="${REPO_ROOT}/.cache/titanoboa"
FINAL_ISO="${OUTPUT_DIR}/SOSEGA-Linux-${FEDORA_VERSION}-${VARIANT}-x86_64.iso"

mkdir -p "${OUTPUT_DIR}" "${REPO_ROOT}/.cache"

echo "=== [1/4] Compilando imagen OCI ${LOCAL_BASE} ==="
sudo podman build \
    --target "${VARIANT}" \
    --build-arg "FEDORA_VERSION=${FEDORA_VERSION}" \
    -t "${LOCAL_BASE}" \
    "${REPO_ROOT}"

echo "=== [2/4] Compilando payload Live ISO ${LOCAL_LIVE} ==="
sudo podman build \
    --cap-add sys_admin \
    --security-opt label=disable \
    --volume /var/lib/containers/storage:/run/host-containers-storage:ro \
    --build-arg "TARGET_IMAGE=${LOCAL_BASE}" \
    --build-arg "VARIANT=${VARIANT}" \
    --build-arg "FEDORA_VERSION=${FEDORA_VERSION}" \
    -t "${LOCAL_LIVE}" \
    "${REPO_ROOT}/live-env"

echo "=== Verificando imagen OCI embebida en ${LOCAL_LIVE} ==="
sudo podman run --rm \
    --cap-add sys_admin \
    --security-opt label=disable \
    --tmpfs /tmp \
    --tmpfs /run \
    --entrypoint /usr/bin/bash \
    "${LOCAL_LIVE}" \
    -c "mkdir -p /var/tmp /run/containers/storage /run/user/0/libpod/tmp && skopeo inspect 'containers-storage:${LOCAL_BASE}' >/dev/null && podman image exists '${LOCAL_BASE}'"

echo "=== [3/4] Preparando Titanoboa (desde GitHub, evitando ghcr 403) ==="
if [[ ! -d "${TITANOBOA_DIR}/.git" ]]; then
    git clone --depth 1 https://github.com/ublue-os/titanoboa.git "${TITANOBOA_DIR}"
fi

echo "=== [4/4] Empaquetando Live ISO con Titanoboa ==="
ISO_PATH="$(sudo TITANOBOA_CTR_IMAGE="${LOCAL_LIVE}" TITANOBOA_OUTPUT_DIR="${OUTPUT_DIR}" "${TITANOBOA_DIR}/main.sh")"
sudo chown "$(id -u):$(id -g)" "${ISO_PATH}"
mv -f "${ISO_PATH}" "${FINAL_ISO}"
(cd "${OUTPUT_DIR}" && sha256sum "$(basename "${FINAL_ISO}")" > "$(basename "${FINAL_ISO}").sha256")

echo "ISO lista: ${FINAL_ISO}"
echo "Checksum:  ${FINAL_ISO}.sha256"
