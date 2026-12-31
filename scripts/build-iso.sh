#!/usr/bin/env bash
set -euo pipefail

# hydra-os automated ISO builder (Debian 12 Bookworm + macOS Glassy KDE Plasma + Wine/DXVK)
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="${ROOT_DIR}/build"
CHROOT_DIR="${WORK_DIR}/chroot"
ISO_DIR="${WORK_DIR}/iso"
OUT_DIR="${ROOT_DIR}/out"
DEBIAN_SUITE="bookworm"
DEBIAN_MIRROR="https://deb.debian.org/debian"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "ERROR: Run this script as root (sudo ./scripts/build-iso.sh)."
  exit 1
fi

cleanup_mounts() {
  for mp in dev/pts dev sys proc run; do
    if mountpoint -q "${CHROOT_DIR}/${mp}" 2>/dev/null; then
      umount -lf "${CHROOT_DIR}/${mp}" || true
    fi
  done
}
trap cleanup_mounts EXIT

echo "==> [1/7] Preparing workspace..."
cleanup_mounts
rm -rf "${WORK_DIR}" "${OUT_DIR}"
mkdir -p "${CHROOT_DIR}" "${ISO_DIR}/live" "${ISO_DIR}/boot/grub" "${OUT_DIR}"

echo "==> [2/7] Bootstrapping Debian ${DEBIAN_SUITE} (amd64)..."
debootstrap \
  --arch=amd64 \
  --variant=minbase \
  --components=main,contrib,non-free,non-free-firmware \
  "${DEBIAN_SUITE}" \
  "${CHROOT_DIR}" \
  "${DEBIAN_MIRROR}"

echo "==> [3/7] Configuring APT repositories & DNS..."
cat > "${CHROOT_DIR}/etc/apt/sources.list" <<EOF
deb ${DEBIAN_MIRROR} ${DEBIAN_SUITE} main contrib non-free non-free-firmware
deb ${DEBIAN_MIRROR} ${DEBIAN_SUITE}-updates main contrib non-free non-free-firmware
deb https://security.debian.org/debian-security ${DEBIAN_SUITE}-security main contrib non-free non-free-firmware
EOF

cp /etc/resolv.conf "${CHROOT_DIR}/etc/resolv.conf"
echo "hydra-os" > "${CHROOT_DIR}/etc/hostname"

cat > "${CHROOT_DIR}/etc/hosts" <<EOF
127.0.0.1   localhost hydra-os
::1         localhost ip6-localhost ip6-loopback
EOF

echo "==> [4/7] Copying hydra-os overlay & scripts into chroot..."
mkdir -p "${CHROOT_DIR}/opt/hydra-build"
cp -a "${ROOT_DIR}/config" "${CHROOT_DIR}/opt/hydra-build/"
cp -a "${ROOT_DIR}/scripts/install-packages.sh" "${CHROOT_DIR}/opt/hydra-build/"
cp -a "${ROOT_DIR}/scripts/chroot-setup.sh" "${CHROOT_DIR}/opt/hydra-build/"
cp -a "${ROOT_DIR}/scripts/install-whitesur.sh" "${CHROOT_DIR}/opt/hydra-build/"
if [[ -d "${ROOT_DIR}/assets" ]]; then
  cp -a "${ROOT_DIR}/assets" "${CHROOT_DIR}/opt/hydra-build/"
fi

echo "==> [5/7] Mounting virtual filesystems & running chroot setup..."
mount --bind /dev "${CHROOT_DIR}/dev"
mount --bind /dev/pts "${CHROOT_DIR}/dev/pts"
mount -t proc proc "${CHROOT_DIR}/proc"
mount -t sysfs sysfs "${CHROOT_DIR}/sys"
mount -t tmpfs tmpfs "${CHROOT_DIR}/run"

chroot "${CHROOT_DIR}" /usr/bin/env \
  DEBIAN_FRONTEND=noninteractive \
  LC_ALL=C.UTF-8 \
  PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
  /bin/bash -e /opt/hydra-build/install-packages.sh

chroot "${CHROOT_DIR}" /usr/bin/env \
  DEBIAN_FRONTEND=noninteractive \
  LC_ALL=C.UTF-8 \
  PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
  /bin/bash -e /opt/hydra-build/chroot-setup.sh

echo "==> [6/7] Cleaning chroot & compressing SquashFS..."
rm -rf "${CHROOT_DIR}/opt/hydra-build"
rm -f "${CHROOT_DIR}/etc/resolv.conf"
touch "${CHROOT_DIR}/etc/resolv.conf"
cleanup_mounts

KERNEL_FILE="$(ls -1 "${CHROOT_DIR}"/boot/vmlinuz-* | sort -V | tail -n1)"
INITRD_FILE="$(ls -1 "${CHROOT_DIR}"/boot/initrd.img-* | sort -V | tail -n1)"
cp "${KERNEL_FILE}" "${ISO_DIR}/live/vmlinuz"
cp "${INITRD_FILE}" "${ISO_DIR}/live/initrd"

mksquashfs "${CHROOT_DIR}" "${ISO_DIR}/live/filesystem.squashfs" \
  -comp zstd \
  -Xcompression-level 15 \
  -b 1M \
  -e boot

echo "==> [7/7] Generating bootable hybrid ISO (BIOS + UEFI)..."
cp "${ROOT_DIR}/config/boot/grub.cfg" "${ISO_DIR}/boot/grub/grub.cfg"

grub-mkrescue \
  -o "${OUT_DIR}/hydra-os.iso" \
  "${ISO_DIR}" \
  -- -volid "HYDRA_OS"

(cd "${OUT_DIR}" && sha256sum hydra-os.iso > hydra-os.iso.sha256)
echo "SUCCESS: Built ${OUT_DIR}/hydra-os.iso"
