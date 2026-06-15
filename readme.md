# Andfree OS

**Free Linux + Android APK Support**  
A Ubuntu-based operating system that lets you run both Linux and Android apps — including APK sideloading — for free, forever.

---

## What is Andfree OS?

Andfree OS is an **Ubuntu 24.04-based Linux distribution** that ships with:

- A clean **GNOME desktop** experience
- **Waydroid** — a full Android container that lets you install and run any APK
- A **one-click APK Installer** (just double-click any `.apk` file)
- **Flatpak** + Flathub for Linux app installs (no Snap)
- No telemetry, no tracking, no ads — **completely free and open**

---

## Files in This Project

| File | Purpose |
|------|---------|
| `build.sh` | Main build script — creates the bootable ISO |
| `chroot-setup.sh` | Runs inside the Ubuntu chroot, installs everything |
| `grub.cfg` | GRUB bootloader config (BIOS + UEFI) |
| `apk-installer.py` | GUI APK installer tool (GTK3 + Python) |
| `packages.list` | All packages in the OS — edit to customize |
| `post-install.sh` | First-run setup (also works on existing Ubuntu) |
| `README.md` | This file |

---

## How to Build the ISO

### Requirements
- Ubuntu 22.04+ or Debian 12+ build machine
- ~20GB free disk space
- Internet connection
- Root access

### Build steps

```bash
# 1. Clone / download these files
git clone https://github.com/yourname/andfree-os
cd andfree-os

# 2. Run the build script
sudo bash build.sh

# 3. Flash to USB
sudo dd if=AndfreeOS-1.0-amd64.iso of=/dev/sdX bs=4M status=progress && sync
# Replace /dev/sdX with your USB drive (find it with: lsblk)
```

The build takes **20–40 minutes** depending on your internet speed and CPU.

---

## Install on an Existing Ubuntu/Debian System

If you already have Ubuntu 22.04+ or 24.04 and just want APK support + the Andfree tools:

```bash
sudo bash post-install.sh
```

This will:
- Install and configure Waydroid
- Set up the APK Installer GUI
- Register `.apk` files to open with the installer
- Add Flatpak + Flathub
- Remove Snap

---

## Using APKs

### Method 1 — Double-click (easiest)
1. Download any `.apk` file
2. Double-click it in the file manager
3. Click **Install** in the APK Installer window

### Method 2 — Terminal
```bash
# Start the Android layer (first time or after reboot)
waydroid session start

# Install an APK
waydroid app install /path/to/yourapp.apk

# List installed Android apps
waydroid app list

# Launch an app
waydroid app launch com.example.app

# Stop Android layer
waydroid session stop
```

### Method 3 — ADB
```bash
adb connect localhost:5555
adb install yourapp.apk
```

---

## Where to Get APKs

Since Andfree OS uses Waydroid (not Google Play by default), you can install APKs from:

- **[F-Droid](https://f-droid.org)** — Free/open-source Android apps (recommended)
- **[APKMirror](https://apkmirror.com)** — Verified APK mirror of Play Store apps
- **[APKPure](https://apkpure.com)** — Large APK library
- Your own APK files from any source

> **Tip:** Choose the **GAPPS** image during `post-install.sh` to get Google Play Store support.

---

## System Requirements

| Component | Minimum | Recommended |
|-----------|---------|-------------|
| CPU | 64-bit dual-core | Quad-core+ |
| RAM | 4 GB | 8 GB+ |
| Storage | 20 GB | 50 GB+ |
| GPU | Any with OpenGL | Vulkan-capable |
| Virtualization | — | VT-x/AMD-V enabled (for Waydroid) |

---

## Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| `Super` | Activities overview |
| `Super + A` | App drawer |
| `Super + T` | Open terminal |
| `Ctrl + Alt + T` | Open terminal |
| `Super + L` | Lock screen |

---

## Troubleshooting

**Waydroid won't start**
```bash
sudo waydroid init       # Re-initialize
sudo systemctl restart waydroid-container
```

**APK installer fails**
```bash
# Check Waydroid status
waydroid status

# View logs
sudo waydroid log
```

**Can't install APK — "blocked by policy"**
```bash
# Enable unknown sources inside Waydroid
waydroid shell pm set-install-location 0
```

**Slow Android apps**
Enable hardware acceleration in Waydroid settings and make sure `vulkan` drivers are installed.

---

## License

Andfree OS is free software. The build scripts and tools in this repository are released under the **MIT License**.

The OS image itself is built from Ubuntu (Canonical), GNOME, Waydroid, and other open-source components — each under their respective licenses (GPL, Apache 2.0, etc.).

---

## Contributing

Pull requests welcome. See `packages.list` to add/remove packages, and `chroot-setup.sh` to change how the OS is configured.

---

*Andfree OS — Free Linux + Android, no strings attached.*