#!/usr/bin/env bash
set -euo pipefail

USERNAME="hydra"
PASSWORD="hydra"

if ! id "${USERNAME}" &>/dev/null; then
  useradd -m -s /bin/bash -G sudo,audio,video,plugdev,netdev,bluetooth,render,input "${USERNAME}"
  echo "${USERNAME}:${PASSWORD}" | chpasswd
fi

echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${USERNAME}"
chmod 0440 "/etc/sudoers.d/${USERNAME}"

cp -a /etc/skel/. "/home/${USERNAME}/"
chown -R "${USERNAME}:${USERNAME}" "/home/${USERNAME}"

mkdir -p "/home/${USERNAME}/Desktop" "/home/${USERNAME}/Games" "/home/${USERNAME}/Projects" "/home/${USERNAME}/Media"
cat > "/home/${USERNAME}/Desktop/hydra-guide.txt" <<'EOF'
Welcome to hydra-os 1.0 (Glass Edition)

Install Permanently:
  Click "Install hydra-os" on the Desktop to install to SSD / NVMe (Dual-boot ready!).

Shortcuts:
  Super + Space     : Spotlight Launcher
  Super + Shift + C : Control Center (Wi-Fi, Bluetooth, Audio, Brightness, Dark Mode, Perf)
  Super + Return    : Kitty Glass Terminal
  Alt + Shift       : Switch Keyboard Language (English / Arabic)

Built-in Tools:
  Daily    : Firefox ESR, Dolphin, Gwenview, Okular, Spectacle, Ark, KCalc, Flatpak Store
  Dev      : VSCodium (code), Git, Python 3, Node.js, Build Essential, Kitty
  Gaming   : Wine 64/32, DXVK 2.4.1, VKD3D-Proton 2.13 (DX12), Winetricks, Lutris, MangoHud, GameMode
  Creation : FFmpeg, Kdenlive, GIMP, OBS Studio, VLC
  Hardware : Run "hydra-drivers" to auto-install NVIDIA drivers if present
EOF
chown -R "${USERNAME}:${USERNAME}" "/home/${USERNAME}"
