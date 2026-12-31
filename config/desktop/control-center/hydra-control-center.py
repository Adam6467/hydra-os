#!/usr/bin/env python3
"""
hydra-os Glassy Control Center
Frameless translucent popup inspired by macOS Control Center.
Controls: Wi-Fi, Bluetooth, Dark/Light Mode, Focus (DND), Volume, Brightness, CPU/RAM/GPU telemetry.
"""
import os
import subprocess
import sys
import psutil
from PyQt5.QtCore import Qt, QTimer
from PyQt5.QtGui import QColor, QFont, QPainter, QPainterPath, QPen
from PyQt5.QtWidgets import (
    QApplication,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QPushButton,
    QSlider,
    QVBoxLayout,
    QWidget,
)


def run_cmd(cmd):
    try:
        return subprocess.check_output(cmd, shell=True, text=True, stderr=subprocess.DEVNULL).strip()
    except Exception:
        return ""


class ToggleTile(QPushButton):
    def __init__(self, title, subtitle, initial=False, accent="#0A84FF"):
        super().__init__()
        self.title = title
        self.subtitle = subtitle
        self.accent = accent
        self.setCheckable(True)
        self.setChecked(initial)
        self.setFixedHeight(58)
        self.setCursor(Qt.PointingHandCursor)
        self.update_style()
        self.toggled.connect(lambda _: self.update_style())

    def update_style(self):
        if self.isChecked():
            bg = "rgba(10, 132, 255, 0.24)"
            border = "rgba(10, 132, 255, 0.55)"
            badge = "#0A84FF"
            sub = "On"
        else:
            bg = "rgba(255, 255, 255, 0.06)"
            border = "rgba(255, 255, 255, 0.12)"
            badge = "rgba(255,255,255,0.16)"
            sub = self.subtitle
        self.setText(f"  {self.title}\n  {sub}")
        self.setStyleSheet(f"""
            QPushButton {{
                text-align: left;
                padding: 8px 12px;
                border-radius: 14px;
                border: 1px solid {border};
                background-color: {bg};
                color: #F3F6FA;
                font-family: Inter, sans-serif;
                font-size: 12px;
                font-weight: 600;
            }}
            QPushButton:hover {{
                background-color: rgba(255, 255, 255, 0.14);
            }}
        """)


