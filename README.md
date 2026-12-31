# hydra-os 1.0 (Glass Edition)

نظام تشغيل **كامل وقابل للتثبيت الدائم على الهارد/SSD** مبني على **Debian 12 (Bookworm)** بواجهة **macOS Glassy** (KDE Plasma + KWin Blur + HydraGlass Traffic Lights + Spotlight + Control Center) مع إقلاع رسومي **Plymouth** وخلفيات مدمجة عالية الدقة، ويُبنى تلقائياً على **GitHub Actions** لينتج ملف `hydra-os.iso`.

## مميزات النظام الكامل
- **مثبّت قرص حقيقي (Calamares):** زر **Install hydra-os** على سطح المكتب لتثبيت النظام دائماً على SSD/NVMe مع دعم Dual-Boot بجانب Windows وتشفير القرص.
- **الإقلاع والواجهة:** Plymouth Boot Splash، خلفيتان مدمجتان (`wallpaper-dark.jpg` و `wallpaper-light.jpg`)، ثيم نوافذ **HydraGlass** بأزرار Traffic Lights، **Spotlight**، **Control Center**، وكيبورد عربي/إنجليزي جاهز (`Alt + Shift`).
- **تطبيقات يومية كاملة:** Firefox ESR، Dolphin (مع معاينة الصور والفيديو)، Gwenview، Okular، Spectacle، Ark (ZIP/7z/RAR)، KCalc، دعم AppImage (`libfuse2`)، ومتجر **Hydra App Store** عبر **Flatpak / Flathub**.
- **البرمجة والتطوير:** VSCodium (`code`), Git, Python 3, Node.js, npm, Build Essential, Kitty Glass Terminal.
- **الألعاب وتشغيل `.exe`:** Wine 64/32، **DXVK 2.4.1** (DX9/10/11)، **VKD3D-Proton 2.13** (DX12)، Winetricks، Lutris، GameMode، MangoHud، وفتح ملفات `.exe` بضغطة واحدة.
- **صناعة المحتوى:** FFmpeg، Kdenlive، GIMP، OBS Studio، VLC.
- **الأمان والعتاد:** أداة `hydra-drivers` لاكتشاف كرت الشاشة وتثبيت تعريفات NVIDIA، ضغط الذاكرة `zram (zstd)`، وجدار حماية `UFW`.

## الاختصارات
- `Super + Space` — Spotlight Launcher
- `Super + Shift + C` — Control Center
- `Super + Return` — Kitty Terminal
- `Super + E` — File Manager (Dolphin)
- `Alt + Shift` — تبديل اللغة (عربي / إنجليزي)

## البناء على GitHub Actions
1. ارفع محتويات مجلد `hydra-os` كاملةً (بما فيها مجلد `.github/` و `assets/`) إلى مستودع GitHub جديد.
2. افتح تبويب **Actions** وشغّل **Build hydra-os ISO** (أو يبدأ تلقائياً عند كل `push` على `main`).
3. نزّل **`hydra-os-iso`** من قسم **Artifacts** لتحصل على ملف `hydra-os.iso` وملف التحقق `sha256`.

## بيانات الدخول في وضع Live
- المستخدم: `hydra`
- كلمة المرور: `hydra` (مع `sudo` بدون كلمة مرور — يُحذف تلقائياً بعد التثبيت على القرص)
