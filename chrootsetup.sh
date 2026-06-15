#!/bin/bash
# ============================================================
#  Andfree OS — Chroot Setup Script
#  Runs INSIDE the chroot to configure the full OS
# ============================================================

set -e

export DEBIAN_FRONTEND=noninteractive
export LANG=C.UTF-8

log() { echo "[chroot] $1"; }

# ── Hostname & locale ────────────────────────────────────────
log "Setting hostname and locale..."
echo "andfree" > /etc/hostname
echo "127.0.1.1 andfree" >> /etc/hosts
echo "en_US.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen

# ── APT sources ──────────────────────────────────────────────
log "Configuring APT sources..."
cat > /etc/apt/sources.list <<EOF
deb http://archive.ubuntu.com/ubuntu noble main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu noble-updates main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu noble-security main restricted universe multiverse
EOF

apt-get update -qq

# ── Kernel ───────────────────────────────────────────────────
log "Installing kernel..."
apt-get install -y --no-install-recommends \
    linux-image-generic \
    linux-headers-generic \
    initramfs-tools \
    live-boot \
    systemd-sysv

# ── Core system utilities ────────────────────────────────────
log "Installing core utilities..."
apt-get install -y \
    bash-completion \
    curl wget git nano vim \
    network-manager \
    openssh-client \
    zip unzip tar \
    usbutils pciutils \
    htop neofetch \
    pulseaudio \
    bluetooth bluez \
    printer-driver-gutenprint \
    fonts-ubuntu fonts-noto fonts-noto-color-emoji

# ── Desktop Environment (GNOME minimal) ─────────────────────
log "Installing GNOME desktop..."
apt-get install -y \
    gnome-shell \
    gnome-terminal \
    gnome-control-center \
    gnome-tweaks \
    gnome-software \
    nautilus \
    gdm3 \
    gedit \
    evince \
    eog \
    file-roller \
    gnome-calculator \
    gnome-system-monitor \
    gnome-disk-utility \
    gvfs gvfs-backends

# Set GDM as default display manager
echo "/usr/sbin/gdm3" > /etc/X11/default-display-manager

# ── Waydroid (Android/APK support) ──────────────────────────
log "Installing Waydroid for APK support..."

# Add Waydroid repository
curl -fsSL https://repo.waydro.id/waydroid.gpg \
    | gpg --dearmor -o /usr/share/keyrings/waydroid.gpg

echo "deb [signed-by=/usr/share/keyrings/waydroid.gpg] \
https://repo.waydro.id/ noble main" \
    > /etc/apt/sources.list.d/waydroid.list

apt-get update -qq
apt-get install -y waydroid

# Enable kernel modules needed by Waydroid
cat >> /etc/modules <<EOF
binder_linux
ashmem_linux
EOF

# ── ADB & APK tools ─────────────────────────────────────────
log "Installing ADB and APK tools..."
apt-get install -y \
    adb \
    android-tools-fastboot

# Install APKTool for APK inspection
wget -q https://raw.githubusercontent.com/iBotPeaches/Apktool/master/scripts/linux/apktool \
    -O /usr/local/bin/apktool-script
wget -q https://bitbucket.org/iBotPeaches/apktool/downloads/apktool_2.9.3.jar \
    -O /usr/local/bin/apktool.jar 2>/dev/null || true
chmod +x /usr/local/bin/apktool-script

# ── Andfree OS branding ──────────────────────────────────────
log "Applying Andfree OS branding..."

# OS release info
cat > /etc/os-release <<EOF
NAME="Andfree OS"
VERSION="1.0 (Noble)"
ID=andfree
ID_LIKE=ubuntu
PRETTY_NAME="Andfree OS 1.0"
VERSION_ID="1.0"
HOME_URL="https://andfree.os"
SUPPORT_URL="https://andfree.os/support"
BUG_REPORT_URL="https://andfree.os/bugs"
UBUNTU_CODENAME=noble
EOF

