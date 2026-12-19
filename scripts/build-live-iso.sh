#!/bin/bash
# infinitOS Debian live-build ISO builder
# Uses live-build (standard Debian tool) to create a bootable hybrid BIOS/UEFI ISO.
#
# Usage: sudo ./scripts/build-live-iso.sh
# Output: live-build/output/infinitos-debian.amd64.iso

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LB_DIR="$REPO_ROOT/live-build"
CONFIG_DIR="$LB_DIR/config"
OUTPUT_DIR="$LB_DIR/output"

log() {
    echo "[live-build] $*"
}

error() {
    echo "[live-build] ERROR: $*" >&2
    exit 1
}

# ---------------------------------------------------------------------------
# Prerequisites
# ---------------------------------------------------------------------------
check_prerequisites() {
    log "Checking prerequisites..."

    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root (use sudo)."
    fi

    if ! command -v lb &>/dev/null; then
        error "live-build is not installed. Install with: apt install live-build"
    fi

    log "Prerequisites OK."
}

# ---------------------------------------------------------------------------
# Configure live-build
# ---------------------------------------------------------------------------
configure_lb() {
    log "Configuring live-build..."

    cd "$LB_DIR"

    # Clean previous configuration
    rm -rf config/chroot config/binary config/bootloaders 2>/dev/null || true

    # Run lb config with our settings
    lb config \
        --debian-installer none \
        --bootappend-live "boot=live components quiet splash infinitos.branding=default" \
        --iso-application "infinitOS Debian" \
        --iso-publisher "infinitOS Project" \
        --iso-preparer "infinitOS Project" \
        --iso-volume "INFINITOS" \
        --parser chroot \
        --distribution trixie \
        --architectures amd64 \
        --parent-mirror "http://deb.debian.org/debian" \
        --parent-distribution "trixie" \
        --debootstrap-options "--arch=amd64 --variant=minbase" \
        --apt-indices false \
        --apt-source-archives false \
        --cache true \
        --cache-indices true \
        --cache-source-archives true

    log "live-build configured."
}

# ---------------------------------------------------------------------------
# Build the ISO
# ---------------------------------------------------------------------------
build_iso() {
    log "Building ISO (this may take 20-40 minutes)..."

    cd "$LB_DIR"

    # Clean previous build
    lb clean 2>/dev/null || true

    # Build
    lb build

    log "ISO build completed."
}

# ---------------------------------------------------------------------------
# Post-build: generate checksum
# ---------------------------------------------------------------------------
generate_checksum() {
    log "Generating checksum..."

    local iso="$OUTPUT_DIR/infinitos-debian.amd64.iso"
    if [[ -f "$iso" ]]; then
        (cd "$OUTPUT_DIR" && sha256sum "infinitos-debian.amd64.iso" > "infinitos-debian.amd64.iso.sha256")
        log "Checksum: infinitos-debian.amd64.iso.sha256"
    else
        error "ISO not found at $iso"
    fi
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
main() {
    log "=== infinitOS Debian live-build ISO Builder ==="
    log "Repository: $REPO_ROOT"
    log "live-build directory: $LB_DIR"
    log ""

    mkdir -p "$OUTPUT_DIR"

    check_prerequisites
    configure_lb
    build_iso
    generate_checksum

    log ""
    log "=== Build completed successfully ==="
    log "ISO: $OUTPUT_DIR/infinitos-debian.amd64.iso"
    log "Checksum: $OUTPUT_DIR/infinitos-debian.amd64.iso.sha256"
    log ""
    log "To flash to USB:"
    log "  sudo dd if=$OUTPUT_DIR/infinitos-debian.amd64.iso of=/dev/sdX bs=4M status=progress"
}

main "$@"
