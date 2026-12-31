#!/usr/bin/env bash
set -euo pipefail

# Installs open-source macOS-identical WhiteSur themes (KDE, GTK3/4, Icons, Cursors, Firefox)
# Falls back gracefully if GitHub is unreachable so CI builds stay reliable.
TMP_DIR="/tmp/whitesur-build"
rm -rf "${TMP_DIR}"
mkdir -p "${TMP_DIR}"

clone_repo() {
  local repo="$1"
  local dest="$2"
  git clone --depth=1 "https://github.com/vinceliuice/${repo}.git" "${dest}" || return 1
}

echo "[hydra-os] Installing WhiteSur KDE theme (Plasma, Aurorae, Kvantum, SDDM)..."
if clone_repo "WhiteSur-kde" "${TMP_DIR}/WhiteSur-kde"; then
  (cd "${TMP_DIR}/WhiteSur-kde" && ./install.sh -c dark -c light --sharp || true)
  if [[ -d "${TMP_DIR}/WhiteSur-kde/sddm/WhiteSur-dark" ]]; then
    mkdir -p /usr/share/sddm/themes/WhiteSur-dark
    cp -a "${TMP_DIR}/WhiteSur-kde/sddm/WhiteSur-dark/." /usr/share/sddm/themes/WhiteSur-dark/ || true
    if [[ -f /opt/hydra-build/assets/wallpaper-dark.jpg ]]; then
      cp -f /opt/hydra-build/assets/wallpaper-dark.jpg /usr/share/sddm/themes/WhiteSur-dark/background.jpg || true
    fi
  fi
fi

echo "[hydra-os] Installing WhiteSur GTK3/GTK4 theme (unified glass across Firefox/GIMP/OBS)..."
if clone_repo "WhiteSur-gtk-theme" "${TMP_DIR}/WhiteSur-gtk-theme"; then
  (cd "${TMP_DIR}/WhiteSur-gtk-theme" && ./install.sh -c dark -c light -N glassy -l || true)
fi

echo "[hydra-os] Installing WhiteSur macOS icon pack..."
if clone_repo "WhiteSur-icon-theme" "${TMP_DIR}/WhiteSur-icon-theme"; then
  (cd "${TMP_DIR}/WhiteSur-icon-theme" && ./install.sh -a || true)
fi

echo "[hydra-os] Installing WhiteSur macOS cursors..."
if clone_repo "WhiteSur-cursors" "${TMP_DIR}/WhiteSur-cursors"; then
  (cd "${TMP_DIR}/WhiteSur-cursors" && ./install.sh || true)
fi

rm -rf "${TMP_DIR}"
echo "[hydra-os] WhiteSur macOS parity suite finished."
