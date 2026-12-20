"""Generate hand-painted pixel-art textures for Autumn Post (秋风邮路).

Zero external dependencies beyond numpy (uses Python stdlib zlib/struct to write PNG).
All textures use a warm, cohesive A Short Hike-inspired autumn palette with subtle
hand-painted pixel grain and dithering.
"""
import math
import os
import struct
import zlib
import numpy as np

from terrain_math import WORLD_HALF, road_distance, stream_center_z, terrain_height

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "textures")
os.makedirs(OUT_DIR, exist_ok=True)


def write_png(path: str, rgb: np.ndarray) -> None:
    """Write an (H, W, 3) uint8 numpy array to a PNG file."""
    h, w, c = rgb.shape
    assert c == 3
    raw = b"".join(b"\x00" + rgb[y].tobytes() for y in range(h))

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def value_noise(w: int, h: int, scale: int, seed: int = 0) -> np.ndarray:
    rng = np.random.default_rng(seed)
    gw = max(2, w // scale + 2)
    gh = max(2, h // scale + 2)
    grid = rng.random((gh, gw), dtype=np.float32)
    y = np.linspace(0, gh - 2, h, dtype=np.float32)
    x = np.linspace(0, gw - 2, w, dtype=np.float32)
    yi = np.floor(y).astype(int)
    xi = np.floor(x).astype(int)
    yf = (y - yi)[:, None]
    xf = (x - xi)[None, :]
    sy = yf * yf * (3 - 2 * yf)
    sx = xf * xf * (3 - 2 * xf)
    v00 = grid[yi[:, None], xi[None, :]]
    v10 = grid[yi[:, None], xi[None, :] + 1]
    v01 = grid[yi[:, None] + 1, xi[None, :]]
    v11 = grid[yi[:, None] + 1, xi[None, :] + 1]
    return (v00 * (1 - sx) + v10 * sx) * (1 - sy) + (v01 * (1 - sx) + v11 * sx) * sy


def lerp_c(c1, c2, t):
    return c1 * (1.0 - t[..., None]) + c2 * t[..., None]


def clamp_u8(arr: np.ndarray) -> np.ndarray:
    return np.clip(arr, 0, 255).astype(np.uint8)


def quantize_palette(img: np.ndarray, levels: int = 18) -> np.ndarray:
    """Gentle painterly quantization so textures feel handcrafted & crisp."""
    return np.clip(np.round(img / 255.0 * levels) / levels * 255.0, 0, 255).astype(np.uint8)


def make_wood_planks(path: str, base_rgb, dark_rgb, hi_rgb, size=64, planks=4, seed=1):
    rng = np.random.default_rng(seed)
    n1 = value_noise(size, size, 6, seed)
    n2 = value_noise(size, size, 2, seed + 10)
    img = np.zeros((size, size, 3), dtype=np.float32)
    plank_h = size // planks
    for y in range(size):
        p = y // plank_h
        ly = y % plank_h
        shift = float((p % 2) * 0.1 - 0.05) + float(rng.uniform(-0.015, 0.015))
        for x in range(size):
            grain = math.sin((y * 0.9 + n1[y, x] * 4.5)) * 0.5 + 0.5
            t = 0.45 + 0.35 * grain + 0.2 * n2[y, x] + shift
            c = base_rgb * (0.78 + 0.42 * t)
            # seam lines
            if ly == 0:
                c = dark_rgb
            elif ly == 1:
                c = hi_rgb * 0.9 + base_rgb * 0.1
            # vertical joint offset per plank
            joint_x = (p * 19 + 11) % size
            if x == joint_x and 0 < ly < plank_h:
                c = dark_rgb
            # nails
            if ly in (3, plank_h - 3) and x in ((joint_x + 3) % size, (joint_x - 3) % size):
                c = dark_rgb * 0.85
            img[y, x] = c
    write_png(path, quantize_palette(img, 20))


def make_plaster_wall(path: str, size=64, seed=2):
    n1 = value_noise(size, size, 8, seed)
    n2 = value_noise(size, size, 3, seed + 5)
    cream = np.array([244, 232, 206], dtype=np.float32)
    warm = np.array([228, 209, 174], dtype=np.float32)
    shadow = np.array([196, 170, 136], dtype=np.float32)
    img = lerp_c(warm, cream, n1)
    img = lerp_c(img, shadow, np.clip((0.38 - n2) * 1.4, 0, 0.6))
    # slight lower weathering
    grad = np.linspace(0.0, 1.0, size)[:, None] ** 3.2
    img = lerp_c(img, shadow, grad * 0.48)
    write_png(path, quantize_palette(img, 20))


def make_shingle_roof(path: str, c_main, c_hi, c_dark, size=64, rows=6, seed=3):
    rng = np.random.default_rng(seed)
    n = value_noise(size, size, 4, seed)
    img = np.zeros((size, size, 3), dtype=np.float32)
    rh = size // rows
    sw = 8
    for y in range(size):
        r = y // rh
        ly = y % rh
        offset = (r % 2) * (sw // 2)
        for x in range(size):
            sx = (x + offset) % sw
            tid = ((x + offset) // sw) * 31 + r * 17
            tint = ((tid * 13) % 11) / 10.0 * 0.24 - 0.12
            c = c_main * (1.0 + tint + (n[y, x] - 0.5) * 0.14)
            if ly == rh - 1:
                c = c_dark
            elif ly == rh - 2 and 1 <= sx <= sw - 2:
                c = c_dark * 0.45 + c * 0.55
            elif ly == 0:
                c = c_hi
            if sx == 0 and ly > 1:
                c = c * 0.72 + c_dark * 0.28
            img[y, x] = c
    write_png(path, quantize_palette(img, 18))


def make_cobble(path: str, size=64, seed=4):
    rng = np.random.default_rng(seed)
    n = value_noise(size, size, 4, seed)
    mortar = np.array([154, 134, 108], dtype=np.float32)
    stones = [
        np.array([188, 173, 152], dtype=np.float32),
        np.array([170, 156, 138], dtype=np.float32),
        np.array([196, 169, 139], dtype=np.float32),
        np.array([158, 148, 135], dtype=np.float32),
    ]
    img = np.tile(mortar, (size, size, 1))
    rows = 4
    rh = size // rows
    for r in range(rows):
        off = (r % 2) * 8
        for c in range(5):
            x0 = (c * 16 + off - 1) % size
            y0 = r * rh + 1
            col = stones[(r * 3 + c * 7) % len(stones)]
            for dy in range(rh - 2):
                for dx in range(13):
                    xx = (x0 + dx) % size
                    yy = (y0 + dy) % size
                    if (dx in (0, 12) and dy in (0, rh - 3)):
                        continue
                    v = col * (0.9 + 0.22 * n[yy, xx])
                    if dy == 0:
                        v = v * 1.12
                    elif dy == rh - 3:
                        v = v * 0.82
                    img[yy, xx] = v
    write_png(path, quantize_palette(img, 18))


def make_bark(path: str, c_base, c_dark, c_hi, size=64, seed=5):
    n1 = value_noise(size, size, 4, seed)
    n2 = value_noise(size, size, 2, seed + 17)
    img = np.zeros((size, size, 3), dtype=np.float32)
    for y in range(size):
        for x in range(size):
            ridge = math.sin(x * 0.65 + n1[y, x] * 4.2) * 0.5 + 0.5
            c = c_base * (0.78 + 0.36 * ridge + 0.14 * n2[y, x])
            if ridge < 0.22:
                c = c_dark
            elif ridge > 0.86 and n2[y, x] > 0.55:
                c = c_hi
            img[y, x] = c
    write_png(path, quantize_palette(img, 18))


def make_foliage(path: str, c_dark, c_mid, c_hi, size=64, seed=6):
    rng = np.random.default_rng(seed)
    n1 = value_noise(size, size, 6, seed)
    img = lerp_c(c_dark, c_mid, n1)
    # Paint little leaf clusters
    for _ in range(160):
        cx = int(rng.integers(0, size))
        cy = int(rng.integers(0, size))
        rad = int(rng.integers(2, 4))
        tone = rng.random()
        col = c_hi if tone > 0.62 else (c_mid if tone > 0.25 else c_dark)
        for dy in range(-rad, rad + 1):
            for dx in range(-rad, rad + 1):
                if dx * dx + dy * dy <= rad * rad - (1 if rng.random() < 0.3 else 0):
                    img[(cy + dy) % size, (cx + dx) % size] = col * (0.94 + rng.random() * 0.12)
    write_png(path, quantize_palette(img, 18))


def make_rock(path: str, size=64, seed=7):
    n1 = value_noise(size, size, 8, seed)
    n2 = value_noise(size, size, 3, seed + 12)
    c1 = np.array([112, 108, 104], dtype=np.float32)
    c2 = np.array([152, 144, 134], dtype=np.float32)
    moss = np.array([138, 144, 82], dtype=np.float32)
    img = lerp_c(c1, c2, n1 * 0.7 + n2 * 0.3)
    # subtle warm moss flecks on top edge
    moss_mask = np.clip((n1 - 0.58) * 3.0, 0, 1) * np.linspace(0.9, 0.0, size)[:, None]
    img = lerp_c(img, moss, moss_mask * 0.65)
    write_png(path, quantize_palette(img, 18))


def make_fabric_scarf(path: str, size=32, seed=8):
    c1 = np.array([216, 68, 52], dtype=np.float32)
    c2 = np.array([186, 48, 40], dtype=np.float32)
    stripe = np.array([246, 212, 132], dtype=np.float32)
    img = np.zeros((size, size, 3), dtype=np.float32)
    for y in range(size):
        for x in range(size):
            knit = (x + y) % 2 == 0
            c = c1 if knit else c2
            if y % 8 in (3, 4):
                c = stripe if knit else stripe * 0.9
            img[y, x] = c
    write_png(path, clamp_u8(img))


def make_terrain_albedo(path: str, size=512, seed=99):
    """Bake a rich hand-painted pixel-grain autumn terrain map matching terrain_math.py!"""
    rng = np.random.default_rng(seed)
    n_macro = value_noise(size, size, 32, seed)
    n_med = value_noise(size, size, 10, seed + 13)
    n_fine = value_noise(size, size, 3, seed + 29)

    grass_warm = np.array([148, 162, 74], dtype=np.float32)
    grass_gold = np.array([196, 174, 78], dtype=np.float32)
    grass_deep = np.array([108, 130, 62], dtype=np.float32)
    forest_moss = np.array([96, 118, 58], dtype=np.float32)
    dirt_light = np.array([204, 164, 114], dtype=np.float32)
    dirt_dark = np.array([162, 122, 82], dtype=np.float32)
    sand_bank = np.array([214, 186, 136], dtype=np.float32)
    pebble = np.array([138, 128, 108], dtype=np.float32)
    town_cobble = np.array([194, 176, 148], dtype=np.float32)
    leaf_red = np.array([214, 92, 54], dtype=np.float32)
    leaf_orange = np.array([232, 148, 56], dtype=np.float32)

    img = np.zeros((size, size, 3), dtype=np.float32)

    # Note: image row 0 is UV v=1 -> Godot z=-WORLD_HALF (North)
    # image row size-1 is UV v=0 -> Godot z=+WORLD_HALF (South)
    for py in range(size):
        gz = -WORLD_HALF + (py / (size - 1)) * (2.0 * WORLD_HALF)
        for px in range(size):
            gx = -WORLD_HALF + (px / (size - 1)) * (2.0 * WORLD_HALF)

            # Base grass blend
            m = n_macro[py, px]
            d = n_med[py, px]
            f = n_fine[py, px]
            c = grass_warm * (1.0 - m) + grass_gold * m
            if d < 0.36:
                c = c * 0.65 + grass_deep * 0.35

            # Darker cozy moss in Misty Pine Forest (NW, further behind hill)
            d_forest = math.hypot((gx + 44.0) * 0.85, (gz + 35.0) * 0.85)
            if d_forest < 34.0:
                tf = max(0.0, min(1.0, (34.0 - d_forest) / 18.0))
                c = c * (1.0 - tf * 0.65) + forest_moss * (tf * 0.65)

            # Golden meadow in Golden Valley (NE)
            d_valley = math.hypot((gx - 28.0) * 0.9, (gz + 17.0) * 0.9)
            if d_valley < 24.0:
                tv = max(0.0, min(1.0, (24.0 - d_valley) / 12.0))
                c = c * (1.0 - tv * 0.45) + grass_gold * (tv * 0.45)

            # Town cobblestone square near (0, 34)
            d_sq = math.hypot((gx + 2.0) * 0.85, (gz - 35.0) * 0.95)
            if d_sq < 11.5:
                ts = max(0.0, min(1.0, (11.5 - d_sq) / 3.5))
                cob = town_cobble * (0.9 + 0.18 * (((px // 2 + py // 2) % 2) * 0.5 + f * 0.5))
                c = c * (1.0 - ts) + cob * ts

            # Winding dirt roads
            rd = road_distance(gx, gz)
            rw = 2.65 + (d - 0.5) * 0.7
            if rd < rw + 1.0:
                tr = max(0.0, min(1.0, (rw + 1.0 - rd) / 1.35))
                dc = dirt_light * (0.85 + 0.25 * f) if rd < rw - 0.4 else dirt_dark * (0.9 + 0.18 * f)
                # Subtle cart-track/tire highlight
                c = c * (1.0 - tr) + dc * tr

            # Stream sandy/pebbly banks
            sd = abs(gz - stream_center_z(gx))
            if sd < 6.4:
                tb = max(0.0, min(1.0, (6.4 - sd) / 2.2))
                sc_col = pebble * (0.88 + 0.24 * f) if sd < 3.4 else sand_bank * (0.9 + 0.2 * f)
                c = c * (1.0 - tb) + sc_col * tb

            # Crisp pixel grain dither
            c *= (0.95 + 0.1 * f)

            # Gentle outer rim autumn forest floor
            h = terrain_height(gx, gz)
            if h > 6.8:
                th = max(0.0, min(1.0, (h - 6.8) / 5.5))
                c = c * (1.0 - th * 0.5) + np.array([138, 108, 66], dtype=np.float32) * (th * 0.5)

            img[py, px] = c

    # Scatter tiny hand-painted fallen autumn leaf specks around town, valley & forest!
    for _ in range(1800):
        lx = int(rng.integers(24, size - 24))
        ly = int(rng.integers(24, size - 24))
        gx = -WORLD_HALF + (lx / (size - 1)) * (2.0 * WORLD_HALF)
        gz = -WORLD_HALF + (ly / (size - 1)) * (2.0 * WORLD_HALF)
        if abs(gz - stream_center_z(gx)) < 4.5:
            continue
        col = leaf_red if rng.random() < 0.48 else leaf_orange
        img[ly, lx] = col
        if rng.random() < 0.35:
            img[ly, min(size - 1, lx + 1)] = col * 0.92

    write_png(path, quantize_palette(img, 24))


def main():
    print("Generating hand-painted pixel textures...")
    make_wood_planks(
        os.path.join(OUT_DIR, "wood_warm.png"),
        np.array([156, 104, 62], dtype=np.float32),
        np.array([92, 56, 34], dtype=np.float32),
        np.array([196, 142, 92], dtype=np.float32),
        seed=11,
    )
    make_wood_planks(
        os.path.join(OUT_DIR, "wood_dark.png"),
        np.array([108, 72, 48], dtype=np.float32),
        np.array([62, 40, 26], dtype=np.float32),
        np.array([144, 102, 70], dtype=np.float32),
        seed=12,
    )
    make_wood_planks(
        os.path.join(OUT_DIR, "wood_bridge.png"),
        np.array([142, 100, 68], dtype=np.float32),
        np.array([82, 56, 38], dtype=np.float32),
        np.array([182, 138, 98], dtype=np.float32),
        planks=6,
        seed=13,
    )
    make_plaster_wall(os.path.join(OUT_DIR, "plaster_cream.png"), seed=21)
    make_shingle_roof(
        os.path.join(OUT_DIR, "roof_terracotta.png"),
        np.array([186, 86, 56], dtype=np.float32),
        np.array([222, 124, 86], dtype=np.float32),
        np.array([116, 48, 34], dtype=np.float32),
        seed=31,
    )
    make_shingle_roof(
        os.path.join(OUT_DIR, "roof_slate.png"),
        np.array([86, 114, 118], dtype=np.float32),
        np.array([124, 152, 154], dtype=np.float32),
        np.array([52, 72, 76], dtype=np.float32),
        seed=32,
    )
    make_shingle_roof(
        os.path.join(OUT_DIR, "roof_honey.png"),
        np.array([208, 146, 58], dtype=np.float32),
        np.array([238, 184, 92], dtype=np.float32),
        np.array([138, 88, 34], dtype=np.float32),
        seed=33,
    )
    make_cobble(os.path.join(OUT_DIR, "cobble_stone.png"), seed=41)
    make_bark(
        os.path.join(OUT_DIR, "bark_brown.png"),
        np.array([108, 76, 54], dtype=np.float32),
        np.array([62, 42, 30], dtype=np.float32),
        np.array([144, 106, 76], dtype=np.float32),
        seed=51,
    )
    make_bark(
        os.path.join(OUT_DIR, "bark_birch.png"),
        np.array([228, 218, 202], dtype=np.float32),
        np.array([72, 62, 56], dtype=np.float32),
        np.array([248, 242, 232], dtype=np.float32),
        seed=52,
    )
    make_foliage(
        os.path.join(OUT_DIR, "leaf_maple_red.png"),
        np.array([154, 44, 34], dtype=np.float32),
        np.array([214, 78, 46], dtype=np.float32),
        np.array([246, 134, 68], dtype=np.float32),
        seed=61,
    )
    make_foliage(
        os.path.join(OUT_DIR, "leaf_maple_orange.png"),
        np.array([178, 82, 28], dtype=np.float32),
        np.array([232, 132, 42], dtype=np.float32),
        np.array([250, 188, 78], dtype=np.float32),
        seed=62,
    )
    make_foliage(
        os.path.join(OUT_DIR, "leaf_ginkgo_gold.png"),
        np.array([186, 134, 34], dtype=np.float32),
        np.array([234, 186, 48], dtype=np.float32),
        np.array([254, 226, 108], dtype=np.float32),
        seed=63,
    )
    make_foliage(
        os.path.join(OUT_DIR, "leaf_pine.png"),
        np.array([42, 74, 52], dtype=np.float32),
        np.array([62, 106, 68], dtype=np.float32),
        np.array([96, 138, 78], dtype=np.float32),
        seed=64,
    )
    make_rock(os.path.join(OUT_DIR, "rock_mossy.png"), seed=71)
    make_fabric_scarf(os.path.join(OUT_DIR, "scarf_red.png"), seed=81)
    make_terrain_albedo(os.path.join(OUT_DIR, "terrain_autumn.png"), size=512, seed=99)
    print(f"Saved 17 textures to {OUT_DIR}")


if __name__ == "__main__":
    main()
