class_name WorldBuilder
extends Node3D

## Runtime controller for the static editable scene res://scenes/world.tscn.
## Collects NPCs, interactables, colliders, lanterns, lighting & fireflies from
## the scene tree so human developers can freely move/add/delete nodes in Godot!

var colliders: Array[Dictionary] = []
var interactables: Array[Interactable] = []
var lantern_lights: Array[OmniLight3D] = []
var hat_node: Node3D = null
var npc_nodes: Dictionary = {}
var npc_home_yaw: Dictionary = {}
var active_talk_npc: String = ""
var talk_target_pos: Vector3 = Vector3.ZERO

var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var sky_mat: ShaderMaterial
var fireflies: CPUParticles3D

func _ready() -> void:
	_collect_from_scene(self)
	if world_env != null and world_env.environment != null and world_env.environment.sky != null:
		if world_env.environment.sky.sky_material is ShaderMaterial:
			sky_mat = world_env.environment.sky.sky_material as ShaderMaterial
	_enforce_nearest_textures(self)
	_audit_road_clearance()
	GameState.settings_changed.connect(_apply_gamma)
	_apply_gamma()

func _collect_from_scene(node: Node) -> void:
	if node is WorldEnvironment:
		world_env = node as WorldEnvironment
	elif node is DirectionalLight3D and node.name == "SunLight":
		sun_light = node as DirectionalLight3D
	elif node is CPUParticles3D and node.name == "DuskFireflies":
		fireflies = node as CPUParticles3D
	elif node is OmniLight3D and node.get_parent() != null and node.get_parent().name.begins_with("Lantern"):
		lantern_lights.append(node as OmniLight3D)
	elif node is Interactable:
		var inter := node as Interactable
		interactables.append(inter)
		var owner_n := inter.get_parent() as Node3D
		if owner_n != null:
			if inter.interact_id in ["bear", "rabbit", "dog", "squirrel", "fox"]:
				npc_nodes[inter.interact_id] = owner_n
				npc_home_yaw[inter.interact_id] = owner_n.rotation.y
			elif inter.interact_id == "straw_hat":
				hat_node = owner_n
			# Ensure Label3D overhead marker exists at runtime
			if inter.marker_label == null:
				inter.ensure_marker_label()

	# Gather circle colliders from metadata set on static scene instances
	if node is Node3D and node.has_meta("col_radius"):
		var r := float(node.get_meta("col_radius"))
		if r > 0.0:
			var wp := (node as Node3D).global_position
			colliders.append({"pos": Vector2(wp.x, wp.z), "r": r, "name": node.name})

	for c in node.get_children():
		_collect_from_scene(c)

func _apply_gamma() -> void:
	if world_env != null and world_env.environment != null:
		world_env.environment.adjustment_enabled = true
		world_env.environment.adjustment_brightness = GameState.gamma_brightness

func get_npc_node(id: String) -> Node3D:
	return npc_nodes.get(id, null)

func set_npc_talk_target(npc_id: String, world_pos: Vector3) -> void:
	active_talk_npc = npc_id
	talk_target_pos = world_pos

func clear_npc_talk_target() -> void:
	active_talk_npc = ""

