"""Generate the 1024x1024 app icon with the standard library only."""
import math
import pathlib
import struct
import zlib

S = 1024
CX = CY = S / 2
TOMATO_CY = CY + 30
R = 280


def blend(dst, src, a):
    return tuple(int(d + (s - d) * a) for d, s in zip(dst, src))


def in_ellipse(x, y, cx, cy, rx, ry):
    return ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0


def in_poly(x, y, pts):
    inside = False
    n = len(pts)
    j = n - 1
    for i in range(n):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi) + xi):
            inside = not inside
        j = i
    return inside


# Leaf polygons radiating from the top of the tomato.
leaves = []
for ang in (-90, -50, -130, -10, -170):
    a = math.radians(ang)
    tipx = CX + math.cos(a) * 150
    tipy = CY - 215 + math.sin(a) * 150
    basex, basey = CX, CY - 235
    nx, ny = -math.sin(a), math.cos(a)
    w = 35
    leaves.append([
        (basex + nx * w, basey + ny * w),
        (tipx, tipy),
        (basex - nx * w, basey - ny * w),
    ])

rows = []
for y in range(S):
    row = bytearray([0])
    for x in range(S):
        # Background: dark with a warm radial glow.
        d = math.hypot(x - CX, y - CY) / (S * 0.75)
        t = max(0.0, 1.0 - d)
        c = (int(18 + 150 * t * t), int(18 + 45 * t * t), int(30 + 40 * t * t))

        # Tomato body.
        if in_ellipse(x, y, CX, TOMATO_CY, R, R):
            c = (238, 82, 70)
            # Highlight.
            if in_ellipse(x, y, CX - 115, CY - 130, 65, 50):
                c = blend(c, (255, 150, 130), 0.35)
            # Clock ring.
            dist = math.hypot(x - CX, y - TOMATO_CY)
            if 148 <= dist <= 165:
                c = (255, 255, 255)
            # Clock hands.
            if abs(x - CX) <= 8 and TOMATO_CY - 100 <= y <= TOMATO_CY:
                c = (255, 255, 255)
            if abs((y - TOMATO_CY) - (x - CX) * 35 / 65) <= 8 and CX <= x <= CX + 65:
                c = (255, 255, 255)
            if dist <= 13:
                c = (255, 255, 255)

        # Leaf.
        for poly in leaves:
            if in_poly(x, y, poly):
                c = (64, 170, 110)
        if in_ellipse(x, y, CX, CY - 250, 23, 30):
            c = (46, 130, 84)

        row += bytes(c)
    rows.append(bytes(row))

raw = b"".join(rows)


def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


png = b"\x89PNG\r\n\x1a\n"
png += chunk(b"IHDR", struct.pack(">IIBBBBB", S, S, 8, 2, 0, 0, 0))
png += chunk(b"IDAT", zlib.compress(raw, 9))
png += chunk(b"IEND", b"")

out = pathlib.Path(__file__).resolve().parent.parent / "FocusTimer/Assets.xcassets/AppIcon.appiconset/icon-1024.png"
out.write_bytes(png)
print(f"wrote {out} ({len(png)} bytes)")
