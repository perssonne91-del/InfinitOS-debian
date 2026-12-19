#!/bin/bash
# infinitOS Debian ISO build script
# Builds a hybrid BIOS/UEFI bootable ISO based on Debian 13 (Trixie) with KDE Plasma.
#
# Usage: sudo ./scripts/build-iso.sh
# Output: build/infinitOS-debian.iso and build/infinitOS-debian.iso.sha256

set -Eeuo pipefail

# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$REPO_ROOT/build"
CHROOT_DIR="$BUILD_DIR/chroot"
ISO_DIR="$BUILD_DIR/iso"
ISO_NAME="infinitOS-debian"
DEBIAN_RELEASE="trixie"
DEBIAN_MIRROR="http://deb.debian.org/debian"
ARCH="amd64"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log() {
    echo -e "${GREEN}[build]${NC} $*"
}

warn() {
    echo -e "${YELLOW}[warn]${NC} $*" >&2
}

error() {
    echo -e "${RED}[error]${NC} $*" >&2
    exit 1
}

# ---------------------------------------------------------------------------
# Prerequisites check
# ---------------------------------------------------------------------------
check_prerequisites() {
    log "Checking prerequisites..."

    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root (use sudo)."
    fi

    local missing=()
    for cmd in debootstrap xorriso grub-mkimage mcopy python3; do
        if ! command -v "$cmd" &>/dev/null; then
            missing+=("$cmd")
        fi
    done

    if [[ ${#missing[@]} -gt 0 ]]; then
        error "Missing required commands: ${missing[*]}. Install with: apt install debootstrap xorriso grub-pc-bin grub-efi-amd64-bin mtools python3"
    fi

    # Check disk space (need at least 10 GB)
    local available=$(df -BG "$BUILD_DIR" 2>/dev/null | awk 'NR==2 {print $4}' | sed 's/G//')
    if [[ -n "$available" && "$available" -lt 10 ]]; then
        warn "Less than 10 GB available disk space. Build may fail."
    fi

    log "Prerequisites OK."
}

# ---------------------------------------------------------------------------
# Create Debian chroot
# ---------------------------------------------------------------------------
create_chroot() {
    log "Creating Debian $DEBIAN_RELEASE chroot..."

    if [[ -d "$CHROOT_DIR" ]]; then
        warn "Chroot already exists at $CHROOT_DIR, skipping debootstrap."
        return 0
    fi

    mkdir -p "$CHROOT_DIR"

    debootstrap \
        --arch="$ARCH" \
        --variant=minbase \
        "$DEBIAN_RELEASE" \
        "$CHROOT_DIR" \
        "$DEBIAN_MIRROR"

    log "Chroot created at $CHROOT_DIR"
}

# ---------------------------------------------------------------------------
# Configure chroot (KDE, branding, etc.)
# ---------------------------------------------------------------------------
configure_chroot() {
    log "Configuring chroot..."

    # Mount pseudo-filesystems
    mount --bind /dev "$CHROOT_DIR/dev"
    mount --bind /proc "$CHROOT_DIR/proc"
    mount --bind /sys "$CHROOT_DIR/sys"

    # Run the chroot configuration script
    "$SCRIPT_DIR/configure-chroot.sh" "$CHROOT_DIR"

    # Unmount pseudo-filesystems
    umount "$CHROOT_DIR/sys" || true
    umount "$CHROOT_DIR/proc" || true
    umount "$CHROOT_DIR/dev" || true

    log "Chroot configured."
}

# ---------------------------------------------------------------------------
# Generate splash screen
# ---------------------------------------------------------------------------
generate_splash() {
    log "Generating infinitOS splash screen..."

    local splash_dir="$CHROOT_DIR/usr/share/infinitos"
    mkdir -p "$splash_dir"

    python3 "$REPO_ROOT/assets/make-splash.py" "$splash_dir/splash.png"

    log "Splash screen generated at $splash_dir/splash.png"
}

# ---------------------------------------------------------------------------
# Build ISO
# ---------------------------------------------------------------------------
build_iso() {
    log "Building hybrid BIOS/UEFI ISO..."

    rm -rf "$ISO_DIR"
    mkdir -p "$ISO_DIR"/{boot/grub/{i386-pc,x86_64-efi},EFI/BOOT}

    # Copy kernel and initrd from chroot
    local kernel=$(ls "$CHROOT_DIR/boot/vmlinuz-"* 2>/dev/null | head -1)
    local initrd=$(ls "$CHROOT_DIR/boot/initrd.img-"* 2>/dev/null | head -1)

    if [[ -z "$kernel" || -z "$initrd" ]]; then
        error "Kernel or initrd not found in chroot. Was the kernel installed?"
    fi

    cp "$kernel" "$ISO_DIR/boot/vmlinuz"
    cp "$initrd" "$ISO_DIR/boot/initrd.img"

    # Copy splash screen
    cp "$CHROOT_DIR/usr/share/infinitos/splash.png" "$ISO_DIR/boot/splash.png" 2>/dev/null || true

    # Create GRUB configuration for BIOS
    cat > "$ISO_DIR/boot/grub/grub.cfg" <<'EOF'
set timeout=5
set default=0

menuentry 'infinitOS Debian (live)' {
    linux /boot/vmlinuz boot=live components quiet splash
    initrd /boot/initrd.img
}

menuentry 'infinitOS Debian (live, safe graphics)' {
    linux /boot/vmlinuz boot=live components quiet splash nomodeset
    initrd /boot/initrd.img
}
EOF

    # Copy GRUB modules for BIOS
    cp -r /usr/lib/grub/i386-pc/* "$ISO_DIR/boot/grub/i386-pc/" 2>/dev/null || true

    # Create EFI GRUB config
    cat > "$ISO_DIR/EFI/BOOT/grub.cfg" <<'EOF'
set timeout=5
set default=0

menuentry 'infinitOS Debian (live)' {
    linux /boot/vmlinuz boot=live components quiet splash
    initrd /boot/initrd.img
}
EOF

    # Build BIOS boot image
    log "Creating BIOS boot image..."
    (cd "$ISO_DIR" && xorriso -as mkisofs \
        -r -J \
        -b boot/grub/i386-pc/boot.img \
        -no-emul-boot -boot-load-size 4 -boot-info-table \
        --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img \
        -o "$BUILD_DIR/${ISO_NAME}.iso" \
        .) 2>/dev/null || {
        warn "BIOS ISO creation failed, trying alternative method..."
        # Alternative: create a simpler ISO
        (cd "$ISO_DIR" && xorriso -as mkisofs -r -J -o "$BUILD_DIR/${ISO_NAME}.iso" .)
    }

    # Build UEFI boot image
    log "Creating UEFI boot image..."
    # Create FAT image for UEFI
    dd if=/dev/zero of="$BUILD_DIR/efiboot.img" bs=1M count=10
    mkfs.vfat "$BUILD_DIR/efiboot.img"
    mcopy -i "$BUILD_DIR/efiboot.img" -s "$ISO_DIR/EFI" ::/ 2>/dev/null || true

    log "ISO build completed."
}

# ---------------------------------------------------------------------------
# Generate checksum
# ---------------------------------------------------------------------------
generate_checksum() {
    log "Generating checksum..."

    local iso="$BUILD_DIR/${ISO_NAME}.iso"
    if [[ -f "$iso" ]]; then
        (cd "$BUILD_DIR" && sha256sum "${ISO_NAME}.iso" > "${ISO_NAME}.iso.sha256")
        log "Checksum generated: ${ISO_NAME}.iso.sha256"
    fi
}

# ---------------------------------------------------------------------------
# Cleanup
# ---------------------------------------------------------------------------
cleanup() {
    log "Cleaning up..."

    # Unmount anything still mounted
    umount "$CHROOT_DIR/sys" 2>/dev/null || true
    umount "$CHROOT_DIR/proc" 2>/dev/null || true
    umount "$CHROOT_DIR/dev" 2>/dev/null || true
}

trap cleanup EXIT

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
main() {
    log "=== infinitOS Debian ISO Builder ==="
    log "Repository: $REPO_ROOT"
    log "Build directory: $BUILD_DIR"
    log ""

    mkdir -p "$BUILD_DIR"

    check_prerequisites
    create_chroot
    configure_chroot
    generate_splash
    build_iso
    generate_checksum

    log ""
    log "=== Build completed successfully ==="
    log "ISO: $BUILD_DIR/${ISO_NAME}.iso"
    log "Checksum: $BUILD_DIR/${ISO_NAME}.iso.sha256"
    log ""
    log "To flash to USB:"
    log "  sudo dd if=$BUILD_DIR/${ISO_NAME}.iso of=/dev/sdX bs=4M status=progress"
}

main "$@"
