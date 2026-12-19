"""Shared terrain math for Autumn Post (秋风邮路).

All coordinates use Godot world space (x = East, z = South, y = Up).
When used inside Blender, convert (gx, gz, gy) -> (gx, -gz, gy) so that
Blender's default glTF export (+Y up) restores (gx, gy, gz) exactly.

Keep scripts/world/terrain_height.gd strictly synchronized with this file!
"""
import math

WORLD_HALF = 76.0
WATER_LEVEL = 0.25

# Winding dirt road polylines in (gx, gz)
ROAD_TOWN_TO_VALLEY = [
    (0.0, 39.0),
    (0.0, 29.0),
    (4.5, 22.0),
    (8.5, 16.5),
    (8.5, 6.5),   # crosses East bridge
    (12.5, -1.0),
    (19.5, -9.5),
    (22.5, -17.0),
    (25.5, -22.5),
]

ROAD_VALLEY_TO_FOREST = [
    (22.5, -17.0),
    (13.0, -24.5),
    (2.0, -28.0),
    (-10.0, -26.0),
    (-21.0, -22.5),
    (-28.5, -21.5),
]

ROAD_FOREST_TO_TOWN = [
    (-28.5, -21.5),
    (-24.0, -11.5),
    (-18.5, -2.5),
    (-16.0, 3.0),
    (-16.0, 12.0),  # crosses West bridge
    (-11.5, 20.5),
    (-5.5, 26.5),
    (0.0, 29.0),
]

ALL_ROADS = [ROAD_TOWN_TO_VALLEY, ROAD_VALLEY_TO_FOREST, ROAD_FOREST_TO_TOWN]


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    if edge1 == edge0:
        return 0.0
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def stream_center_z(x: float) -> float:
    return 10.2 + 3.2 * math.sin(x * 0.07) - 1.2 * math.cos(x * 0.032)


def dist_to_segment(px: float, pz: float, ax: float, az: float, bx: float, bz: float) -> float:
    vx = bx - ax
    vz = bz - az
    wx = px - ax
    wz = pz - az
    c1 = vx * wx + vz * wz
    if c1 <= 0.0:
        return math.hypot(px - ax, pz - az)
    c2 = vx * vx + vz * vz
    if c2 <= c1:
        return math.hypot(px - bx, pz - bz)
    t = c1 / c2
    return math.hypot(px - (ax + t * vx), pz - (az + t * vz))


def road_distance(x: float, z: float) -> float:
    best = 999.0
    for poly in ALL_ROADS:
        for i in range(len(poly) - 1):
            d = dist_to_segment(x, z, poly[i][0], poly[i][1], poly[i + 1][0], poly[i + 1][1])
            if d < best:
                best = d
    return best


def is_on_bridge(x: float, z: float) -> float:
    """Return bridge deck height if (x, z) is on a bridge footprint, else -100."""
    # East main bridge (x=8.5, z from 8.2 to 15.8)
    ec = stream_center_z(8.5)
    if abs(x - 8.5) <= 2.25 and abs(z - ec) <= 4.3:
        t = abs(z - ec) / 4.3
        return 1.55 + (1.0 - t * t) * 0.32
    # West forest bridge (x=-16.0)
    wc = stream_center_z(-16.0)
    if abs(x - (-16.0)) <= 2.15 and abs(z - wc) <= 4.2:
        t = abs(z - wc) / 4.2
        return 1.55 + (1.0 - t * t) * 0.28
    return -100.0


def terrain_height(x: float, z: float) -> float:
    # Base gentle rolling autumn hills
    h = 1.65
    h += 0.55 * math.sin(x * 0.055 + 0.4) * math.cos(z * 0.052 - 0.3)
    h += 0.30 * math.sin(x * 0.11 - z * 0.09)

    # Broad elevated forest slope in the North-West
    d_forest = math.hypot((x + 31.0) * 0.85, (z + 25.0) * 0.9)
    h += 3.55 * (1.0 - smoothstep(10.0, 34.0, d_forest))

    # Gentle rise for Golden Valley in the North-East
    d_valley = math.hypot((x - 28.0) * 0.85, (z + 18.0) * 0.85)
    h += 1.25 * (1.0 - smoothstep(12.0, 32.0, d_valley))

    # Scenic North ridge behind the valley and forest
    if z < -32.0:
        h += 0.16 * (-32.0 - z) + 1.4 * math.sin(x * 0.08 + 1.0) * smoothstep(-32.0, -48.0, z)

    # Carve peaceful town plateau (South-center)
    d_town = math.hypot(x * 0.9, z - 35.0)
    t_town = 1.0 - smoothstep(11.0, 22.0, d_town)
    h = h * (1.0 - t_town) + 1.65 * t_town

    # Flatten Valley village plateau
    d_vplat = math.hypot((x - 28.0) * 0.85, (z + 17.5) * 0.8)
    t_vplat = 1.0 - smoothstep(10.5, 19.0, d_vplat)
    h = h * (1.0 - t_vplat) + 2.55 * t_vplat

    # Flatten Forest hunter cabin plateau
    d_fplat = math.hypot((x + 31.0) * 0.9, (z + 24.5) * 0.9)
    t_fplat = 1.0 - smoothstep(7.5, 15.0, d_fplat)
    h = h * (1.0 - t_fplat) + 4.95 * t_fplat

    # Carve the meandering autumn brook
    sc = stream_center_z(x)
    d_stream = abs(z - sc)
    if d_stream < 8.5:
        t_carve = 1.0 - smoothstep(1.9, 7.6, d_stream)
        target_bed = -0.68
        h = h * (1.0 - t_carve) + target_bed * t_carve

    # Smooth outer rim hills so player stays inside a picturesque bowl valley
    edge_r = max(abs(x), abs(z))
    if edge_r > 52.0:
        t_rim = smoothstep(52.0, 74.0, edge_r)
        rim_bump = 8.5 + 3.2 * math.sin(x * 0.13 + z * 0.11) + 1.8 * math.cos(x * 0.21 - z * 0.17)
        h += t_rim * t_rim * rim_bump

    return h


def surface_height(x: float, z: float) -> float:
    bh = is_on_bridge(x, z)
    th = terrain_height(x, z)
    if bh > -50.0 and bh > th:
        return bh
    return th
