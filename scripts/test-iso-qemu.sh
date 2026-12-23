#!/usr/bin/env bash
set -euo pipefail

VARIANT="${1:-standard}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../sosega.env
source "${REPO_ROOT}/sosega.env"

ISO_FILE="${2:-${REPO_ROOT}/output/SOSEGA-Linux-${FEDORA_VERSION}-${VARIANT}-x86_64.iso}"
DISK_FILE="${REPO_ROOT}/output/sosega-test-${VARIANT}.qcow2"

if [[ ! -f "${ISO_FILE}" ]]; then
    echo "ERROR: No se encontró la ISO: ${ISO_FILE}" >&2
    exit 1
fi

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
    echo "ERROR: Instala qemu-system-x86_64 para probar la ISO." >&2
    exit 1
fi

if [[ ! -f "${DISK_FILE}" ]]; then
    qemu-img create -f qcow2 "${DISK_FILE}" 35G
fi

KVM_ARGS=()
if [[ -e /dev/kvm ]]; then
    KVM_ARGS=(-enable-kvm -cpu host)
else
    echo "WARN: /dev/kvm no disponible; ejecutando en modo emulación (más lento)."
fi

OVMF_CODE=""
for candidate in \
    /usr/share/OVMF/OVMF_CODE_4M.fd \
    /usr/share/OVMF/OVMF_CODE.fd \
    /usr/share/edk2/ovmf/OVMF_CODE.fd; do
    if [[ -f "${candidate}" ]]; then
        OVMF_CODE="${candidate}"
        break
    fi
done

BIOS_ARGS=()
if [[ -n "${OVMF_CODE}" ]]; then
    BIOS_ARGS=(-bios "${OVMF_CODE}")
fi

exec qemu-system-x86_64 \
    "${KVM_ARGS[@]}" \
    "${BIOS_ARGS[@]}" \
    -M q35 \
    -smp 4 \
    -m 6G \
    -vga virtio \
    -display gtk,show-cursor=on \
    -net nic,model=virtio \
    -net user \
    -drive "file=${DISK_FILE},if=virtio,format=qcow2" \
    -boot d \
    -cdrom "${ISO_FILE}"
