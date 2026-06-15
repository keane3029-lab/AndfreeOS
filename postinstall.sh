#!/bin/bash
# ============================================================
#  Andfree OS — Post-Install Setup Script
#  Runs automatically after the OS is installed to disk.
#  Also usable as a manual first-run setup on any
#  Ubuntu/Debian system to turn it into Andfree OS.
#
#  Usage:  sudo bash post-install.sh
# ============================================================

set -e

# Colors
RED='\033[0;31m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'
YELLOW='\033[1;33m'; BOLD='\033[1m'; NC='\033[0m'

log()     { echo -e "${CYAN}[Andfree]${NC} $1"; }
ok()      { echo -e "${GREEN}  ✅${NC} $1"; }
warn()    { echo -e "${YELLOW}  ⚠️ ${NC} $1"; }
section() { echo -e "\n${BOLD}── $1 ──${NC}"; }

# ── Root check ───────────────────────────────────────────────
[[ "$EUID" -ne 0 ]] && { echo "Run as root: sudo bash post-install.sh"; exit 1; }

clear
echo ""
echo -e "${CYAN}"
echo "  ┌──────────────────────────────────────────┐"
echo "  │        Andfree OS — First-Run Setup      │"
echo "  │   Linux + Android APK Support, Free 🆓   │"
echo "  └──────────────────────────────────────────┘"
echo -e "${NC}"
echo ""

# Get the current non-root user
REAL_USER="${SUDO_USER:-$(logname 2>/dev/null || echo andfree)}"
log "Setting up for user: $REAL_USER"
sleep 1

# ────────────────────────────────────────────────────────────
section "System Updates"
# ────────────────────────────────────────────────────────────
log "Updating package lists..."
apt-get update -qq
ok "Package lists updated"

log "Upgrading installed packages..."
apt-get upgrade -y -qq
ok "System packages upgraded"

# ────────────────────────────────────────────────────────────
section "Kernel Modules for Waydroid"
# ────────────────────────────────────────────────────────────
log "Loading binder and ashmem kernel modules..."

# Try loading pre-built modules first
modprobe binder_linux 2>/dev/null && ok "binder_linux loaded" || {
    warn "binder_linux not found — installing linux-modules-extra..."
    apt-get install -y -qq linux-modules-extra-"$(uname -r)" 2>/dev/null || {
        warn "Could not install kernel modules. Will try binder-linux-dkms..."
        apt-get install -y -qq binder-linux-dkms 2>/dev/null || \
            warn "binder_linux unavailable. Waydroid may need a kernel upgrade."
    }
    modprobe binder_linux 2>/dev/null || warn "binder_linux still not available."
}

modprobe ashmem_linux 2>/dev/null && ok "ashmem_linux loaded" || \
    warn "ashmem_linux not available (may not be needed on newer kernels)"

# Persist modules on boot
grep -q "binder_linux" /etc/modules 2>/dev/null || echo "binder_linux" >> /etc/modules
grep -q "ashmem_linux" /etc/modules 2>/dev/null || echo "ashmem_linux" >> /etc/modules

# ────────────────────────────────────────────────────────────
section "Waydroid (Android/APK Support)"
# ────────────────────────────────────────────────────────────

if ! command -v waydroid &>/dev/null; then
    log "Adding Waydroid repository..."
    curl -fsSL https://repo.waydro.id/waydroid.gpg \
        | gpg --dearmor -o /usr/share/keyrings/waydroid.gpg

    CODENAME=$(. /etc/os-release && echo "$UBUNTU_CODENAME")
    echo "deb [signed-by=/usr/share/keyrings/waydroid.gpg] \
https://repo.waydro.id/ $CODENAME main" \
        > /etc/apt/sources.list.d/waydroid.list

    apt-get update -qq
    apt-get install -y waydroid
    ok "Waydroid installed"
else
    ok "Waydroid already installed"
fi

log "Initializing Waydroid with Android image (downloads ~500MB)..."
echo ""
echo -e "  ${YELLOW}Choose Android image type:${NC}"
echo "  1) Vanilla  — Pure AOSP, no Google (recommended, smaller)"
echo "  2) GAPPS    — Includes Google Play Store (larger)"
echo ""
read -p "  Enter choice [1/2, default=1]: " img_choice

case "$img_choice" in
    2) WAYDROID_IMG="-s GAPPS" ;;
    *) WAYDROID_IMG="" ;;
esac

waydroid init $WAYDROID_IMG && ok "Waydroid initialized" || \
    warn "Waydroid init failed. Run 'sudo waydroid init' manually."

# ────────────────────────────────────────────────────────────
section "APK Installer Tool"
# ────────────────────────────────────────────────────────────
log "Installing APK Installer GUI..."

# Install the APK installer script
cp "$(dirname "$0")/apk-installer.py" /usr/local/bin/andfree-apk-install
chmod +x /usr/local/bin/andfree-apk-install

# Install Python GTK dependency
apt-get install -y -qq python3-gi gir1.2-gtk-3.0 gir1.2-notify-0.7 2>/dev/null
ok "APK Installer installed"

# Register APK file association
cat > /usr/share/applications/andfree-apk.desktop <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Andfree APK Installer
Comment=Install Android APK files via Waydroid
Exec=/usr/local/bin/andfree-apk-install %f
Icon=package-x-generic
Terminal=false
MimeType=application/vnd.android.package-archive;
Categories=System;
StartupNotify=true
EOF

update-desktop-database /usr/share/applications/
xdg-mime default andfree-apk.desktop application/vnd.android.package-archive 2>/dev/null || true
ok "APK files now open with Andfree APK Installer"

# ────────────────────────────────────────────────────────────
section "Flatpak App Store"
# ────────────────────────────────────────────────────────────
if ! command -v flatpak &>/dev/null; then
    apt-get install -y -qq flatpak gnome-software-plugin-flatpak
fi
flatpak remote-add --if-not-exists flathub \
    https://dl.flathub.org/repo/flathub.flatpakrepo 2>/dev/null && \
    ok "Flathub app store configured" || warn "Flathub setup failed (check internet)"

# ────────────────────────────────────────────────────────────
section "Andfree OS Branding"
# ────────────────────────────────────────────────────────────
cat > /etc/os-release <<EOF
NAME="Andfree OS"
VERSION="1.0 (Noble)"
ID=andfree
ID_LIKE=ubuntu
PRETTY_NAME="Andfree OS 1.0"
VERSION_ID="1.0"
HOME_URL="https://andfree.os"
EOF

# Remove Snap, replace with Flatpak
log "Removing Snap (using Flatpak instead)..."
snap remove --purge firefox 2>/dev/null || true
apt-get purge -y -qq snapd 2>/dev/null || true
apt-mark hold snapd 2>/dev/null || true
ok "Snap removed, Flatpak is the app store"

# ────────────────────────────────────────────────────────────
section "Setup Complete"
# ────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}  ✅ Andfree OS is ready!${NC}"
echo ""
echo "  What you can do now:"
echo -e "  ${CYAN}→${NC}  Double-click any .apk file to install it"
echo -e "  ${CYAN}→${NC}  Open GNOME Software to install Linux apps"
echo -e "  ${CYAN}→${NC}  Run ${BOLD}waydroid session start${NC} to launch the Android layer"
echo -e "  ${CYAN}→${NC}  Run ${BOLD}andfree-help${NC} for a quick command reference"
echo ""
echo -e "  ${YELLOW}A reboot is recommended.${NC}"
echo ""
read -p "  Reboot now? [Y/n]: " rb
[[ "$rb" != "n" && "$rb" != "N" ]] && reboot || echo "  Reboot later with: sudo reboot"