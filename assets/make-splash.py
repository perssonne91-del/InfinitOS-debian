#!/usr/bin/env python3
"""
infinitOS splash screen generator.
Generates a PNG splash screen with the infinitOS infinity logo and branding.
No external image libraries required - generates raw PNG data.

Usage: python3 make-splash.py output.png
"""

import struct
import zlib
import sys
import math


def create_png(width, height, pixels):
    """Create a PNG from raw pixel data (RGBA)."""
    def chunk(type_data, data):
        return (struct.pack('>I', len(data)) + type_data + data +
                struct.pack('>I', zlib.crc32(type_data + data) & 0xffffffff))

    # PNG header
    png = b'\x89PNG\r\n\x1a\n'

    # IHDR chunk
    ihdr = struct.pack('>IIBBBBB', width, height, 8, 6, 0, 0, 0)
    png += chunk(b'IHDR', ihdr)

    # IDAT chunk - raw image data with filter bytes
    raw = b''
    for y in range(height):
        raw += b'\x00'  # filter type 0 (none)
        for x in range(width):
            r, g, b, a = pixels[y][x]
            raw += bytes([r, g, b, a])

    png += chunk(b'IDAT', zlib.compress(raw, 9))

    # IEND chunk
    png += chunk(b'IEND', b'')

    return png


def generate_splash(width=1024, height=576):
    """Generate the infinitOS splash screen pixel data."""
    pixels = []

    # Background gradient: dark blue to purple (space-like)
    for y in range(height):
        row = []
        for x in range(width):
            # Vertical gradient
            t = y / height
            # Deep space blue to purple
            r = int(10 + 30 * t)
            g = int(5 + 10 * t)
            b = int(30 + 60 * t)
            row.append((r, g, b, 255))
        pixels.append(row)

    # Add stars (random white dots)
    import random
    random.seed(42)  # Fixed seed for reproducibility
    for _ in range(200):
        sx = random.randint(0, width - 1)
        sy = random.randint(0, height // 2)  # Upper half only
        brightness = random.randint(150, 255)
        pixels[sy][sx] = (brightness, brightness, brightness, 255)

    # Draw the infinity logo (simplified - two overlapping circles)
    cx, cy = width // 2, height // 2 - 50
    logo_size = 80

    for dy in range(-logo_size, logo_size + 1):
        for dx in range(-logo_size, logo_size + 1):
            x = cx + dx
            y = cy + dy
            if 0 <= x < width and 0 <= y < height:
                # Left circle
                dist_left = math.sqrt((dx + logo_size // 2) ** 2 + dy ** 2)
                # Right circle
                dist_right = math.sqrt((dx - logo_size // 2) ** 2 + dy ** 2)

                # Ring effect
                if logo_size * 0.7 < dist_left < logo_size * 0.9:
                    # Cyan/blue gradient
                    t = (dx + logo_size) / (2 * logo_size)
                    r = int(0 + 100 * t)
                    g = int(200 + 55 * t)
                    b = int(255)
                    pixels[y][x] = (r, g, b, 255)
                elif logo_size * 0.7 < dist_right < logo_size * 0.9:
                    # Purple/magenta gradient
                    t = (dx + logo_size) / (2 * logo_size)
                    r = int(150 + 105 * t)
                    g = int(50 + 100 * t)
                    b = int(200 + 55 * t)
                    pixels[y][x] = (r, g, b, 255)

    return pixels


def main():
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} output.png", file=sys.stderr)
        sys.exit(1)

    output_path = sys.argv[1]
    width, height = 1024, 576

    print(f"Generating infinitOS splash screen ({width}x{height})...")
    pixels = generate_splash(width, height)

    print("Creating PNG...")
    png_data = create_png(width, height, pixels)

    with open(output_path, 'wb') as f:
        f.write(png_data)

    print(f"Splash screen saved to {output_path}")


if __name__ == '__main__':
    main()
