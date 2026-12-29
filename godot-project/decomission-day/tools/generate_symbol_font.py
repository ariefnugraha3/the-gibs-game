#!/usr/bin/env python3
"""
Font simbol pelengkap Gasalt: karakter yang dipakai game tapi tidak ada di Gasalt.
Build web tidak punya font sistem, jadi karakter yang hilang tampil sebagai kotak.
"""

import math
import os
import struct

OUT_DIR = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "assets", "fonts", "symbols"))
UPM = 1200
# tebal garis, tinggi kapital, tengah tanda hubung, sisi kiri, ascent, descent (diukur dari Gasalt)
WEIGHTS = {
    "Thin": (17, 563, 311, 5, 800, -325),
    "Regular": (47, 634, 243, 6, 878, -391),
    "Black": (69, 605, 290, 4, 858, -304),
}


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x0, y1), (x1, y1), (x1, y0)]


def ring(cx, cy, r, n, start=90.0, inner=None):
    out = []
    for i in range(n):
        a = math.radians(start - i * 360.0 / n)
        q = r if inner is None or i % 2 == 0 else inner
        out.append((cx + q * math.cos(a), cy + q * math.sin(a)))
    return out


def glyphs(s, cap, hy, lsb, asc, desc):
    gap = 70
    dot = s + 6
    mid = cap / 2
    big = cap * 0.44
    small = cap * 0.25
    h = s / 2
    tip, reach, d = lsb + 640, 165, s / math.sqrt(2)
    arrow = [
        (lsb, hy + h), (tip - s * math.sqrt(2) - h, hy + h), (tip - reach - d, hy + reach - d), (tip - reach, hy + reach),
        (tip, hy), (tip - reach, hy - reach), (tip - reach - d, hy - reach + d), (tip - s * math.sqrt(2) - h, hy - h), (lsb, hy - h),
    ]
    step = dot + gap
    return {
        0x20: (330, []),
        0x60: (lsb + s * 2.4 + gap, [[(lsb, cap), (lsb + s * 1.2, cap), (lsb + s * 2.4, cap - s * 2), (lsb + s * 1.5, cap - s * 2)]]),
        0xB7: (lsb + dot + gap, [rect(lsb, hy - dot / 2, lsb + dot, hy + dot / 2)]),
        0x2013: (lsb + 480 + gap, [rect(lsb, hy - h, lsb + 480, hy + h)]),
        0x2014: (lsb + 720 + gap, [rect(lsb, hy - h, lsb + 720, hy + h)]),
        0x2019: (lsb + s + gap, [[(lsb, cap), (lsb + s, cap), (lsb + s, cap - s), (lsb + s * 0.5, cap - s * 2), (lsb, cap - s * 2)]]),
        0x2026: (lsb + step * 3, [rect(lsb + step * i, 0, lsb + step * i + dot, dot) for i in range(3)]),
        0x2192: (tip + gap, [arrow]),
        0x258C: (lsb + 260 + gap, [rect(lsb, -60, lsb + 260, cap + 60)]),
        0x25A0: (lsb + big * 2 + gap, [rect(lsb, mid - big, lsb + big * 2, mid + big)]),
        0x25B2: (lsb + big * 2.2 + gap, [[(lsb, mid - big), (lsb + big * 1.1, mid + big), (lsb + big * 2.2, mid - big)]]),
        0x25B6: (lsb + big * 1.7 + gap, [[(lsb, mid - big), (lsb, mid + big), (lsb + big * 1.7, mid)]]),
        0x25B8: (lsb + small * 1.7 + gap, [[(lsb, mid - small), (lsb, mid + small), (lsb + small * 1.7, mid)]]),
        0x25C6: (lsb + big * 2.3 + gap, [ring(lsb + big * 1.15, mid, big * 1.15, 4)]),
        0x25CF: (lsb + big * 2.1 + gap, [ring(lsb + big * 1.05, mid, big * 1.05, 40)]),
        0x2605: (lsb + big * 2.4 + gap, [ring(lsb + big * 1.2, mid - big * 0.08, big * 1.25, 10, 90.0, big * 0.52)]),
    }


def glyf(contours):
    if not contours:
        return b"", (0, 0, 0, 0)
    pts = [[(round(x), round(y)) for x, y in c] for c in contours]
    flat = [p for c in pts for p in c]
    xs, ys = [p[0] for p in flat], [p[1] for p in flat]
    box = (min(xs), min(ys), max(xs), max(ys))
    out = struct.pack(">5h", len(pts), *box)
    end = -1
    for c in pts:
        end += len(c)
        out += struct.pack(">H", end)
    out += struct.pack(">H", 0) + b"\x01" * len(flat)
    for axis in (xs, ys):
        prev = 0
        for v in axis:
            out += struct.pack(">h", v - prev)
            prev = v
    return out + b"\0" * (-len(out) % 4), box


