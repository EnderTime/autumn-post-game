class_name MapCanvas
extends Control

var player_pos: Vector3 = Vector3.ZERO
var player_yaw: float = 0.0
var ui_font: Font

func _world_to_map(wx: float, wz: float) -> Vector2:
	var half := 58.0
	var pad := 26.0
	var w := size.x - pad * 2.0
	var h := size.y - pad * 2.0
	var u := clampf((wx + half) / (half * 2.0), 0.0, 1.0)
	var v := clampf((wz + half) / (half * 2.0), 0.0, 1.0)
	return Vector2(pad + u * w, pad + v * h)

func _draw() -> void:
	# Soft hand-painted parchment background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.92, 0.87, 0.72), true)
	draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), Color(0.68, 0.56, 0.40, 0.35), false, 2.0)

	# Zone tint blobs
	var p_town := _world_to_map(0.0, 36.0)
	var p_val := _world_to_map(26.0, -16.0)
	var p_for := _world_to_map(-28.0, -22.0)
	draw_circle(p_town, 56.0, Color(0.84, 0.62, 0.44, 0.25))
	draw_circle(p_val, 68.0, Color(0.92, 0.78, 0.32, 0.28))
	draw_circle(p_for, 66.0, Color(0.42, 0.58, 0.40, 0.28))

	# Autumn brook ribbon
	var stream_pts := PackedVector2Array()
	for i in range(41):
		var x := lerpf(-58.0, 58.0, float(i) / 40.0)
		var z := TerrainHeight.stream_center_z(x)
		stream_pts.append(_world_to_map(x, z))
	draw_polyline(stream_pts, Color(0.36, 0.66, 0.70), 14.0, true)
	draw_polyline(stream_pts, Color(0.58, 0.82, 0.84, 0.7), 6.0, true)

	# Winding dirt roads
	for poly in [TerrainHeight.ROAD_TOWN_TO_VALLEY, TerrainHeight.ROAD_VALLEY_TO_FOREST, TerrainHeight.ROAD_FOREST_TO_TOWN]:
		var pts := PackedVector2Array()
		for p in poly:
			pts.append(_world_to_map(p.x, p.y))
		draw_polyline(pts, Color(0.58, 0.42, 0.28, 0.65), 11.0, true)
		draw_polyline(pts, Color(0.84, 0.70, 0.50), 7.0, true)

	# Wooden bridges
	for bx in [8.5, -16.0]:
		var bp := _world_to_map(bx, TerrainHeight.stream_center_z(bx))
		draw_rect(Rect2(bp - Vector2(8, 12), Vector2(16, 24)), Color(0.46, 0.30, 0.18), true)
		draw_rect(Rect2(bp - Vector2(6, 10), Vector2(12, 20)), Color(0.72, 0.52, 0.34), true)

	# Landmark labels
	if ui_font != null:
		draw_string(ui_font, p_town + Vector2(-28, 42), "红叶镇", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.34, 0.20, 0.12))
		draw_string(ui_font, p_val + Vector2(-24, -46), "金穗谷", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.34, 0.20, 0.12))
		draw_string(ui_font, p_for + Vector2(-26, -42), "雾松林", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.20, 0.30, 0.18))
		draw_string(ui_font, _world_to_map(0.0, 10.5) + Vector2(-20, 22), "秋溪", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.20, 0.42, 0.48))

	# NPC / Quest pins
	var pins := [
		[GameState.POS_POST_OFFICE, "邮局", Color(0.82, 0.26, 0.22), Vector2(12, 5)],
		[GameState.POS_BAKERY, "面包房", Color(0.36, 0.58, 0.54), Vector2(-52, 5)],
		[GameState.POS_DOG, "阿木", Color(0.88, 0.56, 0.20), Vector2(12, 5)],
		[GameState.POS_SQUIRREL, "松鼠奶奶", Color(0.68, 0.40, 0.52), Vector2(12, 5)],
		[GameState.POS_FOX, "猎户阿松", Color(0.76, 0.30, 0.16), Vector2(12, 5)],
	]
	if GameState.dog_hat_requested and not GameState.found_straw_hat:
		pins.append([GameState.POS_HAT, "草帽", Color(0.95, 0.78, 0.18), Vector2(12, 5)])

	for pin in pins:
		var mp := _world_to_map(pin[0].x, pin[0].z)
		draw_circle(mp, 7.0, Color(0.26, 0.16, 0.10))
		draw_circle(mp, 5.2, pin[2])
		if ui_font != null:
			draw_string(ui_font, mp + pin[3], pin[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.26, 0.16, 0.10))

	# Active objective pulsing ring
	var target_pos := GameState.get_primary_target_pos()
	if target_pos != Vector3.ZERO:
		var tp := _world_to_map(target_pos.x, target_pos.z)
		var pulse := 11.0 + sin(Time.get_ticks_msec() * 0.008) * 4.0
		draw_arc(tp, pulse, 0.0, TAU, 24, Color(0.88, 0.26, 0.18, 0.9), 2.8, true)

	# Player black cat arrow!
	var pp := _world_to_map(player_pos.x, player_pos.z)
	var fwd := Vector2(-sin(player_yaw), -cos(player_yaw)).normalized()
	var right := Vector2(-fwd.y, fwd.x)
	var tri := PackedVector2Array([
		pp + fwd * 11.0,
		pp - fwd * 7.0 + right * 7.0,
		pp - fwd * 3.0,
		pp - fwd * 7.0 - right * 7.0,
	])
	draw_colored_polygon(tri, Color(0.10, 0.10, 0.14))
	draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[3], tri[0]]), Color(0.96, 0.80, 0.34), 1.8, true)
