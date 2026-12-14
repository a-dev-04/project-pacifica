#!/usr/bin/env python3
"""
Generate Pacifica_MainMapPath.bin (384 bytes: 12 blended 4bpp 8x8 tiles) directly
from a clean, user-supplied Donkey Kong Country 3 (USA) SNES ROM.

Blends the winding coastal dirt trail and cliffside wooden ladder leading into
World 9 (Pacifica) seamlessly onto the user's vanilla Main Map tiles.

Usage:
    python3 scripts/generate_mainmap_path.py <input_dkc3_usa.sfc> <output_Pacifica_MainMapPath.bin>
"""
from __future__ import annotations

import struct
import sys
from pathlib import Path


# Compressed asset offsets in clean Donkey Kong Country 3 (USA) HiROM
PC_LAYER1_MAINMAP_TM = 0x320000   # $F2:0000 -> Layer1_MainMap.bin
PC_LAYER1_MAINMAP_GFX = 0x350000  # $F5:0000 -> GFX_Layer1_MainMap.bin
PC_WORLD_PAL_PTRS = 0x3D54E9      # $FD:54E9 -> Map palette pointer table
BANK_FD_PC = 0x3D0000


def decompress_dkc3(data: bytes | memoryview) -> bytes:
    """Decompress DKC3 nibble-LZ stream (CODE_BB8639)."""
    b3a = data[1]
    b3b = data[2]
    b3e = data[3]
    b3f = data[4]
    w3c = bytes(data[5:7])
    dict16 = [bytes(data[7 + i * 2: 9 + i * 2]) for i in range(16)]

    out = bytearray()
    y = 0x27
    mid = False
    cur = 0

    def next_nibble() -> int:
        nonlocal y, mid, cur
        if not mid:
            cur = data[y]
            y += 1
            mid = True
            return (cur >> 4) & 0xF
        mid = False
        return cur & 0xF

    def next_byte() -> int:
        return (next_nibble() << 4) | next_nibble()

    while True:
        op = next_nibble()
        if op == 0x0:
            n = next_nibble()
            if n == 0:
                break
            for _ in range(n):
                out.append(next_byte())
        elif op == 0x1:
            out.append(next_byte())
        elif op == 0x2:
            out.append(next_byte())
            out.append(next_byte())
        elif op == 0x3:
            n = next_nibble() + 3
            val = next_byte()
            out.extend([val] * n)
        elif op == 0x4:
            out.extend([b3a] * (next_nibble() + 3))
        elif op == 0x5:
            out.extend([b3b] * (next_nibble() + 3))
        elif op == 0x6:
            out.extend(w3c)
        elif op == 0x7:
            out.append(b3e)
        elif op == 0x8:
            out.append(b3f)
        elif op == 0x9:
            pos = len(out) - (next_nibble() + 2)
            out.append(out[pos])
            out.append(out[pos + 1])
        elif op == 0xA:
            n = next_nibble() + 3
            pos = len(out) - (next_byte() + n)
            for i in range(n):
                out.append(out[pos + i])
        elif op == 0xB:
            n = next_nibble() + 3
            hi = next_nibble()
            lo = next_byte()
            pos = len(out) - (((hi << 8) | lo) + 0x103)
            for i in range(n):
                out.append(out[pos + i])
        elif op == 0xC:
            n = next_nibble() + 3
            b0 = next_byte()
            b1 = next_byte()
            pos = len(out) - ((b0 << 8) | b1)
            for i in range(n):
                out.append(out[pos + i])
        elif op == 0xD:
            out.append(out[-1])
        elif op == 0xE:
            out.append(out[-2])
            out.append(out[-2])
        elif op == 0xF:
            out.extend(dict16[next_nibble()])

    return bytes(out)


def dec_tile(b: bytes) -> list[int]:
    o = [0] * 64
    for y in range(8):
        p0, p1, p2, p3 = b[y * 2], b[y * 2 + 1], b[16 + y * 2], b[16 + y * 2 + 1]
        for x in range(8):
            s = 7 - x
            o[y * 8 + x] = (
                ((p0 >> s) & 1)
                | (((p1 >> s) & 1) << 1)
                | (((p2 >> s) & 1) << 2)
                | (((p3 >> s) & 1) << 3)
            )
    return o


