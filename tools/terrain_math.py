"""Shared terrain math for Autumn Post (秋风邮路).

All coordinates use Godot world space (x = East, z = South, y = Up).
When used inside Blender, convert (gx, gz, gy) -> (gx, -gz, gy) so that
Blender's default glTF export (+Y up) restores (gx, gy, gz) exactly.

Keep scripts/world/terrain_height.gd strictly synchronized with this file!
"""
import math

WORLD_HALF = 96.0
WATER_LEVEL = 0.25

# Bridge anchor X positions & half-span along Z
BRIDGE_EAST_X = 8.5
BRIDGE_WEST_X = -16.0
BRIDGE_HALF_LEN = 6.8
BRIDGE_HALF_WID = 2.35
BRIDGE_DECK_BASE = 1.48
BRIDGE_ARCH_H = 0.52

# Winding dirt road polylines in (gx, gz)
ROAD_TOWN_TO_VALLEY = [
    (0.0, 39.0),
    (0.0, 29.0),
    (4.5, 22.0),
    (8.5, 18.0),
    (8.5, 3.5),    # crosses East bridge cleanly
    (12.5, -2.5),
    (19.5, -9.5),
    (22.5, -17.0),
    (25.5, -22.5),
]

# Valley -> Hill -> Hunter's Hollow
ROAD_VALLEY_TO_FOREST = [
    (22.5, -17.0),
    (12.0, -24.5),
    (0.0, -28.0),
    (-14.0, -27.5),
    (-26.0, -24.5),  # cresting the scenic ridge hill!
    (-35.0, -29.0),
    (-42.5, -34.0),
]

# West Trail -> Hill Overlook -> Hunter's Hollow -> back to Town
ROAD_FOREST_TO_TOWN = [
    (-42.5, -34.0),
    (-37.0, -25.0),
    (-28.0, -16.5),  # climbs over the scenic hill!
    (-21.0, -7.5),
    (-16.0, 2.0),
    (-16.0, 15.5),   # crosses West bridge cleanly
    (-11.5, 22.0),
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
    return 10.2 + 3.0 * math.sin(x * 0.065) - 1.1 * math.cos(x * 0.030)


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
    for bx in (BRIDGE_EAST_X, BRIDGE_WEST_X):
        bc = stream_center_z(bx)
        dz = abs(z - bc)
        if abs(x - bx) <= BRIDGE_HALF_WID and dz <= BRIDGE_HALF_LEN:
            t = dz / BRIDGE_HALF_LEN
            # Smooth gentle arch in the middle transitioning cleanly down to bank height (1.48)
            return BRIDGE_DECK_BASE + (1.0 - t * t) * BRIDGE_ARCH_H
    return -100.0


def terrain_height(x: float, z: float) -> float:
    # Base gentle rolling autumn hills
    h = 1.60
    h += 0.52 * math.sin(x * 0.05 + 0.4) * math.cos(z * 0.048 - 0.3)
    h += 0.28 * math.sin(x * 0.10 - z * 0.085)

    # Gentle rise for Golden Valley in the North-East
    d_valley = math.hypot((x - 28.0) * 0.85, (z + 18.0) * 0.85)
    h += 1.25 * (1.0 - smoothstep(12.0, 32.0, d_valley))

    # Scenic Climbable Ridge Hill between the bridges/valley and the Hunter's Cabin!
    d_hill1 = math.hypot((x + 27.5) * 0.92, (z + 17.5) * 0.98)
    h += 4.35 * (1.0 - smoothstep(2.5, 16.5, d_hill1))
    d_hill2 = math.hypot((x + 24.5) * 0.88, (z + 25.0) * 1.05)
    h += 3.85 * (1.0 - smoothstep(2.0, 15.0, d_hill2))

    # Deep Misty Pine Hollow further NW (so you climb OVER the hill and roll down to the cabin!)
    d_forest = math.hypot((x + 45.0) * 0.88, (z + 37.0) * 0.88)
    h += 2.85 * (1.0 - smoothstep(12.0, 36.0, d_forest))

    # Scenic far North ridge behind everything
    if z < -46.0:
        h += 0.17 * (-46.0 - z) + 1.5 * math.sin(x * 0.07 + 1.0) * smoothstep(-46.0, -64.0, z)

    # Carve peaceful town plateau (South-center)
    d_town = math.hypot(x * 0.9, z - 35.0)
    t_town = 1.0 - smoothstep(11.0, 22.0, d_town)
    h = h * (1.0 - t_town) + 1.60 * t_town

    # Flatten Valley village plateau
    d_vplat = math.hypot((x - 28.0) * 0.85, (z + 17.5) * 0.8)
    t_vplat = 1.0 - smoothstep(10.5, 19.0, d_vplat)
    h = h * (1.0 - t_vplat) + 2.55 * t_vplat

    # Flatten Hunter's Hollow cabin plateau (further NW, tucked behind the ridge hill!)
    d_fplat = math.hypot((x + 45.5) * 0.9, (z + 37.5) * 0.9)
    t_fplat = 1.0 - smoothstep(8.5, 16.0, d_fplat)
    h = h * (1.0 - t_fplat) + 3.95 * t_fplat

    # Gently raise bridge approach pads so roads meet the bridge abutments seamlessly!
    for bx in (BRIDGE_EAST_X, BRIDGE_WEST_X):
        bc = stream_center_z(bx)
        for sign in (-1.0, 1.0):
            az = bc + sign * (BRIDGE_HALF_LEN + 0.6)
            da = math.hypot((x - bx) * 0.72, (z - az) * 0.78)
            ta = 1.0 - smoothstep(2.2, 6.2, da)
            h = h * (1.0 - ta) + 1.52 * ta

    # Carve the meandering autumn brook (slightly narrower & crisper at banks)
    sc = stream_center_z(x)
    d_stream = abs(z - sc)
    if d_stream < 7.2:
        t_carve = 1.0 - smoothstep(1.8, 6.2, d_stream)
        target_bed = -0.68
        h = h * (1.0 - t_carve) + target_bed * t_carve

    # Smooth outer rim hills so player stays inside a picturesque bowl valley
    edge_r = max(abs(x), abs(z))
    if edge_r > 66.0:
        t_rim = smoothstep(66.0, 92.0, edge_r)
        rim_bump = 9.5 + 3.4 * math.sin(x * 0.11 + z * 0.10) + 1.8 * math.cos(x * 0.18 - z * 0.15)
        h += t_rim * t_rim * rim_bump

    return h


def surface_height(x: float, z: float) -> float:
    bh = is_on_bridge(x, z)
    th = terrain_height(x, z)
    if bh > -50.0 and bh > th:
        return bh
    return th
