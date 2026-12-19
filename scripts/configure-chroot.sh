#!/bin/bash
# infinitOS Debian chroot configuration script
# Installs a minimal KDE Plasma desktop and configures the base system.
# Uses task-kde-desktop meta-package to avoid guessing individual package names.
#
# Usage: ./scripts/configure-chroot.sh /path/to/chroot

set -Eeuo pipefail

CHROOT_DIR="${1:-}"
if [[ -z "$CHROOT_DIR" || ! -d "$CHROOT_DIR" ]]; then
    echo "Usage: $0 /path/to/chroot" >&2
    exit 1
fi

log() {
    echo "[configure] $*"
}

log "Configuring chroot at $CHROOT_DIR"

# ---------------------------------------------------------------------------
# Mount pseudo-filesystems for chroot operations
# ---------------------------------------------------------------------------
mount --bind /dev "$CHROOT_DIR/dev" 2>/dev/null || true
mount --bind /proc "$CHROOT_DIR/proc" 2>/dev/null || true
mount --bind /sys "$CHROOT_DIR/sys" 2>/dev/null || true
mount -t devpts devpts "$CHROOT_DIR/dev/pts" 2>/dev/null || true

# Copy resolv.conf for network access inside chroot
cp /etc/resolv.conf "$CHROOT_DIR/etc/resolv.conf" 2>/dev/null || true

# ---------------------------------------------------------------------------
# Enable all Debian repositories (main, contrib, non-free, non-free-firmware)
# ---------------------------------------------------------------------------
log "Configuring apt repositories..."
cat > "$CHROOT_DIR/etc/apt/sources.list" <<'EOF'
deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware
deb http://deb.debian.org/debian trixie-updates main contrib non-free non-free-firmware
deb http://security.debian.org/debian-security trixie-security main contrib non-free non-free-firmware
EOF

# ---------------------------------------------------------------------------
# Update package lists
# ---------------------------------------------------------------------------
log "Updating package lists..."
chroot "$CHROOT_DIR" apt-get update

# ---------------------------------------------------------------------------
# Install kernel and bootloader (UEFI only - BIOS handled by host)
# ---------------------------------------------------------------------------
log "Installing kernel and UEFI bootloader..."
chroot "$CHROOT_DIR" apt-get install -y --no-install-recommends \
    linux-image-amd64 \
    grub-efi-amd64

# ---------------------------------------------------------------------------
# Install KDE Plasma via task meta-package
# task-kde-desktop pulls in plasma-workspace, sddm, and core apps correctly
# ---------------------------------------------------------------------------
log "Installing KDE Plasma desktop (large download, may take 10-15 min)..."
chroot "$CHROOT_DIR" apt-get install -y task-kde-desktop

# ---------------------------------------------------------------------------
# Install essential utilities
# ---------------------------------------------------------------------------
log "Installing essential utilities..."
chroot "$CHROOT_DIR" apt-get install -y --no-install-recommends \
    network-manager \
    locales \
    sudo \
    curl \
    ca-certificates

# ---------------------------------------------------------------------------
# Enable i386 multiarch for 32-bit Windows applications via Wine
# ---------------------------------------------------------------------------
log "Enabling i386 multiarch for Wine..."
chroot "$CHROOT_DIR" dpkg --add-architecture i386
chroot "$CHROOT_DIR" apt-get update

# ---------------------------------------------------------------------------
# Install Firefox ESR (web browser)
# ---------------------------------------------------------------------------
log "Installing Firefox ESR..."
chroot "$CHROOT_DIR" apt-get install -y --no-install-recommends firefox-esr

# ---------------------------------------------------------------------------
# Install Bluetooth support
# ---------------------------------------------------------------------------
log "Installing Bluetooth support..."
chroot "$CHROOT_DIR" apt-get install -y --no-install-recommends bluez bluez-tools

# ---------------------------------------------------------------------------
# Install Wine for Windows .exe compatibility (64-bit)
# ---------------------------------------------------------------------------
log "Installing Wine 64-bit (large download)..."
chroot "$CHROOT_DIR" apt-get install -y --no-install-recommends wine64

# ---------------------------------------------------------------------------
# Configure locales (French and English)
# ---------------------------------------------------------------------------
log "Configuring locales..."
chroot "$CHROOT_DIR" bash -c '
    sed -i "s/^# *fr_FR.UTF-8/fr_FR.UTF-8/" /etc/locale.gen
    sed -i "s/^# *en_US.UTF-8/en_US.UTF-8/" /etc/locale.gen
    locale-gen
    update-locale LANG=fr_FR.UTF-8
'

# ---------------------------------------------------------------------------
# Create infinitOS user
# ---------------------------------------------------------------------------
log "Creating infinitOS user..."
chroot "$CHROOT_DIR" bash -c '
    useradd -m -s /bin/bash infinitos 2>/dev/null || true
    echo "infinitos:infinitos" | chpasswd 2>/dev/null || true
    usermod -aG sudo infinitos 2>/dev/null || true
'

# ---------------------------------------------------------------------------
# Configure SDDM autologin for live session
# ---------------------------------------------------------------------------
log "Configuring SDDM autologin..."
mkdir -p "$CHROOT_DIR/etc/sddm.conf.d"
cat > "$CHROOT_DIR/etc/sddm.conf.d/autologin.conf" <<'EOF'
[Autologin]
User=infinitos
Session=plasma
EOF

# ---------------------------------------------------------------------------
# Install infinitOS branding files
# ---------------------------------------------------------------------------
log "Installing infinitOS branding..."
BRAND_DIR="$CHROOT_DIR/usr/share/infinitos"
mkdir -p "$BRAND_DIR"
cat > "$BRAND_DIR/branding.conf" <<'EOF'
[infinitOS]
Name=infinitOS Debian
Version=0.1
Desktop=KDE Plasma
Base=Debian 13 (Trixie)
EOF

# ---------------------------------------------------------------------------
# Clean up
# ---------------------------------------------------------------------------
log "Cleaning up..."
chroot "$CHROOT_DIR" apt-get clean
rm -rf "$CHROOT_DIR/var/lib/apt/lists"/* 2>/dev/null || true

# Unmount pseudo-filesystems
umount "$CHROOT_DIR/dev/pts" 2>/dev/null || true
umount "$CHROOT_DIR/sys" 2>/dev/null || true
umount "$CHROOT_DIR/proc" 2>/dev/null || true
umount "$CHROOT_DIR/dev" 2>/dev/null || true

log "Chroot configuration completed."