func _enforce_nearest_textures(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var sm := mat as StandardMaterial3D
					if sm.texture_filter != BaseMaterial3D.TEXTURE_FILTER_NEAREST:
						var dup := sm.duplicate() as StandardMaterial3D
						dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
						mi.set_surface_override_material(s, dup)
	for c in node.get_children():
		_enforce_nearest_textures(c)

func _audit_road_clearance() -> void:
	var blockers := 0
	var tree_count := 0
	for col in colliders:
		var nm: String = str(col.get("name", ""))
		if nm.begins_with("Tree"):
			tree_count += 1
		if nm.begins_with("PostOffice") or nm.begins_with("Bakery") or nm.begins_with("Cottage") or nm.begins_with("Cabin") \
		or nm.begins_with("Bear") or nm.begins_with("Rabbit") or nm.begins_with("Dog") or nm.begins_with("Squirrel") \
		or nm.begins_with("Fox") or nm.begins_with("Mailbox"):
			continue
		var p: Vector2 = col["pos"]
		var rd := TerrainHeight.road_distance(p.x, p.y)
		var on_b := TerrainHeight.is_on_bridge(p.x, p.y) > -50.0
		if rd < 3.4 or on_b:
			blockers += 1
			print("ROAD_BLOCKER: %s at (%.1f, %.1f) rd=%.2f bridge=%s" % [nm, p.x, p.y, rd, str(on_b)])
	print("ROAD_CLEARANCE_AUDIT: %d blockers (%d trees checked)" % [blockers, tree_count])

func _process(delta: float) -> void:
	GameState.time_progress = lerpf(GameState.time_progress, GameState.target_time_progress, delta * 0.55)
	var t := GameState.time_progress

	var top_c: Color
	var mid_c: Color
	var hor_c: Color
	var sun_c: Color
	var sun_e: float
	var sun_pitch: float
	var amb_e: float
	var fog_c: Color

	if t < 0.4:
		var k := t / 0.4
		top_c = Color(0.42, 0.64, 0.84).lerp(Color(0.30, 0.58, 0.86), k)
		mid_c = Color(0.86, 0.78, 0.66).lerp(Color(0.74, 0.84, 0.88), k)
		hor_c = Color(0.98, 0.80, 0.56).lerp(Color(0.96, 0.88, 0.72), k)
		sun_c = Color(1.0, 0.84, 0.60).lerp(Color(1.0, 0.92, 0.78), k)
		sun_e = lerpf(1.22, 1.42, k)
		sun_pitch = lerpf(-32.0, -48.0, k)
		amb_e = lerpf(0.56, 0.64, k)
		fog_c = Color(0.94, 0.80, 0.62).lerp(Color(0.90, 0.84, 0.72), k)
	elif t < 0.75:
		var k := (t - 0.4) / 0.35
		top_c = Color(0.30, 0.58, 0.86).lerp(Color(0.44, 0.46, 0.72), k)
		mid_c = Color(0.74, 0.84, 0.88).lerp(Color(0.92, 0.66, 0.54), k)
		hor_c = Color(0.96, 0.88, 0.72).lerp(Color(1.0, 0.66, 0.38), k)
		sun_c = Color(1.0, 0.92, 0.78).lerp(Color(1.0, 0.68, 0.36), k)
		sun_e = lerpf(1.42, 1.32, k)
		sun_pitch = lerpf(-48.0, -24.0, k)
		amb_e = lerpf(0.64, 0.54, k)
		fog_c = Color(0.90, 0.84, 0.72).lerp(Color(0.95, 0.68, 0.48), k)
	else:
		var k := (t - 0.75) / 0.25
		top_c = Color(0.44, 0.46, 0.72).lerp(Color(0.18, 0.22, 0.42), k)
		mid_c = Color(0.92, 0.66, 0.54).lerp(Color(0.46, 0.34, 0.50), k)
		hor_c = Color(1.0, 0.66, 0.38).lerp(Color(0.88, 0.48, 0.34), k)
		sun_c = Color(1.0, 0.68, 0.36).lerp(Color(0.96, 0.54, 0.38), k)
		sun_e = lerpf(1.32, 0.72, k)
		sun_pitch = lerpf(-24.0, -14.0, k)
		amb_e = lerpf(0.54, 0.42, k)
		fog_c = Color(0.95, 0.68, 0.48).lerp(Color(0.42, 0.32, 0.42), k)

	if sky_mat != null:
		sky_mat.set_shader_parameter("top_color", top_c)
		sky_mat.set_shader_parameter("mid_color", mid_c)
		sky_mat.set_shader_parameter("horizon_color", hor_c)
	if sun_light != null:
		sun_light.light_color = sun_c
		sun_light.light_energy = sun_e
		sun_light.rotation_degrees = Vector3(sun_pitch, lerpf(32.0, -48.0, t), 0.0)
	if world_env != null and world_env.environment != null:
		world_env.environment.ambient_light_energy = amb_e
		world_env.environment.fog_light_color = fog_c

	var lantern_e := lerpf(0.45, 3.6, clampf((t - 0.5) / 0.45, 0.0, 1.0))
	for l in lantern_lights:
		l.light_energy = lantern_e
	if fireflies != null:
		fireflies.emitting = t > 0.62

	if hat_node != null:
		hat_node.visible = not GameState.found_straw_hat

	var bob := Time.get_ticks_msec() * 0.003
	var idx := 0
	for key in npc_nodes.keys():
		var n: Node3D = npc_nodes[key]
		var gy := TerrainHeight.terrain_height(n.position.x, n.position.z)
		n.position.y = gy + maxf(0.0, sin(bob + idx * 1.3)) * 0.045
		var target_yaw: float = npc_home_yaw.get(key, n.rotation.y)
		if active_talk_npc == key:
			var dx := talk_target_pos.x - n.position.x
			var dz := talk_target_pos.z - n.position.z
			if absf(dx) + absf(dz) > 0.05:
				target_yaw = atan2(-dx, -dz)
		n.rotation.y = lerp_angle(n.rotation.y, target_yaw, 6.5 * delta)
		idx += 1
