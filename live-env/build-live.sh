#!/usr/bin/env bash
set -exo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source /etc/os-release

TARGET_IMAGE="${TARGET_IMAGE:-ghcr.io/chcortes1976/sosega-standard:45}"
VARIANT="${VARIANT:-standard}"
FEDORA_VERSION="${FEDORA_VERSION:-45}"

if [[ "${VARIANT}" == "nvidia" ]]; then
    ISO_LABEL="SOSEGA-${FEDORA_VERSION}-NV"
    EXTRA_KARGS="rd.driver.blacklist=nouveau modprobe.blacklist=nouveau nvidia-drm.modeset=1"
else
    ISO_LABEL="SOSEGA-${FEDORA_VERSION}-STD"
    EXTRA_KARGS=""
fi

# Ensure /root target directory exists (symlinked to /var/roothome on ostree images)
mkdir -p "$(realpath /root)"

# bwrap needs rw /proc/sys during Flatpak apply_extra when running with --cap-add sys_admin
mount -o remount,rw /proc/sys || true

# 1. Configure Flathub and preinstall curated Flatpaks for offline install
mkdir -p /etc/flatpak/remotes.d
if [[ ! -f /etc/flatpak/remotes.d/flathub.flatpakrepo ]]; then
    curl --retry 5 --retry-delay 5 -fsSLo /etc/flatpak/remotes.d/flathub.flatpakrepo \
        https://dl.flathub.org/repo/flathub.flatpakrepo
fi

