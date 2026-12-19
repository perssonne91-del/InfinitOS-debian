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
│   ├── build-iso.sh          # Main ISO build script
│   └── configure-chroot.sh   # Chroot configuration (KDE, branding, etc.)
├── assets/
│   └── make-splash.py        # Splash screen generator
├── config/
│   └── ...                   # Configuration files
└── .github/
    └── workflows/
        └── build-iso.yml     # GitHub Actions ISO build workflow
```

## Building the ISO

### Prerequisites

On a Debian 12+ host (or inside a Docker container):

```bash
sudo apt install debootstrap squashfs-tools xorriso \
  grub-pc-bin grub-efi-amd64-bin mtools isolinux syslinux-common \
  python3 git curl
```

### Build

```bash
# Clone the repository
git clone https://github.com/perssonne91-del/InfinitOS-debian.git
cd InfinitOS-debian

# Run the build
sudo ./scripts/build-iso.sh
```

The build produces:
- `build/infinitOS-debian.iso` — bootable hybrid ISO
- `build/infinitOS-debian.iso.sha256` — checksum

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
