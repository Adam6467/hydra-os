#!/usr/bin/env bash
set -euo pipefail

BUILD_ASSETS="/opt/hydra-build"

echo "[hydra-os] Configuring locales (English & Arabic UTF-8)..."
sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen
sed -i 's/^# *\(ar_EG.UTF-8 UTF-8\)/\1/' /etc/locale.gen
locale-gen
update-locale LANG=en_US.UTF-8

echo "[hydra-os] Applying kernel performance, zram & firewall..."
install -Dm644 "${BUILD_ASSETS}/config/system/sysctl-performance.conf" /etc/sysctl.d/99-hydra-performance.conf
if [[ -f /etc/default/zramswap ]]; then
  sed -i 's/^#\?ALGO=.*/ALGO=zstd/' /etc/default/zramswap
  sed -i 's/^#\?PERCENT=.*/PERCENT=50/' /etc/default/zramswap
fi
if command -v ufw >/dev/null 2>&1; then
  ufw default deny incoming || true
  ufw default allow outgoing || true
  ufw --force enable || true
fi

echo "[hydra-os] Installing macOS Glassy Aurorae theme (HydraGlass)..."
mkdir -p /usr/share/aurorae/themes/HydraGlass
cp -a "${BUILD_ASSETS}/config/desktop/aurorae/HydraGlass/." /usr/share/aurorae/themes/HydraGlass/

echo "[hydra-os] Installing bundled Dark & Light wallpapers..."
mkdir -p /usr/share/wallpapers/HydraGlass/contents/images
mkdir -p /usr/share/wallpapers/HydraGlassLight/contents/images
if [[ -f "${BUILD_ASSETS}/assets/wallpaper-dark.jpg" ]]; then
  cp "${BUILD_ASSETS}/assets/wallpaper-dark.jpg" /usr/share/wallpapers/HydraGlass/contents/images/1920x1080.jpg
fi
if [[ -f "${BUILD_ASSETS}/assets/wallpaper-light.jpg" ]]; then
  cp "${BUILD_ASSETS}/assets/wallpaper-light.jpg" /usr/share/wallpapers/HydraGlassLight/contents/images/1920x1080.jpg
fi

cat > /usr/share/wallpapers/HydraGlass/metadata.desktop <<'EOF'
[Desktop Entry]
Name=Hydra Glass Dark
X-KDE-PluginInfo-Name=HydraGlass
X-KDE-PluginInfo-Author=hydra-os
EOF

echo "[hydra-os] Generating hydra-os logo for Plymouth & Calamares..."
mkdir -p /usr/share/plymouth/themes/hydra-os /etc/calamares/branding/hydra-os
QT_QPA_PLATFORM=offscreen python3 - <<'PYEOF'
from PyQt5.QtGui import QImage, QPainter, QLinearGradient, QColor, QFont, QPainterPath
from PyQt5.QtCore import Qt

def make_logo(path, size=180):
    img = QImage(size, size, QImage.Format_ARGB32)
    img.fill(Qt.transparent)
    p = QPainter(img)
    p.setRenderHint(QPainter.Antialiasing, True)
    g = QLinearGradient(0, 0, size, size)
    g.setColorAt(0.0, QColor("#38BDF8"))
    g.setColorAt(1.0, QColor("#0A84FF"))
    box = QPainterPath()
    box.addRoundedRect(10, 10, size - 20, size - 20, size * 0.24, size * 0.24)
    p.fillPath(box, g)
    p.setPen(QColor("#FFFFFF"))
    p.setFont(QFont("Inter", int(size * 0.42), QFont.Bold))
    p.drawText(img.rect(), Qt.AlignCenter, "H")
    p.end()
    img.save(path)

make_logo("/usr/share/plymouth/themes/hydra-os/logo.png", 160)
make_logo("/etc/calamares/branding/hydra-os/logo.png", 160)
make_logo("/etc/calamares/branding/hydra-os/welcome.png", 260)
PYEOF

echo "[hydra-os] Installing Plymouth boot splash..."
cp -a "${BUILD_ASSETS}/config/boot/plymouth/." /usr/share/plymouth/themes/hydra-os/
plymouth-set-default-theme hydra-os || true
update-initramfs -u || true

echo "[hydra-os] Installing Calamares Disk Installer configuration..."
mkdir -p /etc/calamares/modules
cp -a "${BUILD_ASSETS}/config/calamares/settings.conf" /etc/calamares/settings.conf
cp -a "${BUILD_ASSETS}/config/calamares/branding/hydra-os/branding.desc" /etc/calamares/branding/hydra-os/branding.desc
cp -a "${BUILD_ASSETS}/config/calamares/modules/." /etc/calamares/modules/

