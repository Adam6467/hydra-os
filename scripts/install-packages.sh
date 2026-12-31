#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

echo "[hydra-os] Enabling i386 architecture for 32-bit Wine & Vulkan games..."
dpkg --add-architecture i386
apt-get update

echo "[hydra-os] Installing Linux kernel, live-boot, initramfs, Plymouth & firmware..."
apt-get install -y --no-install-recommends \
  linux-image-amd64 \
  live-boot \
  initramfs-tools \
  systemd-sysv \
  sudo \
  dbus-x11 \
  locales \
  curl \
  wget \
  gnupg \
  ca-certificates \
  network-manager \
  bluez \
  pipewire \
  pipewire-pulse \
  wireplumber \
  pamixer \
  brightnessctl \
  plymouth \
  plymouth-themes \
  firmware-linux-free \
  firmware-misc-nonfree \
  mesa-vulkan-drivers \
  mesa-vulkan-drivers:i386 \
  libgl1-mesa-dri \
  libgl1-mesa-dri:i386 \
  vulkan-tools \
  intel-media-va-driver \
  zram-tools \
  ufw \
  pciutils \
  htop \
  unzip \
  zip \
  p7zip-full \
  unrar-free \
  xz-utils \
  rsync \
  libfuse2

echo "[hydra-os] Installing macOS Glassy KDE Plasma desktop & everyday apps..."
apt-get install -y --no-install-recommends \
  kde-plasma-desktop \
  sddm \
  kwin-x11 \
  kwin-wayland \
  plasma-nm \
  plasma-pa \
  bluedevil \
  powerdevil \
  plasma-systemmonitor \
  kde-config-gtk-style \
  qt5-style-kvantum \
  qt5-style-kvantum-themes \
  dolphin \
  kio-extras \
  ffmpegthumbs \
  konsole \
  kitty \
  kate \
  ark \
  gwenview \
  okular \
  spectacle \
  kcalc \
  firefox-esr \
  rofi \
  zenity \
  flatpak \
  papirus-icon-theme \
  fonts-inter \
  fonts-jetbrains-mono \
  fonts-noto-core \
  fonts-noto-ui-core \
  fonts-noto-color-emoji \
  python3-pyqt5 \
  python3-psutil \
  xdg-utils \
  desktop-file-utils \
  shared-mime-info \
  jq \
  wmctrl \
  xdotool \
  kdeconnect \
  appmenu-gtk2-module \
  appmenu-gtk3-module \
  libdbusmenu-glib4 \
  libdbusmenu-gtk3-4 \
  xserver-xorg-input-libinput \
  x11-xserver-utils \
  sassc \
  gtk2-engines-murrine \
  libxml2-utils \
  libglib2.0-bin

echo "[hydra-os] Installing Touchegg for macOS multi-finger trackpad gestures..."
if curl -fsSL --retry 3 \
  "https://github.com/JoseExposito/touchegg/releases/download/2.0.17/touchegg_2.0.17_amd64.deb" \
  -o /tmp/touchegg.deb; then
  dpkg -i /tmp/touchegg.deb || apt-get install -f -y --no-install-recommends || true
  rm -f /tmp/touchegg.deb
fi

echo "[hydra-os] Installing Calamares Disk Installer & partitioning tools..."
apt-get install -y --no-install-recommends \
  calamares \
  grub-efi-amd64 \
  grub-efi-amd64-bin \
  grub-pc-bin \
  grub2-common \
  efibootmgr \
  os-prober \
  parted \
  gdisk \
  dosfstools \
  e2fsprogs \
  btrfs-progs \
  squashfs-tools \
  cryptsetup

echo "[hydra-os] Installing Dev toolchain (Git, Python 3, Node.js, Build tools)..."
apt-get install -y --no-install-recommends \
  git \
  python3 \
  python3-pip \
  python3-venv \
  build-essential \
  nodejs \
  npm

echo "[hydra-os] Installing VSCodium..."
mkdir -p /etc/apt/keyrings
if curl -fsSL --retry 3 https://gitlab.com/paulcarroty/vscodium-deb-rpm-repo/raw/master/pub.gpg \
  | gpg --dearmor -o /etc/apt/keyrings/vscodium-archive-keyring.gpg; then
  echo "deb [ signed-by=/etc/apt/keyrings/vscodium-archive-keyring.gpg ] https://download.vscodium.com/debs vscodium main" \
    > /etc/apt/sources.list.d/vscodium.list
  apt-get update && apt-get install -y --no-install-recommends codium || true
  if [[ -x /usr/bin/codium ]]; then
    ln -sf /usr/bin/codium /usr/local/bin/code
  fi
fi

echo "[hydra-os] Installing Gaming stack (Wine 64/32, Winetricks, Lutris, MangoHud, GameMode)..."
apt-get install -y --no-install-recommends \
  wine \
  wine64 \
  wine32:i386 \
  winetricks \
  lutris \
  gamemode \
  mangohud \
  libvulkan1 \
  libvulkan1:i386

echo "[hydra-os] Installing DXVK 2.4.1 (DirectX 9/10/11 -> Vulkan)..."
DXVK_VER="2.4.1"
mkdir -p /usr/local/share/dxvk
if curl -fsSL --retry 3 "https://github.com/doitsujin/dxvk/releases/download/v${DXVK_VER}/dxvk-${DXVK_VER}.tar.gz" \
  -o /tmp/dxvk.tar.gz; then
  tar -xzf /tmp/dxvk.tar.gz -C /usr/local/share/dxvk --strip-components=1
  rm -f /tmp/dxvk.tar.gz
fi

echo "[hydra-os] Installing VKD3D-Proton 2.13 (DirectX 12 -> Vulkan)..."
VKD3D_VER="2.13"
mkdir -p /usr/local/share/vkd3d-proton
if curl -fsSL --retry 3 "https://github.com/HansKristian-Work/vkd3d-proton/releases/download/v${VKD3D_VER}/vkd3d-proton-${VKD3D_VER}.tar.zst" \
  -o /tmp/vkd3d.tar.zst; then
  tar --zstd -xf /tmp/vkd3d.tar.zst -C /usr/local/share/vkd3d-proton --strip-components=1 || true
  rm -f /tmp/vkd3d.tar.zst
fi

echo "[hydra-os] Installing Content Creation suite (FFmpeg, Kdenlive, GIMP, OBS Studio, VLC)..."
apt-get install -y --no-install-recommends \
  ffmpeg \
  kdenlive \
  gimp \
  obs-studio \
  vlc

echo "[hydra-os] Registering Flathub remote for one-click apps..."
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true

echo "[hydra-os] Cleaning apt caches..."
apt-get autoremove -y --purge || true
apt-get clean
rm -rf /var/lib/apt/lists/*