# Issue file
cat > /etc/issue <<EOF

  █████╗ ███╗   ██╗██████╗ ███████╗██████╗ ███████╗███████╗
 ██╔══██╗████╗  ██║██╔══██╗██╔════╝██╔══██╗██╔════╝██╔════╝
 ███████║██╔██╗ ██║██║  ██║█████╗  ██████╔╝█████╗  █████╗  
 ██╔══██║██║╚██╗██║██║  ██║██╔══╝  ██╔══██╗██╔══╝  ██╔══╝  
 ██║  ██║██║ ╚████║██████╔╝██║     ██║  ██║███████╗███████╗
 ╚═╝  ╚═╝╚═╝  ╚═══╝╚═════╝ ╚═╝     ╚═╝  ╚═╝╚══════╝╚══════╝
 
 Version 1.0 — Free Linux + Android APK Support
 \n \l

EOF

# MOTD
cat > /etc/motd <<EOF

Welcome to Andfree OS 1.0
  → Run APKs:     waydroid app install /path/to/app.apk
  → Start Android: waydroid session start
  → Install apps:  gnome-software
  → Help:          andfree-help

EOF

# ── andfree-help CLI tool ────────────────────────────────────
cat > /usr/local/bin/andfree-help <<'HELP'
#!/bin/bash
echo ""
echo "  Andfree OS — Quick Help"
echo "  ─────────────────────────────────────────────"
echo ""
echo "  APK / Android Support (Waydroid):"
echo "    waydroid session start          Start Android layer"
echo "    waydroid app install app.apk    Install an APK file"
echo "    waydroid app list               List installed Android apps"
echo "    waydroid app launch <package>   Launch an Android app"
echo "    waydroid session stop           Stop Android layer"
echo ""
echo "  ADB (advanced):"
echo "    adb devices                     List connected devices"
echo "    adb install app.apk             Install APK via ADB"
echo "    adb shell                       Open Android shell"
echo ""
echo "  System:"
echo "    neofetch                        System info"
echo "    andfree-help                    Show this help"
echo ""
HELP
chmod +x /usr/local/bin/andfree-help

# ── Default user: andfree ────────────────────────────────────
log "Creating default user..."
useradd -m -s /bin/bash -G sudo,audio,video,plugdev,netdev andfree
echo "andfree:andfree" | chpasswd
echo "root:andfree" | chpasswd

# Auto-login via GDM
mkdir -p /etc/gdm3
cat >> /etc/gdm3/custom.conf <<EOF
[daemon]
AutomaticLoginEnable=true
AutomaticLogin=andfree
EOF

# ── Enable services ──────────────────────────────────────────
log "Enabling services..."
systemctl enable NetworkManager
systemctl enable gdm3
systemctl enable bluetooth || true

# ── Waydroid first-run setup helper ─────────────────────────
cat > /etc/profile.d/waydroid-init.sh <<'EOF'
#!/bin/bash
# Auto-initialize Waydroid on first login if not already done
if [ ! -f /var/lib/waydroid/.initialized ] && [ "$USER" = "andfree" ]; then
    echo ""
    echo "  First run: Setting up Android layer for APK support..."
    echo "  This downloads Android system images (~500MB)."
    read -p "  Set up now? [Y/n]: " choice
    case "$choice" in
        n|N) echo "  Run 'sudo waydroid init' later to set up APK support." ;;
        *)
            sudo waydroid init -s GAPPS 2>/dev/null || sudo waydroid init
            sudo touch /var/lib/waydroid/.initialized
            echo "  ✅ Android layer ready! Use: waydroid app install yourapp.apk"
            ;;
    esac
fi
EOF
chmod +x /etc/profile.d/waydroid-init.sh

# ── Clean up ─────────────────────────────────────────────────
log "Cleaning up..."
apt-get autoremove -y
apt-get clean
rm -rf /var/lib/apt/lists/*
rm -f /etc/resolv.conf

log "Chroot setup complete."