class HydraControlCenter(QWidget):
    def __init__(self):
        super().__init__()
        self.setWindowFlags(
            Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
        )
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setFixedWidth(340)

        self.dark_mode = True
        self.build_ui()
        self.position_top_right()

        self.timer = QTimer(self)
        self.timer.timeout.connect(self.refresh_perf)
        self.timer.start(1500)
        self.refresh_perf()

    def build_ui(self):
        root = QVBoxLayout(self)
        root.setContentsMargins(16, 16, 16, 16)
        root.setSpacing(12)

        header = QHBoxLayout()
        title = QLabel("Control Center")
        title.setStyleSheet("color: #F3F6FA; font-size: 14px; font-weight: 700;")
        close_btn = QPushButton("×")
        close_btn.setFixedSize(24, 24)
        close_btn.clicked.connect(self.close)
        close_btn.setStyleSheet("""
            QPushButton {
                background: rgba(255,255,255,0.1);
                color: #E2E8F0;
                border-radius: 12px;
                border: none;
                font-size: 15px;
            }
            QPushButton:hover { background: rgba(255,95,87,0.85); color: white; }
        """)
        header.addWidget(title)
        header.addStretch()
        header.addWidget(close_btn)
        root.addLayout(header)

        grid = QGridLayout()
        grid.setSpacing(8)

        wifi_on = "enabled" in run_cmd("nmcli radio wifi").lower()
        bt_on = "powered: yes" in run_cmd("bluetoothctl show").lower()

        self.wifi_tile = ToggleTile("Wi-Fi", "Off", initial=wifi_on)
        self.wifi_tile.toggled.connect(self.toggle_wifi)

        self.bt_tile = ToggleTile("Bluetooth", "Off", initial=bt_on)
        self.bt_tile.toggled.connect(self.toggle_bluetooth)

        self.theme_tile = ToggleTile("Dark Mode", "Light", initial=True)
        self.theme_tile.toggled.connect(self.toggle_theme)

        self.focus_tile = ToggleTile("Focus", "Off", initial=False)
        self.focus_tile.toggled.connect(self.toggle_focus)

        mac_on = run_cmd("/usr/local/bin/hydra-mac-keys status").endswith("on")
        self.mac_tile = ToggleTile("macOS Cmd", "Off", initial=mac_on)
        self.mac_tile.toggled.connect(self.toggle_mac_keys)

        grid.addWidget(self.wifi_tile, 0, 0)
        grid.addWidget(self.bt_tile, 0, 1)
        grid.addWidget(self.theme_tile, 1, 0)
        grid.addWidget(self.focus_tile, 1, 1)
        grid.addWidget(self.mac_tile, 2, 0, 1, 2)
        root.addLayout(grid)

        # Volume slider
        vol_val = run_cmd("pamixer --get-volume")
        vol_num = int(vol_val) if vol_val.isdigit() else 65
        root.addWidget(self.make_slider_row("Sound", vol_num, self.set_volume))

        # Brightness slider
        br_val = run_cmd("brightnessctl -m | cut -d, -f4 | tr -d '%'")
        br_num = int(br_val) if br_val.isdigit() else 80
        root.addWidget(self.make_slider_row("Display", br_num, self.set_brightness))

        # Live performance card
        self.perf_label = QLabel("CPU —  |  RAM —  |  GPU Ready")
        self.perf_label.setAlignment(Qt.AlignCenter)
        self.perf_label.setStyleSheet("""
            background: rgba(255,255,255,0.06);
            border: 1px solid rgba(255,255,255,0.12);
            border-radius: 12px;
            color: #DCE5F2;
            padding: 10px;
            font-family: 'JetBrains Mono', monospace;
            font-size: 11px;
        """)
        root.addWidget(self.perf_label)

    def make_slider_row(self, label_text, initial, callback):
        box = QWidget()
        box.setStyleSheet("""
            background: rgba(255,255,255,0.06);
            border: 1px solid rgba(255,255,255,0.12);
            border-radius: 12px;
        """)
        lay = QVBoxLayout(box)
        lay.setContentsMargins(12, 8, 12, 10)
        lay.setSpacing(6)
        lbl = QLabel(label_text)
        lbl.setStyleSheet("border: none; background: transparent; color: #E2E8F0; font-size: 11px; font-weight: 600;")
        slider = QSlider(Qt.Horizontal)
        slider.setRange(0, 100)
        slider.setValue(initial)
        slider.valueChanged.connect(callback)
        slider.setStyleSheet("""
            QSlider { border: none; background: transparent; }
            QSlider::groove:horizontal { height: 6px; background: rgba(255,255,255,0.18); border-radius: 3px; }
            QSlider::sub-page:horizontal { background: #E5ECF5; border-radius: 3px; }
            QSlider::handle:horizontal { background: #FFFFFF; width: 16px; height: 16px; margin: -5px 0; border-radius: 8px; }
        """)
        lay.addWidget(lbl)
        lay.addWidget(slider)
        return box

    def toggle_wifi(self, checked):
        subprocess.Popen(["nmcli", "radio", "wifi", "on" if checked else "off"])

    def toggle_bluetooth(self, checked):
        subprocess.Popen(["bluetoothctl", "power", "on" if checked else "off"])

    def toggle_theme(self, checked):
        self.dark_mode = checked
        scheme = "BreezeDark" if checked else "BreezeLight"
        subprocess.Popen(["plasma-apply-colorscheme", scheme])

    def toggle_focus(self, checked):
        mode = "true" if checked else "false"
        subprocess.Popen([
            "dbus-send", "--session", "--dest=org.freedesktop.Notifications",
            "/org/freedesktop/Notifications", "org.freedesktop.DBus.Properties.Set",
            "string:org.freedesktop.Notifications", "string:Inhibited",
            f"variant:boolean:{mode}"
        ])

    def toggle_mac_keys(self, checked):
        subprocess.Popen(["/usr/local/bin/hydra-mac-keys", "on" if checked else "off"])

    def set_volume(self, value):
        subprocess.Popen(["pamixer", "--set-volume", str(value)])

    def set_brightness(self, value):
        subprocess.Popen(["brightnessctl", "set", f"{max(5, value)}%"])

    def refresh_perf(self):
        cpu = psutil.cpu_percent(interval=None)
        ram = psutil.virtual_memory().percent
        gpu_txt = "Vulkan"
        for card in ("card0", "card1"):
            path = f"/sys/class/drm/{card}/device/gpu_busy_percent"
            if os.path.exists(path):
                try:
                    gpu_txt = f"GPU {open(path).read().strip()}%"
                    break
                except Exception:
                    pass
        self.perf_label.setText(f"CPU {cpu:4.1f}%  ·  RAM {ram:4.1f}%  ·  {gpu_txt}")

    def position_top_right(self):
        screen = QApplication.primaryScreen().availableGeometry()
        self.adjustSize()
        x = screen.right() - self.width() - 12
        y = screen.top() + 36
        self.move(x, y)

    def paintEvent(self, _event):
        p = QPainter(self)
        p.setRenderHint(QPainter.Antialiasing, True)
        path = QPainterPath()
        path.addRoundedRect(1, 1, self.width() - 2, self.height() - 2, 20, 20)
        p.fillPath(path, QColor(24, 29, 40, 212))
        p.setPen(QPen(QColor(255, 255, 255, 42), 1))
        p.drawPath(path)

    def keyPressEvent(self, event):
        if event.key() == Qt.Key_Escape:
            self.close()


if __name__ == "__main__":
    app = QApplication(sys.argv)
    win = HydraControlCenter()
    win.show()
    sys.exit(app.exec_())
