# SOSEGA Linux 45 (Fedora Remix) — Multi-variant bootc Containerfile
# Targets:
#   --target standard : AMD / Intel (open-source Mesa + codecs + Secure Boot native)
#   --target nvidia   : NVIDIA (akmods-nvidia-open signed modules + kargs)

ARG FEDORA_VERSION=45
ARG BASE_IMAGE=ghcr.io/ublue-os/silverblue-main:${FEDORA_VERSION}
ARG NVIDIA_AKMODS_IMAGE=ghcr.io/ublue-os/akmods-nvidia-open:main-${FEDORA_VERSION}

# Ephemeral build context (never leaked into final OS layers)
FROM scratch AS ctx
COPY build_files /
COPY system_files /system_files

# Prebuilt signed NVIDIA kernel modules for Fedora 45
FROM ${NVIDIA_AKMODS_IMAGE} AS nvidia-akmods

# Shared SOSEGA Linux base image
FROM ${BASE_IMAGE} AS base
ARG FEDORA_VERSION=45

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    FEDORA_VERSION="${FEDORA_VERSION}" /ctx/build.sh

# -----------------------------------------------------------------------------
# Variant 1: Standard (AMD / Intel)
# -----------------------------------------------------------------------------
FROM base AS standard
ARG FEDORA_VERSION=45

RUN --mount=type=cache,dst=/var/cache \
    --mount=type=tmpfs,dst=/tmp \
    set -euo pipefail; \
    KERNEL_VERSION="$(rpm -q --queryformat='%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)"; \
    DRACUT_NO_XATTR=1 dracut --no-hostonly --kver "${KERNEL_VERSION}" --reproducible --add ostree \
      -f "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img"; \
    chmod 0600 "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img"; \
    lsinitrd "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img" > /tmp/initrd.list; \
    grep -q "ostree-prepare-root" /tmp/initrd.list; \
    rm -f /tmp/initrd.list

LABEL org.opencontainers.image.title="SOSEGA Linux ${FEDORA_VERSION} (Standard)" \
      org.opencontainers.image.description="Fedora Atomic + GNOME 51 Linux distribution designed for adults with ADHD (AMD/Intel)" \
      org.opencontainers.image.source="https://github.com/chcortes1976/sosega-linux" \
      org.opencontainers.image.vendor="SOSEGA Linux" \
      containers.bootc="1"

RUN bootc container lint

# -----------------------------------------------------------------------------
# Variant 2: NVIDIA (akmods-nvidia-open)
# -----------------------------------------------------------------------------
FROM base AS nvidia
ARG FEDORA_VERSION=45

RUN --mount=type=bind,from=nvidia-akmods,source=/rpms,target=/tmp/akmods-rpms \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    set -euo pipefail; \
    IMAGE_NAME=silverblue /tmp/akmods-rpms/ublue-os/nvidia-install.sh; \
    mkdir -p /usr/lib/bootc/kargs.d; \
    printf '%s\n' \
      'kargs = ["rd.driver.blacklist=nouveau", "modprobe.blacklist=nouveau", "nvidia-drm.modeset=1"]' \
      > /usr/lib/bootc/kargs.d/20-sosega-nvidia.toml; \
    KERNEL_VERSION="$(rpm -q --queryformat='%{VERSION}-%{RELEASE}.%{ARCH}' kernel-core)"; \
    DRACUT_NO_XATTR=1 dracut --no-hostonly --kver "${KERNEL_VERSION}" --reproducible --add ostree \
      -f "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img"; \
    chmod 0600 "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img"; \
    lsinitrd "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img" > /tmp/initrd.list; \
    grep -q "ostree-prepare-root" /tmp/initrd.list; \
    rm -f /tmp/initrd.list; \
    dnf5 clean all

LABEL org.opencontainers.image.title="SOSEGA Linux ${FEDORA_VERSION} (NVIDIA)" \
      org.opencontainers.image.description="Fedora Atomic + GNOME 51 Linux distribution designed for adults with ADHD (NVIDIA Open)" \
      org.opencontainers.image.source="https://github.com/chcortes1976/sosega-linux" \
      org.opencontainers.image.vendor="SOSEGA Linux" \
      containers.bootc="1"

RUN bootc container lint
