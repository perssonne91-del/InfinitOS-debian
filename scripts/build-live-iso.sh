#!/bin/bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LB="$ROOT/live-build"
OUT="$LB/output"
if [[ $EUID -ne 0 ]]; then
  echo "Run as root inside Debian." >&2
  exit 1
fi
command -v lb >/dev/null || { echo "Install live-build first." >&2; exit 1; }
cd "$LB"
mkdir -p config/package-lists "$OUT"
chmod +x config/hooks/live/0200-nova.hook.chroot
# live-build reads package lists from config/package-lists.
cp config/packages.list config/package-lists/infinitos.list.chroot
lb config \
  --mode debian \
  --distribution trixie \
  --architectures amd64 \
  --binary-images iso-hybrid \
  --archive-areas "main contrib non-free non-free-firmware" \
  --mirror-bootstrap http://deb.debian.org/debian \
  --mirror-chroot http://deb.debian.org/debian \
  --bootappend-live "boot=live components quiet splash"
lb build
shopt -s nullglob
images=( ./*.hybrid.iso )
if (( ${#images[@]} != 1 )); then
  echo "Expected exactly one hybrid ISO, found ${#images[@]}." >&2
  exit 1
fi
install -m 0644 "${images[0]}" "$OUT/infinitos-debian.amd64.iso"
cd "$OUT"
sha256sum infinitos-debian.amd64.iso > infinitos-debian.amd64.iso.sha256