echo "[hydra-os] Installing Spotlight, Control Center, Store, Drivers & About utilities..."
mkdir -p /usr/local/share/hydra-os/rofi
install -Dm644 "${BUILD_ASSETS}/config/desktop/rofi/hydra-spotlight.rasi" /usr/local/share/hydra-os/rofi/hydra-spotlight.rasi
install -Dm644 "${BUILD_ASSETS}/config/desktop/rofi/hydra-launchpad.rasi" /usr/local/share/hydra-os/rofi/hydra-launchpad.rasi
install -Dm755 "${BUILD_ASSETS}/config/desktop/control-center/hydra-control-center.py" /usr/local/bin/hydra-control-center
install -Dm755 "${BUILD_ASSETS}/config/system/hydra-drivers" /usr/local/bin/hydra-drivers
install -Dm755 "${BUILD_ASSETS}/config/system/hydra-store" /usr/local/bin/hydra-store
install -Dm755 "${BUILD_ASSETS}/config/system/hydra-about" /usr/local/bin/hydra-about
install -Dm755 "${BUILD_ASSETS}/config/system/hydra-quicklook" /usr/local/bin/hydra-quicklook

mkdir -p /usr/share/kservices5/ServiceMenus
cat > /usr/share/kservices5/ServiceMenus/hydra-quicklook.desktop <<'EOF'
[Desktop Entry]
Type=Service
ServiceTypes=KonqPopupMenu/Plugin
MimeType=all/allfiles;
Actions=quicklook;

[Desktop Action quicklook]
Name=Quick Look
Icon=quickview
Exec=/usr/local/bin/hydra-quicklook %f
EOF

cat > /usr/local/bin/hydra-spotlight <<'EOF'
#!/usr/bin/env bash
exec rofi -show drun -theme /usr/local/share/hydra-os/rofi/hydra-spotlight.rasi
EOF
chmod +x /usr/local/bin/hydra-spotlight

cat > /usr/local/bin/hydra-launchpad <<'EOF'
#!/usr/bin/env bash
exec rofi -show drun -theme /usr/local/share/hydra-os/rofi/hydra-launchpad.rasi
EOF
chmod +x /usr/local/bin/hydra-launchpad

cat > /usr/share/applications/hydra-launchpad.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Launchpad
Comment=Fullscreen macOS-style app grid (Meta+A)
Exec=/usr/local/bin/hydra-launchpad
Icon=view-app-grid-symbolic
Categories=Utility;
EOF

cat > /usr/share/applications/hydra-control-center.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Hydra Control Center
Comment=Glassy quick settings & performance panel
Exec=/usr/local/bin/hydra-control-center
Icon=preferences-system
Categories=Settings;System;
EOF

cat > /usr/share/applications/hydra-spotlight.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Hydra Spotlight
Comment=Instant app & file launcher (Super + Space)
Exec=/usr/local/bin/hydra-spotlight
Icon=system-search
Categories=Utility;
EOF

cat > /usr/share/applications/hydra-store.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Hydra App Store
Comment=Install Steam, Heroic, Discord, Spotify, Blender and more via Flathub
Exec=/usr/local/bin/hydra-store
Icon=system-software-install
Categories=System;Utility;
EOF

cat > /usr/share/applications/hydra-drivers.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Hydra GPU Drivers
Comment=Detect GPU and install NVIDIA drivers if needed
Exec=kitty -e /usr/local/bin/hydra-drivers
Icon=preferences-desktop-display
Categories=Settings;HardwareSettings;
EOF

cat > /usr/share/applications/hydra-about.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=About hydra-os
Comment=View system version, kernel, CPU, RAM and GPU specs
Exec=/usr/local/bin/hydra-about
Icon=help-about
Categories=System;
EOF

cat > /usr/share/applications/install-hydra-os.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Install hydra-os
Comment=Install hydra-os permanently to SSD / NVMe / HDD
Exec=sudo -E calamares
Icon=drive-harddisk
Categories=System;
Terminal=false
EOF

echo "[hydra-os] Registering Wine + DXVK + VKD3D one-click .exe handler..."
install -Dm755 "${BUILD_ASSETS}/config/wine/hydra-wine-run" /usr/local/bin/hydra-wine-run
install -Dm644 "${BUILD_ASSETS}/config/wine/hydra-wine-exe.desktop" /usr/share/applications/hydra-wine-exe.desktop

mkdir -p /usr/share/mime/packages
cat > /usr/share/mime/packages/hydra-exe.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<mime-info xmlns="http://www.freedesktop.org/standards/shared-mime-info">
  <mime-type type="application/x-ms-dos-executable">
    <comment>Windows Executable (.exe)</comment>
    <glob pattern="*.exe"/>
    <glob pattern="*.EXE"/>
  </mime-type>
</mime-info>
EOF
update-mime-database /usr/share/mime
update-desktop-database /usr/share/applications

