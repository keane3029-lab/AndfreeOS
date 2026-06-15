#!/bin/bash
# ============================================================
#  Andfree OS — Build Script
#  Builds a bootable ISO based on Ubuntu 24.04 LTS
#  with Waydroid (APK support) pre-installed
# ============================================================

set -e

# ── Config ───────────────────────────────────────────────────
OS_NAME="AndfreeOS"
OS_VERSION="1.0"
ARCH="amd64"
UBUNTU_BASE="ubuntu-24.04"
BUILD_DIR="$(pwd)/build"
CHROOT_DIR="$BUILD_DIR/chroot"
ISO_DIR="$BUILD_DIR/iso"
OUTPUT_ISO="$OS_NAME-$OS_VERSION-$ARCH.iso"

# Colors for output
RED='\033[0;31m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'; NC='\033[0m'

log()  { echo -e "${CYAN}[Andfree]${NC} $1"; }
ok()   { echo -e "${GREEN}[OK]${NC} $1"; }
fail() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# ── Dependency check ─────────────────────────────────────────
check_deps() {
    log "Checking build dependencies..."
    local DEPS=(debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin mtools wget)
    for dep in "${DEPS[@]}"; do
        if ! dpkg -s "$dep" &>/dev/null; then
            log "Installing missing dependency: $dep"
            sudo apt-get install -y "$dep" || fail "Could not install $dep"
        fi
    done
    ok "All build dependencies satisfied."
}

# ── Bootstrap Ubuntu base ────────────────────────────────────
bootstrap_base() {
    log "Bootstrapping Ubuntu 24.04 base into chroot..."
    sudo rm -rf "$CHROOT_DIR"
    sudo mkdir -p "$CHROOT_DIR"
    sudo debootstrap \
        --arch="$ARCH" \
        --include=systemd,dbus,network-manager,sudo,curl,wget,gnupg,ca-certificates,apt-transport-https \
        noble \
        "$CHROOT_DIR" \
        http://archive.ubuntu.com/ubuntu/ \
        || fail "debootstrap failed"
    ok "Base system bootstrapped."
}

# ── Configure inside chroot ──────────────────────────────────
configure_chroot() {
    log "Configuring chroot environment..."

    # Copy resolv.conf for network access inside chroot
    sudo cp /etc/resolv.conf "$CHROOT_DIR/etc/resolv.conf"

    # Mount pseudo filesystems
    sudo mount --bind /dev  "$CHROOT_DIR/dev"
    sudo mount --bind /proc "$CHROOT_DIR/proc"
    sudo mount --bind /sys  "$CHROOT_DIR/sys"

    # Run configuration script inside chroot
    sudo chroot "$CHROOT_DIR" /bin/bash -c "$(cat chroot-setup.sh)" \
        || fail "chroot configuration failed"

    # Unmount pseudo filesystems
    sudo umount "$CHROOT_DIR/dev"  || true
    sudo umount "$CHROOT_DIR/proc" || true
    sudo umount "$CHROOT_DIR/sys"  || true

    ok "Chroot configured."
}

# ── Build ISO image ──────────────────────────────────────────
build_iso() {
    log "Building ISO image..."

    sudo mkdir -p "$ISO_DIR/live"
    sudo mkdir -p "$ISO_DIR/boot/grub"

    # Compress filesystem into squashfs
    log "Compressing filesystem (this may take a while)..."
    sudo mksquashfs "$CHROOT_DIR" "$ISO_DIR/live/filesystem.squashfs" \
        -comp xz -e boot || fail "mksquashfs failed"

    # Copy kernel and initrd from chroot
    sudo cp "$CHROOT_DIR"/boot/vmlinuz-* "$ISO_DIR/boot/vmlinuz"
    sudo cp "$CHROOT_DIR"/boot/initrd.img-* "$ISO_DIR/boot/initrd.img"

    # Copy GRUB config
    sudo cp grub.cfg "$ISO_DIR/boot/grub/grub.cfg"

    # Generate ISO with GRUB bootloader (BIOS + UEFI)
    sudo xorriso -as mkisofs \
        -iso-level 3 \
        -full-iso9660-filenames \
        -volid "$OS_NAME" \
        -output "$OUTPUT_ISO" \
        -eltorito-boot boot/grub/bios.img \
        -no-emul-boot \
        -boot-load-size 4 \
        -boot-info-table \
        --eltorito-catalog boot/grub/boot.cat \
        --grub2-boot-info \
        --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img \
        -eltorito-alt-boot \
        -e EFI/efi.img \
        -no-emul-boot \
        -append_partition 2 0xef "$ISO_DIR/EFI/efi.img" \
        "$ISO_DIR" \
        || fail "xorriso failed"

    ok "ISO built: $OUTPUT_ISO"
}

# ── Main ─────────────────────────────────────────────────────
main() {
    echo ""
    echo "  ╔═══════════════════════════════════════╗"
    echo "  ║       Andfree OS — Build System       ║"
    echo "  ║   Linux + APK Support, Free Forever   ║"
    echo "  ╚═══════════════════════════════════════╝"
    echo ""

    [[ "$EUID" -ne 0 ]] && fail "Please run as root: sudo bash build.sh"

    mkdir -p "$BUILD_DIR"

    check_deps
    bootstrap_base
    configure_chroot
    build_iso

    echo ""
    ok "✅ Andfree OS $OS_VERSION built successfully!"
    log "Output: $(pwd)/$OUTPUT_ISO"
    log "Flash to USB: sudo dd if=$OUTPUT_ISO of=/dev/sdX bs=4M status=progress && sync"
    echo ""
}

main "$@"