def cmap(codes):
    segs = [(c, c, i + 1) for i, c in enumerate(codes)] + [(0xFFFF, 0xFFFF, 0)]
    n = len(segs)
    p = 2 ** int(math.log2(n))
    sub = struct.pack(">4H", n * 2, p * 2, int(math.log2(p)), (n - p) * 2)
    sub += b"".join(struct.pack(">H", e) for _, e, _ in segs) + b"\0\0"
    sub += b"".join(struct.pack(">H", b) for b, _, _ in segs)
    sub += b"".join(struct.pack(">H", (g - b) & 0xFFFF if g else 1) for b, _, g in segs) + b"\0\0" * n
    sub = struct.pack(">3H", 4, len(sub) + 6, 0) + sub
    return struct.pack(">HHHHIHHI", 0, 2, 0, 3, 20, 3, 1, 20) + sub


def build(weight):
    s, cap, hy, lsb, asc, desc = WEIGHTS[weight]
    table = glyphs(s, cap, hy, lsb, asc, desc)
    codes = sorted(table)
    notdef = [rect(40, 0, 440, cap), list(reversed(rect(40 + s, s, 440 - s, cap - s)))]
    items = [(480, notdef)] + [table[c] for c in codes]
    body, loca, hmtx, boxes = b"", [0], b"", []
    for adv, contours in items:
        data, box = glyf(contours)
        body += data
        loca.append(len(body))
        hmtx += struct.pack(">Hh", round(adv), box[0])
        boxes.append(box)
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)
    wide = max(round(a) for a, _ in items)
    most = max(sum(len(c) for c in cs) for _, cs in items)
    family = "Gibs Symbols"
    names = {1: family, 2: weight, 3: f"{family} {weight}", 4: f"{family} {weight}", 5: "Version 1.0", 6: f"GibsSymbols-{weight}"}
    recs, store = b"", b""
    for k in sorted(names):
        v = names[k].encode("utf-16-be")
        recs += struct.pack(">6H", 3, 1, 0x409, k, len(v), len(store))
        store += v
    # bit rentang Unicode: Latin dasar, Latin-1, tanda baca, panah, blok, geometri, simbol lain
    bits = sum(1 << b for b in (0, 1, 31)), sum(1 << (b - 32) for b in (37, 44, 45, 46))
    os2 = struct.pack(">HhHHH", 4, round(sum(round(a) for a, _ in items) / len(items)), {"Thin": 100, "Regular": 400, "Black": 900}[weight], 5, 0)
    os2 += struct.pack(">10h", 650, 700, 0, 140, 650, 700, 0, 480, s, hy) + struct.pack(">h", 0) + b"\0" * 10
    os2 += struct.pack(">4I", bits[0], bits[1], 0, 0) + b"GIBS" + struct.pack(">3H", 0x40, codes[0], codes[-1])
    os2 += struct.pack(">3hHH", asc, desc, 108, asc, -desc) + struct.pack(">2I", 1, 0) + struct.pack(">hhHHH", round(cap * 0.76), cap, 0, 32, 0)
    tables = {
        b"OS/2": os2,
        b"cmap": cmap(codes),
        b"glyf": body,
        b"head": struct.pack(">IIIIHHQQ4hHHhhh", 0x10000, 0x10000, 0, 0x5F0F3CF5, 0x0003, UPM, 0, 0, x0, y0, x1, y1, 0, 8, 2, 1, 0),
        b"hhea": struct.pack(">I3hH11hH", 0x10000, asc, desc, 108, wide, x0, 0, x1, 1, 0, 0, 0, 0, 0, 0, 0, len(items)),
        b"hmtx": hmtx,
        b"loca": b"".join(struct.pack(">I", v) for v in loca),
        b"maxp": struct.pack(">I14H", 0x10000, len(items), most, 3, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0),
        b"name": struct.pack(">3H", 0, len(names), 6 + len(recs)) + recs + store,
        b"post": struct.pack(">IIhhIIIII", 0x30000, 0, -100, s, 0, 0, 0, 0, 0),
    }
    n = len(tables)
    p = 2 ** int(math.log2(n))
    head = struct.pack(">I4H", 0x10000, n, p * 16, int(math.log2(p)), (n - p) * 16)
    off, data, adj = 12 + 16 * n, b"", 0
    for tag in sorted(tables):
        t = tables[tag]
        pad = t + b"\0" * (-len(t) % 4)
        if tag == b"head":
            adj = off + len(data) + 8
        head += tag + struct.pack(">3I", total(pad), off + len(data), len(t))
        data += pad
    font = bytearray(head + data)
    struct.pack_into(">I", font, adj, (0xB1B0AFBA - total(bytes(font))) & 0xFFFFFFFF)
    return bytes(font)


def total(b):
    return sum(struct.unpack(f">{len(b) // 4}I", b)) & 0xFFFFFFFF


if __name__ == "__main__":
    os.makedirs(OUT_DIR, exist_ok=True)
    for w in WEIGHTS:
        path = os.path.join(OUT_DIR, f"GibsSymbols-{w}.ttf")
        with open(path, "wb") as f:
            f.write(build(w))
        print(path, os.path.getsize(path))
