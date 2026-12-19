#!/bin/bash
# infinitOS Debian chroot configuration script
# Installs KDE Plasma, configures branding, and sets up the base system.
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
# Enable non-free-firmware and contrib repositories
# (debootstrap minbase only enables main; linux-firmware is in non-free-firmware)
# ---------------------------------------------------------------------------
log "Enabling non-free-firmware and contrib repositories..."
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
# Install base system packages
# ---------------------------------------------------------------------------
log "Installing base packages..."
chroot "$CHROOT_DIR" apt-get install -y --no-install-recommends \
    linux-image-amd64 \
    grub-efi-amd64 \
    grub-pc \
    linux-firmware \
    network-manager \
    wpasupplicant \
    locales \
    sudo \
    curl \
    wget \
    ca-certificates

# ---------------------------------------------------------------------------
# Install KDE Plasma desktop
# ---------------------------------------------------------------------------
log "Installing KDE Plasma desktop (this may take a while)..."
chroot "$CHROOT_DIR" apt-get install -y --no-install-recommends \
    task-kde-desktop \
    sddm \
    plasma-workspace \
    plasma-wallpapers

# ---------------------------------------------------------------------------
# Install basic applications
# ---------------------------------------------------------------------------
log "Installing basic applications..."
chroot "$CHROOT_DIR" apt-get install -y --no-install-recommends \
    firefox-esr \
    konsole \
    dolphin \
    kate \
    ark \
    gwenview \
    okular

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
# Create infinitOS user and configuration
# ---------------------------------------------------------------------------
log "Creating infinitOS user configuration..."

# Create a default user (optional - live session uses autologin)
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

# Create a simple motif/branding file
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