echo "[hydra-os] Deploying default desktop & Arabic keyboard configs to /etc/skel..."
mkdir -p /etc/skel/.config/kitty /etc/skel/Desktop
install -Dm644 "${BUILD_ASSETS}/config/desktop/kwinrc" /etc/skel/.config/kwinrc
install -Dm644 "${BUILD_ASSETS}/config/desktop/kdeglobals" /etc/skel/.config/kdeglobals
install -Dm644 "${BUILD_ASSETS}/config/desktop/kglobalshortcutsrc" /etc/skel/.config/kglobalshortcutsrc
install -Dm644 "${BUILD_ASSETS}/config/desktop/kxkbrc" /etc/skel/.config/kxkbrc
install -Dm644 "${BUILD_ASSETS}/config/desktop/plasmarc" /etc/skel/.config/plasmarc
install -Dm644 "${BUILD_ASSETS}/config/desktop/plasma-org.kde.plasma.desktop-appletsrc" /etc/skel/.config/plasma-org.kde.plasma.desktop-appletsrc
install -Dm644 "${BUILD_ASSETS}/config/desktop/kitty/kitty.conf" /etc/skel/.config/kitty/kitty.conf
cp /usr/share/applications/install-hydra-os.desktop /etc/skel/Desktop/install-hydra-os.desktop
chmod +x /etc/skel/Desktop/install-hydra-os.desktop

cat > /etc/skel/.config/mimeapps.list <<'EOF'
[Default Applications]
application/x-ms-dos-executable=hydra-wine-exe.desktop;
application/x-msdownload=hydra-wine-exe.desktop;
application/vnd.microsoft.portable-executable=hydra-wine-exe.desktop;
x-scheme-handler/http=firefox-esr.desktop;
x-scheme-handler/https=firefox-esr.desktop;
EOF

echo "[hydra-os] Installing macOS-style smooth fonts, natural trackpad & gesture configs..."
install -Dm644 "${BUILD_ASSETS}/config/desktop/fonts/local.conf" /etc/fonts/local.conf
fc-cache -f || true
install -Dm644 "${BUILD_ASSETS}/config/desktop/input/30-hydra-touchpad.conf" /etc/X11/xorg.conf.d/30-hydra-touchpad.conf
install -Dm644 "${BUILD_ASSETS}/config/desktop/touchegg/touchegg.conf" /etc/skel/.config/touchegg/touchegg.conf
install -Dm755 "${BUILD_ASSETS}/config/system/hydra-mac-keys" /usr/local/bin/hydra-mac-keys
install -Dm644 "${BUILD_ASSETS}/config/desktop/autostart/hydra-mac-keys.desktop" /etc/skel/.config/autostart/hydra-mac-keys.desktop

echo "[hydra-os] Enabling GTK Global Menu (unified macOS top menu bar)..."
if ! grep -q "appmenu-gtk-module" /etc/environment 2>/dev/null; then
  cat >> /etc/environment <<'EOF'
GTK_MODULES=appmenu-gtk-module
UBUNTU_MENUPROXY=1
EOF
fi

echo "[hydra-os] Running WhiteSur open-source macOS parity installer..."
bash "${BUILD_ASSETS}/scripts/install-whitesur.sh" || true

echo "[hydra-os] Creating live user (hydra) & configuring SDDM..."
bash "${BUILD_ASSETS}/config/system/live-user.sh"
mkdir -p /etc/sddm.conf.d
install -Dm644 "${BUILD_ASSETS}/config/system/sddm.conf" /etc/sddm.conf.d/hydra.conf

# Activate WhiteSur icon/cursor/SDDM themes automatically if installed cleanly
if [[ -d /usr/share/icons/WhiteSur-dark ]]; then
  sed -i 's/^Theme=.*/Theme=WhiteSur-dark/' /etc/skel/.config/kdeglobals /home/hydra/.config/kdeglobals || true
fi
if [[ -d /usr/share/icons/WhiteSur-cursors ]]; then
  sed -i 's/^CursorTheme=.*/CursorTheme=WhiteSur-cursors/' /etc/sddm.conf.d/hydra.conf || true
fi
if [[ -d /usr/share/sddm/themes/WhiteSur-dark ]]; then
  sed -i 's/^Current=.*/Current=WhiteSur-dark/' /etc/sddm.conf.d/hydra.conf || true
fi

echo "[hydra-os] Enabling core services..."
systemctl enable NetworkManager || true
systemctl enable bluetooth || true
systemctl enable sddm || true
systemctl enable zramswap || true
systemctl enable ufw || true
systemctl enable touchegg || true
systemctl set-default graphical.target

echo "[hydra-os] Configuring OS identity..."
cat > /etc/os-release <<'EOF'
PRETTY_NAME="hydra-os 1.0 (Glass)"
NAME="hydra-os"
VERSION_ID="1.0"
VERSION="1.0 (Glass)"
ID=hydra-os
ID_LIKE=debian
HOME_URL="https://github.com/"
EOF
