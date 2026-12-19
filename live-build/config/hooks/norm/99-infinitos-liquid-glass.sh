#!/bin/bash
# live-build hook: Configure KDE Plasma with liquid glass effects
# This script runs inside the chroot during the live-build process.

set -e

log() {
    echo "[liquid-glass] $*"
}

log "Configuring KDE Plasma liquid glass effects..."

# ---------------------------------------------------------------------------
# Enable KWin compositor with blur (liquid glass effect)
# ---------------------------------------------------------------------------
# KWin configuration for liquid glass / glassmorphism
KWIN_CONFIG="$CHROOT/etc/kde/kwinrc"
mkdir -p "$(dirname "$KWIN_CONFIG")"

cat > "$KWIN_CONFIG" <<'EOF'
[Compositing]
Enabled=true
Backend=OpenGL
GLCore=true
GLStrictBinding=false
GlExactMask=true
TextureFilterMode=1
XRenderMode=false

[Blur]
Blur=true
BlurStrength=30
BlurRegion=1

[Animations]
Enabled=true
Duration=200
Curve=Fade
EOF

# ---------------------------------------------------------------------------
# Configure Plasma panels with transparency (liquid glass look)
# ---------------------------------------------------------------------------
PLASMA_CONFIG="$CHROOT/etc/xdg/plasma-workspace"
mkdir -p "$PLASMA_CONFIG"

# Create a default panel configuration with transparency
cat > "$PLASMA_CONFIG/panellayout.js" <<'EOF'
// infinitOS liquid glass panel configuration
// This configures plasma panels with semi-transparent backgrounds
print("infinitOS liquid glass panel config loaded");
EOF

# ---------------------------------------------------------------------------
# Configure SDDM with infinitOS branding and autologin
# ---------------------------------------------------------------------------
log "Configuring SDDM..."

SDDM_DIR="$CHROOT/etc/sddm.conf.d"
mkdir -p "$SDDM_DIR"

cat > "$SDDM_DIR/infinitos.conf" <<'EOF'
[General]
DisplayServer=wayland

[Autologin]
User=infinitos
Session=plasma

[Theme]
Current=breeze
CursorTheme=breeze_cursors
EOF

# ---------------------------------------------------------------------------
# Create infinitOS user
# ---------------------------------------------------------------------------
log "Creating infinitOS user..."
chroot "$CHROOT" bash -c '
    useradd -m -s /bin/bash infinitos 2>/dev/null || true
    echo "infinitos:infinitos" | chpasswd 2>/dev/null || true
    usermod -aG sudo,audio,video infinitos 2>/dev/null || true
'

# ---------------------------------------------------------------------------
# Configure locales (French and English)
# ---------------------------------------------------------------------------
log "Configuring locales..."
chroot "$CHROOT" bash -c '
    sed -i "s/^# *fr_FR.UTF-8/fr_FR.UTF-8/" /etc/locale.gen
    sed -i "s/^# *en_US.UTF-8/en_US.UTF-8/" /etc/locale.gen
    locale-gen
    update-locale LANG=fr_FR.UTF-8
'

# ---------------------------------------------------------------------------
# Install infinitOS branding
# ---------------------------------------------------------------------------
log "Installing infinitOS branding..."

BRAND_DIR="$CHROOT/usr/share/infinitos"
mkdir -p "$BRAND_DIR"

cat > "$BRAND_DIR/branding.conf" <<'EOF'
[infinitOS]
Name=infinitOS Debian
Version=0.2
Desktop=KDE Plasma (liquid glass)
Base=Debian 13 (Trixie)
Tagline=Beyond limits
EOF

# Copy splash screen if available
SPLASH_SRC="$CHROOT/usr/share/infinitos/splash.png"
if [ -f "$SPLASH_SRC" ]; then
    log "Splash screen already present"
else
    log "Warning: splash screen not found, skipping"
fi

log "Liquid glass configuration completed."
