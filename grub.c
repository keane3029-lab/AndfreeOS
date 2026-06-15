# ============================================================
#  Andfree OS — GRUB Bootloader Configuration
#  Supports BIOS and UEFI boot
# ============================================================

set default=0
set timeout=5
set timeout_style=menu

# ── Theme colors ─────────────────────────────────────────────
if loadfont /boot/grub/fonts/unicode.pf2; then
    set gfxmode=auto
    insmod efi_gop
    insmod efi_uga
    insmod gfxterm
    terminal_output gfxterm
fi

set color_normal=cyan/black
set color_highlight=black/cyan
set menu_color_normal=white/black
set menu_color_highlight=black/cyan

# ── Boot entries ─────────────────────────────────────────────

menuentry "Andfree OS 1.0  [Start]" --class andfree --class gnu-linux {
    linux   /boot/vmlinuz boot=live quiet splash \
            rd.systemd.show_status=false \
            rd.udev.log_level=3 \
            vt.global_cursor_default=0 \
            loglevel=3 \
            apparmor=1 security=apparmor \
            --- 
    initrd  /boot/initrd.img
}

menuentry "Andfree OS 1.0  [Install to Disk]" --class andfree {
    linux   /boot/vmlinuz boot=live quiet splash \
            andfree.install=1 \
            --- 
    initrd  /boot/initrd.img
}

menuentry "Andfree OS 1.0  [Safe Mode / No GUI]" --class andfree {
    linux   /boot/vmlinuz boot=live \
            systemd.unit=multi-user.target \
            nomodeset \
            ---
    initrd  /boot/initrd.img
}

menuentry "Andfree OS 1.0  [Check Memory]" --class memtest {
    linux16  /boot/memtest86+.bin
}

menuentry "Boot from hard disk" --class hdd {
    set root=(hd0)
    chainloader +1
}

# ── Footer ───────────────────────────────────────────────────
# Andfree OS — Free Linux + Android APK Support
# https://andfree.os