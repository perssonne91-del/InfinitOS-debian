# infinitOS Debian

**infinitOS** — a custom Debian 13 (Trixie) based desktop operating system with KDE Plasma, original infinitOS branding, and a bootable hybrid BIOS/UEFI ISO.

## Overview

infinitOS Debian is a Linux distribution built on top of Debian 13 (Trixie) with:

- **KDE Plasma** desktop environment with infinitOS branding
- **Hybrid BIOS/UEFI bootable ISO** (flashable with Balena Etcher, dd, Rufus)
- **Original infinitOS splash screen** and branding
- **Planned**: Infinit Store, Calculator, Infinit Security, Wine compatibility layer
- **Languages**: French and English (selection in Settings → Language)

## Architecture

- **Target**: AMD64 / x86_64
- **Base**: Debian 13 (Trixie)
- **Desktop**: KDE Plasma
- **Bootloader**: GRUB (BIOS + UEFI)
- **Build**: debootstrap + live-build or custom scripts

## Repository Structure

```
├── README.md                  # This file
├── scripts/
│   └── build-live-iso.sh     # ISO build script (uses live-build)
├── live-build/
│   ├── config/
│   │   ├── packages.list     # Packages to install
│   │   ├── sources.list      # Debian repositories
│   │   └── hooks/norm/
│   │       └── 99-infinitos-liquid-glass.sh  # KDE liquid glass config
│   └── output/               # Build output (ISO)
├── assets/
│   └── make-splash.py        # Splash screen generator
├── docs/
│   └── index.html            # GitHub Pages website
└── .github/
    └── workflows/
        └── build-iso.yml     # GitHub Actions ISO build workflow
```

## Building the ISO

This project uses **live-build** (the standard Debian tool for creating live ISO images).

### Prerequisites

On a Debian 12+ host (or inside a Docker container):

```bash
sudo apt install live-build debootstrap squashfs-tools xorriso \
  grub-pc-bin grub-efi-amd64-bin mtools dosfstools \
  python3 git curl cpio gzip
```

### Build

```bash
# Clone the repository
git clone https://github.com/perssonne91-del/InfinitOS-debian.git
cd InfinitOS-debian

# Run the build
sudo ./scripts/build-live-iso.sh
```

The build produces:
- `live-build/output/infinitos-debian.amd64.iso` — bootable hybrid ISO
- `live-build/output/infinitos-debian.amd64.iso.sha256` — checksum

### Build time

The first build takes **20-40 minutes** (downloading packages, building squashfs, etc.).
Subsequent builds are faster thanks to caching.

### GitHub Actions

The repository includes a GitHub Actions workflow that builds the ISO automatically:

1. Push to `main` or manually trigger the workflow
2. The workflow builds the ISO on GitHub's runners
3. Download the ISO from the workflow artifacts

## USB Creation

Flash the ISO to a USB drive:

```bash
# Using dd (replace /dev/sdX with your USB device)
sudo dd if=build/infinitOS-debian.iso of=/dev/sdX bs=4M status=progress
```

Or use [Balena Etcher](https://www.balena.io/etcher/) with a graphical interface.

## Features

### Current (planned for first build)

- [ ] Debian 13 (Trixie) base system
- [ ] KDE Plasma desktop
- [ ] infinitOS splash screen and branding
- [ ] Hybrid BIOS/UEFI bootable ISO
- [ ] GitHub Actions automated build

### Planned

- [ ] Infinit Store (application discovery and installation)
- [ ] Calculator application
- [ ] Infinit Security tools
- [ ] Wine compatibility layer for Windows .exe applications
- [ ] French/English language selection
- [ ] Calamares graphical installer
- [ ] Persistent live session

## Hardware Notes

- **Primary target**: AMD64 / x86_64 PCs
- Wi-Fi, Bluetooth, graphics acceleration, and other hardware features depend on drivers and firmware — test on your specific hardware
- This is a development preview, not a production-ready OS

## License

This project is built on top of Debian and KDE Plasma, which retain their respective licenses. Original infinitOS components are provided as-is.

## Contributing

Contributions are welcome. Please open an issue or pull request on GitHub.
