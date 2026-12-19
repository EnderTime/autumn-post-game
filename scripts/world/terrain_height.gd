class_name TerrainHeight
extends RefCounted

## Strictly synchronized with tools/terrain_math.py!
## Godot coordinates: x = East, z = South, y = Up.

const WORLD_HALF: float = 76.0
const WATER_LEVEL: float = 0.25

const ROAD_TOWN_TO_VALLEY := [
	Vector2(0.0, 39.0),
	Vector2(0.0, 29.0),
	Vector2(4.5, 22.0),
	Vector2(8.5, 16.5),
	Vector2(8.5, 6.5),
	Vector2(12.5, -1.0),
	Vector2(19.5, -9.5),
	Vector2(22.5, -17.0),
	Vector2(25.5, -22.5),
]

const ROAD_VALLEY_TO_FOREST := [
	Vector2(22.5, -17.0),
	Vector2(13.0, -24.5),
	Vector2(2.0, -28.0),
	Vector2(-10.0, -26.0),
	Vector2(-21.0, -22.5),
	Vector2(-28.5, -21.5),
]

const ROAD_FOREST_TO_TOWN := [
	Vector2(-28.5, -21.5),
	Vector2(-24.0, -11.5),
	Vector2(-18.5, -2.5),
	Vector2(-16.0, 3.0),
	Vector2(-16.0, 12.0),
	Vector2(-11.5, 20.5),
	Vector2(-5.5, 26.5),
	Vector2(0.0, 29.0),
]

static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	if edge1 == edge0:
		return 0.0
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func stream_center_z(x: float) -> float:
	return 10.2 + 3.2 * sin(x * 0.07) - 1.2 * cos(x * 0.032)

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
	var ec := stream_center_z(8.5)
	if absf(x - 8.5) <= 2.25 and absf(z - ec) <= 4.5:
		var t := absf(z - ec) / 4.5
		return 1.55 + (1.0 - t * t) * 0.34
	var wc := stream_center_z(-16.0)
	if absf(x + 16.0) <= 2.25 and absf(z - wc) <= 4.5:
		var t := absf(z - wc) / 4.5
		return 1.55 + (1.0 - t * t) * 0.34
	return -100.0

static func terrain_height(x: float, z: float) -> float:
	var h := 1.65
	h += 0.55 * sin(x * 0.055 + 0.4) * cos(z * 0.052 - 0.3)
	h += 0.30 * sin(x * 0.11 - z * 0.09)

	var d_forest := Vector2((x + 31.0) * 0.85, (z + 25.0) * 0.9).length()
	h += 3.55 * (1.0 - _smoothstep(10.0, 34.0, d_forest))

	var d_valley := Vector2((x - 28.0) * 0.85, (z + 18.0) * 0.85).length()
	h += 1.25 * (1.0 - _smoothstep(12.0, 32.0, d_valley))

	if z < -32.0:
		h += 0.16 * (-32.0 - z) + 1.4 * sin(x * 0.08 + 1.0) * _smoothstep(-32.0, -48.0, z)

	var d_town := Vector2(x * 0.9, z - 35.0).length()
	var t_town := 1.0 - _smoothstep(11.0, 22.0, d_town)
	h = lerpf(h, 1.65, t_town)

	var d_vplat := Vector2((x - 28.0) * 0.85, (z + 17.5) * 0.8).length()
	var t_vplat := 1.0 - _smoothstep(10.5, 19.0, d_vplat)
	h = lerpf(h, 2.55, t_vplat)

	var d_fplat := Vector2((x + 31.0) * 0.9, (z + 24.5) * 0.9).length()
	var t_fplat := 1.0 - _smoothstep(7.5, 15.0, d_fplat)
	h = lerpf(h, 4.95, t_fplat)

	var sc := stream_center_z(x)
	var d_stream := absf(z - sc)
	if d_stream < 8.5:
		var t_carve := 1.0 - _smoothstep(1.9, 7.6, d_stream)
		h = lerpf(h, -0.68, t_carve)

	var edge_r := maxf(absf(x), absf(z))
	if edge_r > 52.0:
		var t_rim := _smoothstep(52.0, 74.0, edge_r)
		var rim_bump := 8.5 + 3.2 * sin(x * 0.13 + z * 0.11) + 1.8 * cos(x * 0.21 - z * 0.17)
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
