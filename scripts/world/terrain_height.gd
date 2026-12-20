class_name TerrainHeight
extends RefCounted

## Strictly synchronized with tools/terrain_math.py!
## Godot coordinates: x = East, z = South, y = Up.

const WORLD_HALF: float = 96.0
const WATER_LEVEL: float = 0.25

const BRIDGE_EAST_X: float = 8.5
const BRIDGE_WEST_X: float = -16.0
const BRIDGE_HALF_LEN: float = 6.8
const BRIDGE_HALF_WID: float = 2.35
const BRIDGE_DECK_BASE: float = 1.48
const BRIDGE_ARCH_H: float = 0.52

const ROAD_TOWN_TO_VALLEY := [
	Vector2(0.0, 39.0),
	Vector2(0.0, 29.0),
	Vector2(4.5, 22.0),
	Vector2(8.5, 18.0),
	Vector2(8.5, 3.5),
	Vector2(12.5, -2.5),
	Vector2(19.5, -9.5),
	Vector2(22.5, -17.0),
	Vector2(25.5, -22.5),
]

const ROAD_VALLEY_TO_FOREST := [
	Vector2(22.5, -17.0),
	Vector2(12.0, -24.5),
	Vector2(0.0, -28.0),
	Vector2(-14.0, -27.5),
	Vector2(-26.0, -24.5),
	Vector2(-35.0, -29.0),
	Vector2(-42.5, -34.0),
]

const ROAD_FOREST_TO_TOWN := [
	Vector2(-42.5, -34.0),
	Vector2(-37.0, -25.0),
	Vector2(-28.0, -16.5),
	Vector2(-21.0, -7.5),
	Vector2(-16.0, 2.0),
	Vector2(-16.0, 15.5),
	Vector2(-11.5, 22.0),
	Vector2(-5.5, 26.5),
	Vector2(0.0, 29.0),
]

static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	if edge1 == edge0:
		return 0.0
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func stream_center_z(x: float) -> float:
	return 10.2 + 3.0 * sin(x * 0.065) - 1.1 * cos(x * 0.030)

static func _dist_to_segment(px: float, pz: float, a: Vector2, b: Vector2) -> float:
	var vx := b.x - a.x
	var vz := b.y - a.y
	var wx := px - a.x
	var wz := pz - a.y
	var c1 := vx * wx + vz * wz
	if c1 <= 0.0:
		return Vector2(px, pz).distance_to(a)
	var c2 := vx * vx + vz * vz
	if c2 <= c1:
		return Vector2(px, pz).distance_to(b)
	var t := c1 / c2
	return Vector2(px, pz).distance_to(Vector2(a.x + t * vx, a.y + t * vz))

static func road_distance(x: float, z: float) -> float:
	var best := 999.0
	for poly in [ROAD_TOWN_TO_VALLEY, ROAD_VALLEY_TO_FOREST, ROAD_FOREST_TO_TOWN]:
		for i in range(poly.size() - 1):
			var d := _dist_to_segment(x, z, poly[i], poly[i + 1])
			if d < best:
				best = d
	return best

static func is_on_bridge(x: float, z: float) -> float:
	for bx in [BRIDGE_EAST_X, BRIDGE_WEST_X]:
		var bc := stream_center_z(bx)
		var dz := absf(z - bc)
		if absf(x - bx) <= BRIDGE_HALF_WID and dz <= BRIDGE_HALF_LEN:
			var t := dz / BRIDGE_HALF_LEN
			return BRIDGE_DECK_BASE + (1.0 - t * t) * BRIDGE_ARCH_H
	return -100.0

static func terrain_height(x: float, z: float) -> float:
	var h := 1.60
	h += 0.52 * sin(x * 0.05 + 0.4) * cos(z * 0.048 - 0.3)
	h += 0.28 * sin(x * 0.10 - z * 0.085)

	var d_valley := Vector2((x - 28.0) * 0.85, (z + 18.0) * 0.85).length()
	h += 1.25 * (1.0 - _smoothstep(12.0, 32.0, d_valley))

	# Scenic Climbable Ridge Hill between the bridges/valley and the Hunter's Cabin!
	var d_hill1 := Vector2((x + 27.5) * 0.92, (z + 17.5) * 0.98).length()
	h += 4.35 * (1.0 - _smoothstep(2.5, 16.5, d_hill1))
	var d_hill2 := Vector2((x + 24.5) * 0.88, (z + 25.0) * 1.05).length()
	h += 3.85 * (1.0 - _smoothstep(2.0, 15.0, d_hill2))

	# Deep Misty Pine Hollow further NW
	var d_forest := Vector2((x + 45.0) * 0.88, (z + 37.0) * 0.88).length()
	h += 2.85 * (1.0 - _smoothstep(12.0, 36.0, d_forest))

	if z < -46.0:
		h += 0.17 * (-46.0 - z) + 1.5 * sin(x * 0.07 + 1.0) * _smoothstep(-46.0, -64.0, z)

	var d_town := Vector2(x * 0.9, z - 35.0).length()
	var t_town := 1.0 - _smoothstep(11.0, 22.0, d_town)
	h = lerpf(h, 1.60, t_town)

	var d_vplat := Vector2((x - 28.0) * 0.85, (z + 17.5) * 0.8).length()
	var t_vplat := 1.0 - _smoothstep(10.5, 19.0, d_vplat)
	h = lerpf(h, 2.55, t_vplat)

	var d_fplat := Vector2((x + 45.5) * 0.9, (z + 37.5) * 0.9).length()
	var t_fplat := 1.0 - _smoothstep(8.5, 16.0, d_fplat)
	h = lerpf(h, 3.95, t_fplat)

	# Bridge approach pads matching stone abutments cleanly
	for bx in [BRIDGE_EAST_X, BRIDGE_WEST_X]:
		var bc := stream_center_z(bx)
		for sign_v in [-1.0, 1.0]:
			var az: float = bc + sign_v * (BRIDGE_HALF_LEN + 0.6)
			var da := Vector2((x - bx) * 0.72, (z - az) * 0.78).length()
			var ta := 1.0 - _smoothstep(2.2, 6.2, da)
			h = lerpf(h, 1.52, ta)

	var sc := stream_center_z(x)
	var d_stream := absf(z - sc)
	if d_stream < 7.2:
		var t_carve := 1.0 - _smoothstep(1.8, 6.2, d_stream)
		h = lerpf(h, -0.68, t_carve)

	var edge_r := maxf(absf(x), absf(z))
	if edge_r > 66.0:
		var t_rim := _smoothstep(66.0, 92.0, edge_r)
		var rim_bump := 9.5 + 3.4 * sin(x * 0.11 + z * 0.10) + 1.8 * cos(x * 0.18 - z * 0.15)
		h += t_rim * t_rim * rim_bump

	return h

static func surface_height(x: float, z: float) -> float:
	var bh := is_on_bridge(x, z)
	var th := terrain_height(x, z)
	if bh > -50.0 and bh > th:
		return bh
	return th

static func surface_normal(x: float, z: float) -> Vector3:
	var e := 0.55
	var hl := surface_height(x - e, z)
	var hr := surface_height(x + e, z)
	var hd := surface_height(x, z - e)
	var hu := surface_height(x, z + e)
	return Vector3(hl - hr, 2.0 * e, hd - hu).normalized()

static func is_in_stream_water(x: float, z: float) -> bool:
	if is_on_bridge(x, z) > -50.0:
		return false
	return terrain_height(x, z) < WATER_LEVEL - 0.15