def enc_tile(px: list[int]) -> bytes:
    b = bytearray(32)
    for y in range(8):
        p = [0, 0, 0, 0]
        for x in range(8):
            c = px[y * 8 + x] & 0xF
            for k in range(4):
                p[k] |= ((c >> k) & 1) << (7 - x)
        b[y * 2], b[y * 2 + 1], b[16 + y * 2], b[16 + y * 2 + 1] = p
    return bytes(b)


def flip_tile(t: list[int], h: int, v: int) -> list[int]:
    return [t[(7 - y if v else y) * 8 + (7 - x if h else x)] for y in range(8) for x in range(8)]


def tm_off(tx: int, ty: int) -> int:
    half = 0x1000 if tx >= 32 else 0
    return half + ty * 0x40 + (tx & 31) * 2


def get_word(tm: bytes, tx: int, ty: int) -> int:
    return struct.unpack_from("<H", tm, tm_off(tx, ty))[0]


def nearest_idx(rgb: tuple[int, int, int], pal_cols: list[tuple[int, int, int]], allowed=None) -> int:
    best_i, best_d = 1, 10**18
    for i in (allowed if allowed is not None else range(1, 16)):
        c = pal_cols[i]
        d = (rgb[0] - c[0]) ** 2 + (rgb[1] - c[1]) ** 2 + (rgb[2] - c[2]) ** 2
        if d < best_d:
            best_d, best_i = d, i
    return best_i


def extract_cell_indices(tm: bytes, tiles: list[list[int]], tx: int, ty: int):
    w = get_word(tm, tx, ty)
    tid = w & 0x3FF
    pal = (w >> 10) & 7
    hf = (w >> 14) & 1
    vf = (w >> 15) & 1
    return flip_tile(tiles[tid], hf, vf), pal