while IFS= read -r app_id; do
    [[ -z "${app_id}" || "${app_id}" == \#* ]] && continue
    echo ">>> Preinstalling Flatpak for offline ISO: ${app_id}"
    if ! flatpak install -y --noninteractive flathub "${app_id}"; then
        echo "WARN: ${app_id} could not be baked inside build sandbox; deferred to first-boot preinstall.d"
    fi
done < "${SCRIPT_DIR}/flatpaks.list"

# 2. Embed target OCI image into the Live image's own containers storage
if mountpoint -q /usr/lib/containers/storage || mountpoint -q /var/lib/containers/storage; then
    echo "ERROR: container storage directories must NOT be bind-mounted during build-live.sh" >&2
    exit 1
fi
if [[ -d /run/host-containers-storage/overlay-images ]]; then
    echo ">>> Importing target OCI image from host container storage: ${TARGET_IMAGE}"
    mkdir -p /tmp/host-store-root /tmp/host-store-run
    skopeo copy \
        "containers-storage:[overlay@/tmp/host-store-root+/tmp/host-store-run:additionalimagestore=/run/host-containers-storage]${TARGET_IMAGE}" \
        "containers-storage:${TARGET_IMAGE}"
    rm -rf /tmp/host-store-root /tmp/host-store-run
else
    echo ">>> Pulling target OCI image into local containers storage: ${TARGET_IMAGE}"
    PULL_ARGS=()
    if [[ -f /run/secrets/ghcr_auth ]]; then
        PULL_ARGS+=(--authfile /run/secrets/ghcr_auth)
    fi
    podman pull "${PULL_ARGS[@]}" "${TARGET_IMAGE}"
fi

# 3. Install Live ISO & Anaconda WebUI stack
dnf5 -y versionlock clear || true
dnf5 -y install --allowerasing --setopt=install_weak_deps=False \
    dracut-live \
    livesys-scripts \
    anaconda-live \
    libblockdev-btrfs \
    libblockdev-lvm \
    libblockdev-dm \
    udisks2-btrfs \
    grub2-efi-x64-cdboot \
    xorriso \
    isomd5sum \
    yad

# Ensure NVIDIA Live session renders smoothly and has fallback Nouveau ICDs + MOK pubkey
if [[ "${VARIANT}" == "nvidia" ]]; then
    mkdir -p /etc/environment.d /etc/skel/.config/environment.d
    echo "GSK_RENDERER=gl" > /etc/environment.d/99-sosega-live-nvidia.conf
    echo "GSK_RENDERER=gl" > /etc/skel/.config/environment.d/99-sosega-live-nvidia.conf
    dnf5 -y install --allowerasing nvidia-gpu-firmware mesa-vulkan-drivers || true
    mkdir -p /usr/share/ublue-os
    curl --retry 5 -fsSLo /usr/share/ublue-os/sb_pubkey.der \
        https://github.com/ublue-os/akmods/raw/main/certs/public_key.der || \
        echo "WARN: Could not download Universal Blue MOK public key during live build."
fi

# Required by Anaconda WebUI
mkdir -p /var/lib/rpm-state

# 4. Configure livesys-scripts for GNOME live session
sed -i 's/^livesys_session=.*/livesys_session=gnome/' /etc/sysconfig/livesys
systemctl enable livesys.service livesys-late.service

# Mark Live session so sosega-welcome autostart is skipped in live mode
touch /etc/sosega-live-session

# Disable background update timers inside the Live environment only
for unit in \
    bootc-fetch-apply-updates.timer \
    rpm-ostreed-automatic.timer \
    uupd.timer \
    podman-auto-update.timer; do
    systemctl disable "${unit}" 2>/dev/null || true
done

# 5. Anaconda profile matching ID=sosega (prevents liveinst silent exit)
mkdir -p /etc/anaconda/profile.d /etc/anaconda/conf.d /usr/share/anaconda/post-scripts
cat > /etc/anaconda/profile.d/sosega.conf <<'EOF'
# Anaconda profile for SOSEGA Linux 45 (Fedora Remix)

[Profile]
profile_id = sosega

[Profile Detection]
os_id = sosega

[Network]
default_on_boot = FIRST_WIRED_WITH_LINK

[Bootloader]
efi_dir = fedora
menu_auto_hide = True

[Storage]
default_scheme = BTRFS
btrfs_compression = zstd:1
default_partitioning =
    /     (min 1 GiB, max 70 GiB)
    /home (min 500 MiB, free 50 GiB)
    /var  (btrfs)

[User Interface]
custom_stylesheet = /usr/share/anaconda/pixmaps/fedora.css
hidden_spokes =
    NetworkSpoke
    PasswordSpoke
hidden_webui_pages =
    root-password
    network

[Localization]
use_geolocation = False
EOF

echo "SOSEGA Linux release ${FEDORA_VERSION} (Bosque y Piedra)" > /etc/system-release

cat >> /etc/anaconda/conf.d/anaconda.conf <<'EOF'
[Payload]
flatpak_remote = flathub https://dl.flathub.org/repo/
EOF

# 6. Install visible "Instalar SOSEGA Linux" launcher & pin on Live GNOME dock
cat > /usr/bin/sosega-install-live <<'EOF'
#!/usr/bin/env bash
exec liveinst --profile sosega "$@"
EOF
chmod 0755 /usr/bin/sosega-install-live

cat > /usr/share/applications/sosega-install.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Instalar SOSEGA Linux
Comment=Instala SOSEGA Linux 45 en tu equipo con Anaconda
Exec=/usr/bin/sosega-install-live
Icon=sosega-logo-icon
Categories=System;
Terminal=false
StartupNotify=true
EOF

# Place installer icon on Live user desktop too via skel
mkdir -p /etc/skel/Escritorio /etc/skel/Desktop
cp -f /usr/share/applications/sosega-install.desktop /etc/skel/Escritorio/sosega-install.desktop
cp -f /usr/share/applications/sosega-install.desktop /etc/skel/Desktop/sosega-install.desktop
chmod 0755 /etc/skel/Escritorio/sosega-install.desktop /etc/skel/Desktop/sosega-install.desktop

# Pin installer prominently in Live GNOME dock
cat > /usr/share/glib-2.0/schemas/zz2-sosega-live.gschema.override <<'EOF'
[org.gnome.shell]
welcome-dialog-last-shown-version='4294967295'
favorite-apps=['sosega-install.desktop', 'firefox.desktop', 'org.onlyoffice.desktopeditors.desktop', 'md.obsidian.Obsidian.desktop', 'com.rafaelmardojai.Blanket.desktop', 'org.gnome.Nautilus.desktop']
EOF
glib-compile-schemas /usr/share/glib-2.0/schemas

# 7. Configure Anaconda Kickstart defaults + offline Flatpak rsync + OTA tracking
cat > /usr/share/anaconda/post-scripts/sosega-configure-upgrade.ks <<EOF
%post --nochroot --erroronfail --log=/tmp/anaconda_sosega_upgrade.log
shopt -s nullglob
origins=(/mnt/sysimage/ostree/deploy/*/deploy/*.origin)
for origin in "\${origins[@]}"; do
    sed -i 's|container-image-reference=.*|container-image-reference=ostree-unverified-image:docker://${TARGET_IMAGE}|' "\${origin}"
done
%end
EOF

cat > /usr/share/anaconda/post-scripts/sosega-install-flatpaks.ks <<'EOF'
%post --nochroot --log=/tmp/anaconda_sosega_flatpaks.log
shopt -s nullglob
deploy_dirs=(/mnt/sysimage/ostree/deploy/*/deploy/*.0)
if [[ "${#deploy_dirs[@]}" -gt 0 && -d /var/lib/flatpak ]]; then
    target="${deploy_dirs[0]}/var/lib"
    mkdir -p "${target}"
    if rsync -aAXUHKP --open-noatime --filter='-x security.selinux' /var/lib/flatpak "${target}/"; then
        chcon -R -t var_lib_t "${target}/flatpak" 2>/dev/null || true
        sync "${target}" || true
    else
        mkdir -p "${target}/../log" 2>/dev/null || true
        echo "WARN: flatpak rsync encountered issues; flatpak-preinstall.service will complete on first boot." \
            > /mnt/sysimage/var/log/sosega-flatpaks-failed 2>/dev/null || true
    fi
fi
%end
EOF

cat > /usr/share/anaconda/post-scripts/sosega-restore-selinux.ks <<'EOF'
%post --log=/tmp/anaconda_sosega_selinux.log
setenforce 0 || true
restorecon -R /etc/selinux || true
if [[ -d /var/lib/flatpak ]]; then
    restorecon -R /var/lib/flatpak || true
fi
rm -f /etc/sosega-live-session
%end
EOF

cat > /usr/share/anaconda/post-scripts/sosega-set-user-home.ks <<'EOF'
%post --log=/tmp/anaconda_sosega_user_home.log
if [[ -d /var/home ]]; then
    while IFS=: read -r user _ uid _ _ home _; do
        if [[ "${uid}" == "1000" && "${home}" == /home/* ]]; then
            usermod --home "/var/home/${user}" "${user}" || true
        fi
    done < /etc/passwd
fi
%end
EOF

cat > /usr/share/anaconda/post-scripts/sosega-disable-fedora-flatpak.ks <<'EOF'
%post --log=/tmp/anaconda_sosega_flatpak_repo.log
systemctl disable flatpak-add-fedora-repos.service || true
%end
EOF

cat > /usr/share/anaconda/post-scripts/sosega-secureboot-enroll.ks <<'EOF'
%post --nochroot --log=/tmp/anaconda_sosega_sb.log
SECUREBOOT_KEY="/usr/share/ublue-os/sb_pubkey.der"
ENROLLMENT_PASSWORD="universalblue"
if [[ -d /sys/firmware/efi && -f "${SECUREBOOT_KEY}" ]]; then
    mokutil --timeout -1 || true
    printf '%s\n%s\n' "${ENROLLMENT_PASSWORD}" "${ENROLLMENT_PASSWORD}" | mokutil --import "${SECUREBOOT_KEY}" || true
fi
%end
EOF

cat >> /usr/share/anaconda/interactive-defaults.ks <<EOF

%pre-install --erroronfail
rm -rf /mnt/sysroot/boot/efi/EFI/fedora
%end

ostreecontainer --url=${TARGET_IMAGE} --transport=containers-storage --no-signature-verification
%include /usr/share/anaconda/post-scripts/sosega-configure-upgrade.ks
%include /usr/share/anaconda/post-scripts/sosega-disable-fedora-flatpak.ks
%include /usr/share/anaconda/post-scripts/sosega-install-flatpaks.ks
%include /usr/share/anaconda/post-scripts/sosega-restore-selinux.ks
%include /usr/share/anaconda/post-scripts/sosega-set-user-home.ks
EOF

if [[ "${VARIANT}" == "nvidia" ]]; then
    echo '%include /usr/share/anaconda/post-scripts/sosega-secureboot-enroll.ks' >> /usr/share/anaconda/interactive-defaults.ks
fi

# 8. Larger /var/tmp tmpfs, real /mnt dir, and read-only /var/lib/flatpak inside live session
if [[ -L /mnt ]]; then
    rm -f /mnt
    mkdir -p /mnt
fi

rm -rf /var/tmp || true
mkdir -p /var/tmp
cat > /etc/systemd/system/var-tmp.mount <<'EOF'
[Unit]
Description=Larger tmpfs for /var/tmp on SOSEGA live system

[Mount]
What=tmpfs
Where=/var/tmp
Type=tmpfs
Options=size=50%,nr_inodes=1m,x-systemd.graceful-option=usrquota

[Install]
WantedBy=local-fs.target
EOF
systemctl enable var-tmp.mount

cat > /etc/systemd/system/var-lib-flatpak.mount <<'EOF'
[Unit]
Description=Bind-mount /var/lib/flatpak read-only on SOSEGA live system

[Mount]
What=/var/lib/flatpak
Where=/var/lib/flatpak
Type=none
Options=bind,ro

[Install]
WantedBy=multi-user.target
EOF
systemctl enable var-lib-flatpak.mount

# 9. Verify strictly ONE kernel exists and rebuild live initramfs with dmsquash-live
mapfile -t KERNEL_DIRS < <(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -printf '%P\n' | sort)
if [[ "${#KERNEL_DIRS[@]}" -ne 1 ]]; then
    echo "ERROR: Expected exactly 1 kernel directory under /usr/lib/modules, found ${#KERNEL_DIRS[@]}: ${KERNEL_DIRS[*]}" >&2
    exit 1
fi
KERNEL_VER="${KERNEL_DIRS[0]}"

DRACUT_NO_XATTR=1 dracut -v --force --zstd --reproducible --no-hostonly \
    --add "dmsquash-live dmsquash-live-autooverlay" \
    "/usr/lib/modules/${KERNEL_VER}/initramfs.img" "${KERNEL_VER}"
chmod 0600 "/usr/lib/modules/${KERNEL_VER}/initramfs.img"

# 10. Stage EFI binaries for Titanoboa contract v0.1.0
mkdir -p /boot/efi
rm -rf /boot/efi/EFI
cp -av /usr/lib/efi/*/*/EFI /boot/efi/
if [[ -f /boot/efi/EFI/fedora/grubx64.efi && -d /boot/efi/EFI/BOOT ]]; then
    cp -vf /boot/efi/EFI/fedora/grubx64.efi /boot/efi/EFI/BOOT/fbx64.efi || true
fi

# 11. Write Titanoboa iso.yaml
mkdir -p /usr/lib/bootc-image-builder
LIVE_ARGS="quiet rhgb root=live:CDLABEL=${ISO_LABEL} enforcing=0 rd.live.image"
if [[ -n "${EXTRA_KARGS}" ]]; then
    LIVE_ARGS="${LIVE_ARGS} ${EXTRA_KARGS}"
fi

cat > /usr/lib/bootc-image-builder/iso.yaml <<EOF
label: "${ISO_LABEL}"
grub2:
  default: 0
  timeout: 10
  entries:
    - name: "Probar e Instalar SOSEGA Linux ${FEDORA_VERSION} (En vivo)"
      linux: "/images/pxeboot/vmlinuz ${LIVE_ARGS}"
      initrd: "/images/pxeboot/initrd.img"
    - name: "SOSEGA Linux ${FEDORA_VERSION} - Graficos Basicos (nomodeset)"
      linux: "/images/pxeboot/vmlinuz quiet rhgb root=live:CDLABEL=${ISO_LABEL} enforcing=0 rd.live.image nomodeset"
      initrd: "/images/pxeboot/initrd.img"
EOF

# 12. Final contract assertions
if mountpoint -q /usr/lib/containers/storage || mountpoint -q /var/lib/containers/storage; then
    echo "ERROR: container storage directories must NOT be mountpoints at end of build-live.sh" >&2
    exit 1
fi
podman image exists "${TARGET_IMAGE}"
skopeo inspect "containers-storage:${TARGET_IMAGE}" >/dev/null
test -f "/usr/lib/modules/${KERNEL_VER}/vmlinuz"
test -f "/usr/lib/modules/${KERNEL_VER}/initramfs.img"
test -f /usr/lib/bootc-image-builder/iso.yaml
test -d /boot/efi/EFI/BOOT
test -d /boot/efi/EFI/fedora
find /boot/efi/EFI -iname 'BOOTX64.EFI' | grep -i 'BOOTX64.EFI' >/dev/null
find /boot/efi/EFI -iname 'grubx64.efi' | grep -i 'grubx64.efi' >/dev/null

dnf5 clean all
rm -rf /var/cache/dnf* /var/cache/libdnf5/* /var/tmp/* || true
echo "SOSEGA Linux Live ISO payload (${VARIANT}, label=${ISO_LABEL}) ready for Titanoboa!"