def generate_mainmap_path(rom_path: Path, out_bin: Path) -> bytes:
    rom = rom_path.read_bytes()
    # Strip 512-byte SMC header transparently if present
    if len(rom) == 0x400200:
        rom = rom[512:]
    if len(rom) != 0x400000:
        raise ValueError(f"Expected 4 MB DKC3 (USA) SNES ROM, got {len(rom)} bytes")

    mv = memoryview(rom)
    tm = decompress_dkc3(mv[PC_LAYER1_MAINMAP_TM:])
    gfx = decompress_dkc3(mv[PC_LAYER1_MAINMAP_GFX:])
    tiles = [dec_tile(gfx[i * 32:(i + 1) * 32]) for i in range(len(gfx) // 32)]
    while len(tiles) < 1024:
        tiles.append([0] * 64)

    pal_ptr = struct.unpack_from("<H", rom, PC_WORLD_PAL_PTRS + 9 * 2)[0]
    pal_pc = BANK_FD_PC + pal_ptr
    pals = []
    for p in range(8):
        cols = []
        for c in range(16):
            v = struct.unpack_from("<H", rom, pal_pc + (p * 16 + c) * 2)[0]
            cols.append((((v >> 0) & 31) * 255 // 31, ((v >> 5) & 31) * 255 // 31, ((v >> 10) & 31) * 255 // 31))
        pals.append(cols)

    # 1. Build 16x24 Pal 5 canvas for ty=22..24 (hillside dirt path below Pacifica's flagpole)
    top_canvas = [[0] * 16 for _ in range(24)]
    for ry in range(3):
        for rx in range(2):
            px, pal = extract_cell_indices(tm, tiles, 12 + rx, 22 + ry)
            assert pal == 5, f"Expected Pal 5 at ({12 + rx},{22 + ry}), got {pal}"
            for py in range(8):
                for pxx in range(8):
                    top_canvas[ry * 8 + py][rx * 8 + pxx] = px[py * 8 + pxx]

    path_profile = [
        (0,  7.5, 2.8, "tip"),
        (1,  7.5, 3.6, "pad"),
        (2,  7.4, 3.9, "pad"),
        (3,  7.3, 3.8, "pad"),
        (4,  7.1, 3.5, "mid"),
        (5,  6.9, 3.3, "mid"),
        (6,  6.8, 3.2, "mid"),
        (7,  6.8, 3.2, "mid"),
        (8,  6.9, 3.2, "mid"),
        (9,  7.1, 3.3, "mid"),
        (10, 7.3, 3.4, "mid"),
        (11, 7.6, 3.4, "mid"),
        (12, 7.9, 3.5, "mid"),
        (13, 8.1, 3.5, "mid"),
        (14, 8.1, 3.5, "mid"),
        (15, 8.0, 3.5, "mid"),
        (16, 7.9, 3.5, "mid"),
        (17, 7.8, 3.5, "mid"),
        (18, 7.7, 3.6, "mid"),
        (19, 7.6, 3.8, "crest"),
        (20, 7.5, 4.0, "crest"),
        (21, 7.5, 4.1, "crest"),
        (22, 7.5, 4.2, "crest"),
        (23, 7.5, 4.2, "lip"),
    ]

    for y, cx, hw, style in path_profile:
        for x in range(16):
            jitter = (((x * 7 + y * 13) % 5) - 2) * 0.14
            dx = (x + 0.5) - cx
            dist = abs(dx) + jitter
            if dist <= hw + 1.15:
                orig = top_canvas[y][x]
                if style == "tip":
                    if dist <= 1.4:
                        c = 0xD if (x + y) % 2 == 0 else 0xB
                    elif dist <= 2.3:
                        c = 0xE if dx < 0 else 0xF
                    else:
                        c = orig if orig in (4, 5, 6) else 0x6
                    top_canvas[y][x] = c
                elif style == "lip":
                    if x in (3, 11):
                        top_canvas[y][x] = 0xD
                    elif x in (4, 12):
                        top_canvas[y][x] = 0xF
                    elif dist <= hw - 1.5:
                        top_canvas[y][x] = 0xB if (x + y) % 2 == 0 else 0xD
                    elif dist <= hw - 0.2:
                        top_canvas[y][x] = 0xE if dx < 0 else 0xF
                    elif dist <= hw + 0.7:
                        top_canvas[y][x] = 0x5 if dx > 0 else 0x6
                else:
                    if dist <= hw - 1.8:
                        c = 0xC if (dx < 0.8 and ((x + y) % 3 != 0)) else 0xB
                    elif dist <= hw - 0.7:
                        if dx < 0:
                            c = 0xB if (x + y) % 2 == 0 else 0xD
                        else:
                            c = 0xD if (x + y) % 2 == 0 else 0xE
                    elif dist <= hw + 0.15:
                        if dx < 0:
                            c = 0xE if (x + y) % 2 == 0 else 0x9
                        else:
                            c = 0xF if (x + y) % 2 == 0 else 0xE
                    else:
                        if dx > 0 and orig >= 7:
                            c = 0x5 if orig <= 8 else 0x6
                        elif dx < 0 and orig <= 5:
                            c = 0x6
                        else:
                            c = orig
                    top_canvas[y][x] = c

    # 2. Build 16x24 Pal 4 canvas for ty=25..27 (rocky cliff ladder into NW Lake)
    bot_canvas = [[0] * 16 for _ in range(24)]
    for ry in range(3):
        for rx in range(2):
            px, pal = extract_cell_indices(tm, tiles, 12 + rx, 25 + ry)
            for py in range(8):
                for pxx in range(8):
                    idx = px[py * 8 + pxx]
                    if idx == 0:
                        bot_canvas[ry * 8 + py][rx * 8 + pxx] = 0
                    elif pal == 4:
                        bot_canvas[ry * 8 + py][rx * 8 + pxx] = idx
                    else:
                        rgb = pals[pal][idx]
                        bot_canvas[ry * 8 + py][rx * 8 + pxx] = nearest_idx(
                            rgb, pals[4], allowed=[1, 2, 3, 4, 5, 6, 7, 8]
                        )

    for y in range(1, 22):
        for sx in (2, 13):
            if bot_canvas[y][sx] != 0:
                orig = bot_canvas[y][sx]
                if sx == 2:
                    if orig in (5, 6):
                        bot_canvas[y][sx] = 4
                    elif orig in (4, 7):
                        bot_canvas[y][sx] = 3
                else:
                    if orig in (5, 6):
                        bot_canvas[y][sx] = 3
                    elif orig in (4, 7):
                        bot_canvas[y][sx] = 2
                    else:
                        bot_canvas[y][sx] = 1

    for x in range(5, 11):
        bot_canvas[0][x] = 4 if (x % 2 == 0) else 3

    for y in range(0, 23):
        wet = y >= 20
        grain = (y * 3) % 5
        if y == 0:
            bot_canvas[y][3] = 6
            bot_canvas[y][4] = 3
            bot_canvas[y][11] = 6
            bot_canvas[y][12] = 3
        elif wet:
            if y == 20:
                bot_canvas[y][3] = 4; bot_canvas[y][4] = 2
                bot_canvas[y][11] = 4; bot_canvas[y][12] = 2
            elif y == 21:
                bot_canvas[y][3] = 3; bot_canvas[y][4] = 2
                bot_canvas[y][11] = 3; bot_canvas[y][12] = 2
            else:
                bot_canvas[y][3] = 2; bot_canvas[y][4] = 1
                bot_canvas[y][11] = 2; bot_canvas[y][12] = 1
        else:
            bot_canvas[y][3] = 5 if grain != 0 else 4
            bot_canvas[y][4] = 2 if grain in (0, 2, 4) else 3
            bot_canvas[y][11] = 5 if grain != 1 else 4
            bot_canvas[y][12] = 2 if grain in (1, 3) else 3

    for idx_r, ry in enumerate((2, 6, 10, 14, 18)):
        for x in range(5, 11):
            g = (x * 5 + idx_r * 7) % 4
            if ry == 18:
                bot_canvas[ry][x] = 5 if x not in (5, 10) else 4
                bot_canvas[ry + 1][x] = 2 if x in (5, 10) else 3
            else:
                if x in (5, 10):
                    bot_canvas[ry][x] = 5
                    bot_canvas[ry + 1][x] = 2
                else:
                    bot_canvas[ry][x] = 6 if g in (0, 2, 3) else 5
                    bot_canvas[ry + 1][x] = 3 if g != 3 else 2
            sy = ry + 2
            if sy < 24 and bot_canvas[sy][x] != 0:
                orig = bot_canvas[sy][x]
                bot_canvas[sy][x] = 2 if orig in (4, 5, 6, 7) else 1

    bot_canvas[1][2] = 7
    bot_canvas[2][13] = 8

    # 3. Slice into 12 4bpp SNES tiles (384 bytes)
    new_tiles = []
    for ry in range(3):
        for rx in range(2):
            new_tiles.append([top_canvas[ry * 8 + py][rx * 8 + pxx] for py in range(8) for pxx in range(8)])
    for ry in range(3):
        for rx in range(2):
            new_tiles.append([bot_canvas[ry * 8 + py][rx * 8 + pxx] for py in range(8) for pxx in range(8)])

    raw = b"".join(enc_tile(t) for t in new_tiles)
    assert len(raw) == 384
    out_bin.parent.mkdir(parents=True, exist_ok=True)
    out_bin.write_bytes(raw)
    return raw


def main() -> int:
    if len(sys.argv) != 3:
        print(f"Usage: {sys.argv[0]} <input_dkc3_usa.sfc> <output_Pacifica_MainMapPath.bin>", file=sys.stderr)
        return 1
    rom_path = Path(sys.argv[1])
    out_bin = Path(sys.argv[2])
    raw = generate_mainmap_path(rom_path, out_bin)
    print(f"Generated {out_bin} ({len(raw)} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
