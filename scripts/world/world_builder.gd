class_name WorldBuilder
extends Node3D

var models: Dictionary = {}
var colliders: Array[Dictionary] = []
var interactables: Array[Interactable] = []
var lantern_lights: Array[OmniLight3D] = []
var hat_node: Node3D = null
var npc_nodes: Dictionary = {}

# Dynamic time-of-day lighting nodes
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var sky_mat: ShaderMaterial
var fireflies: CPUParticles3D

func _ready() -> void:
	_load_models()
	_setup_environment()
	_place_terrain_and_water()
	_place_landmarks_and_npcs()
	_place_trees_and_nature()
	_setup_autumn_particles()

func _load_models() -> void:
	var list := [
		"terrain", "bridge_wood",
		"post_office", "bakery", "cottage_honey", "cottage_slate", "cabin_hunter",
		"npc_bear", "npc_rabbit", "npc_dog", "npc_squirrel", "npc_fox",
		"tree_maple_red", "tree_maple_orange", "tree_ginkgo", "tree_pine",
		"rock_a", "rock_b", "pumpkin", "mailbox_red", "signpost", "lantern_post",
		"bench_wood", "fence_wood", "straw_hat", "mushroom_cluster", "bush_autumn",
	]
	for key in list:
		var path := "res://assets/models/%s.glb" % key
		if ResourceLoader.exists(path):
			models[key] = load(path)

func _spawn(key: String, gx: float, gz: float, yaw_deg: float = 0.0, scale_val: float = 1.0, col_r: float = 0.0, y_override: float = -999.0) -> Node3D:
	if not models.has(key):
		return null
	var inst: Node3D = (models[key] as PackedScene).instantiate()
	var gy := TerrainHeight.terrain_height(gx, gz) if y_override < -500.0 else y_override
	inst.position = Vector3(gx, gy, gz)
	inst.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	inst.scale = Vector3.ONE * scale_val
	add_child(inst)
	_enforce_nearest_textures(inst)
	if col_r > 0.0:
		colliders.append({"pos": Vector2(gx, gz), "r": col_r})
	return inst

func _enforce_nearest_textures(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var sm := mat.duplicate() as StandardMaterial3D
					sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					mi.set_surface_override_material(s, sm)
	for c in node.get_children():
		_enforce_nearest_textures(c)

func _setup_environment() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky_gradient.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_light_color = Color(0.95, 0.84, 0.68)
	env.fog_density = 0.0036
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.light_color = Color(1.0, 0.88, 0.68)
	sun_light.light_energy = 1.25
	sun_light.shadow_enabled = true
	sun_light.rotation_degrees = Vector3(-36.0, 38.0, 0.0)
	add_child(sun_light)

func _place_terrain_and_water() -> void:
	# Main autumn terrain mesh
	_spawn("terrain", 0.0, 0.0, 0.0, 1.0, 0.0, 0.0)

	# Sparkling pixel-styled autumn brook ribbon following stream_center_z(x)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 64
	var half_w := 6.8
	for i in range(segs):
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var x0 := lerpf(-76.0, 76.0, t0)
		var x1 := lerpf(-76.0, 76.0, t1)
		var z0 := TerrainHeight.stream_center_z(x0)
		var z1 := TerrainHeight.stream_center_z(x1)
		var y := TerrainHeight.WATER_LEVEL
		var p00 := Vector3(x0, y, z0 - half_w)
		var p01 := Vector3(x0, y, z0 + half_w)
		var p10 := Vector3(x1, y, z1 - half_w)
		var p11 := Vector3(x1, y, z1 + half_w)
		st.set_uv(Vector2(t0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(p00)
		st.set_uv(Vector2(t1, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(p10)
		st.set_uv(Vector2(t1, 1.0)); st.set_normal(Vector3.UP); st.add_vertex(p11)
		st.set_uv(Vector2(t0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(p00)
		st.set_uv(Vector2(t1, 1.0)); st.set_normal(Vector3.UP); st.add_vertex(p11)
		st.set_uv(Vector2(t0, 1.0)); st.set_normal(Vector3.UP); st.add_vertex(p01)
	var wmesh := st.commit()
	var water_mi := MeshInstance3D.new()
	water_mi.mesh = wmesh
	var wmat := ShaderMaterial.new()
	wmat.shader = load("res://shaders/autumn_water.gdshader")
	water_mi.material_override = wmat
	add_child(water_mi)

	# East & West wooden arched bridges spanning the brook (tucked cleanly into banks!)
	_spawn("bridge_wood", 8.5, TerrainHeight.stream_center_z(8.5), 0.0, 1.0, 0.0, 1.32)
	_spawn("bridge_wood", -16.0, TerrainHeight.stream_center_z(-16.0), 0.0, 1.0, 0.0, 1.32)

func _add_interactable(node: Node3D, id: String, dname: String, verb: String, radius: float = 3.9, y_off: float = 2.05) -> Interactable:
	var inter := Interactable.new()
	inter.position = Vector3.ZERO
	node.add_child(inter)
	inter.setup(id, dname, verb, radius, y_off)
	interactables.append(inter)
	return inter

func _add_lantern(gx: float, gz: float, yaw_deg: float) -> void:
	_spawn("lantern_post", gx, gz, yaw_deg, 1.0, 0.35)
	var l := OmniLight3D.new()
	l.position = Vector3(gx, TerrainHeight.terrain_height(gx, gz) + 2.55, gz)
	l.light_color = Color(1.0, 0.78, 0.42)
	l.light_energy = 0.6
	l.omni_range = 11.5
	add_child(l)
	lantern_lights.append(l)

func _add_chimney_smoke(pos: Vector3) -> void:
	var cp := CPUParticles3D.new()
	cp.position = pos
	cp.amount = 14
	cp.lifetime = 3.6
	cp.direction = Vector3(0.35, 1.0, -0.25)
	cp.spread = 16.0
	cp.initial_velocity_min = 0.75
	cp.initial_velocity_max = 1.25
	cp.gravity = Vector3(0.18, 0.15, 0.0)
	var bm := SphereMesh.new()
	bm.radius = 0.28
	bm.height = 0.56
	bm.radial_segments = 6
	bm.rings = 4
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.95, 0.92, 0.88, 0.65)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.roughness = 1.0
	bm.material = bmat
	cp.mesh = bm
	cp.scale_amount_min = 0.65
	cp.scale_amount_max = 1.65
	add_child(cp)

func _place_landmarks_and_npcs() -> void:
	# === 1. 红叶镇 (Maple Town) ===
	_spawn("post_office", 0.0, 44.0, 0.0, 1.0, 3.6) # front door faces -Z (North)
	_add_chimney_smoke(Vector3(2.0, 1.65 + 6.9, 45.0))
	var bear := _spawn("npc_bear", 0.0, 38.5, 180.0, 1.05, 0.55)
	_add_interactable(bear, "bear", "熊馆长", "交谈", 4.3, 2.2)
	npc_nodes["bear"] = bear

	var mb := _spawn("mailbox_red", 4.6, 39.2, 180.0, 1.05, 0.45)
	_add_interactable(mb, "mailbox", "红色邮箱", "寄信", 3.6, 2.45)

	_spawn("bakery", -12.5, 36.2, -98.0, 1.0, 3.1)
	_add_chimney_smoke(Vector3(-12.5, 1.65 + 6.6, 36.2))
	var rabbit := _spawn("npc_rabbit", -8.8, 33.8, -110.0, 1.0, 0.5)
	_add_interactable(rabbit, "rabbit", "兔婶婶", "交谈", 4.0, 2.15)
	npc_nodes["rabbit"] = rabbit

	_add_lantern(-4.8, 38.0, -90.0)
	_add_lantern(5.2, 29.0, 180.0)
	_spawn("signpost", 3.8, 25.0, -18.0, 1.05, 0.35)
	_spawn("bench_wood", 6.8, 34.5, 90.0, 1.0, 0.9)
	_spawn("pumpkin", -5.2, 40.5, 22.0, 0.95, 0.45)
	_spawn("pumpkin", -6.0, 41.2, 65.0, 0.72, 0.35)

	# === 2. 金穗谷 (Golden Valley Village) ===
	_spawn("cottage_honey", 32.5, -10.5, 86.0, 1.0, 2.8)
	_add_chimney_smoke(Vector3(32.5, 2.55 + 6.3, -10.5))
	var dog := _spawn("npc_dog", 21.5, -11.5, 92.0, 1.0, 0.55)
	_add_interactable(dog, "dog", "柴犬阿木", "交谈", 4.2, 2.0)
	npc_nodes["dog"] = dog

	# Pumpkin patch & rustic fence beside Shiba's cottage
	_spawn("pumpkin", 24.5, -5.2, 15.0, 1.1, 0.45)
	_spawn("pumpkin", 26.2, -4.4, 52.0, 0.9, 0.4)
	_spawn("pumpkin", 25.5, -6.5, 110.0, 0.78, 0.35)
	_spawn("fence_wood", 28.0, -3.5, 0.0, 1.0, 0.8)
	_spawn("fence_wood", 31.0, -3.5, 0.0, 1.0, 0.8)

	# Shiba's Lost Straw Hat near north bank of East wooden bridge!
	hat_node = _spawn("straw_hat", 13.8, 5.2, 28.0, 1.15, 0.0)
	_add_interactable(hat_node, "straw_hat", "金黄草帽", "拾起", 3.6, 1.2)

	# Squirrel Grandma's cozy slate-roof cottage
	_spawn("cottage_slate", 29.5, -27.5, 150.0, 1.0, 2.8)
	_add_chimney_smoke(Vector3(29.5, 2.55 + 6.3, -27.5))
	var sq := _spawn("npc_squirrel", 25.2, -22.8, 165.0, 1.0, 0.5)
	_add_interactable(sq, "squirrel", "松鼠奶奶", "交谈", 4.2, 1.85)
	npc_nodes["squirrel"] = sq

	_add_lantern(18.5, -14.0, 120.0)
	_add_lantern(24.0, -20.5, 145.0)
	_spawn("bench_wood", 21.8, -24.5, 18.0, 1.0, 0.85)

	# === 3. 雾松林 (Misty Pine Forest) ===
	_spawn("cabin_hunter", -34.2, -26.8, -135.0, 1.05, 3.3)
	_add_chimney_smoke(Vector3(-34.2, 4.95 + 6.8, -26.8))
	var fox := _spawn("npc_fox", -28.5, -21.5, -138.0, 1.02, 0.55)
	_add_interactable(fox, "fox", "猎户阿松", "交谈", 4.3, 2.05)
	npc_nodes["fox"] = fox

	_add_lantern(-26.5, -24.0, -130.0)
	_add_lantern(-16.0, 0.2, 180.0)
	# Scenic overlook bench facing the autumn valley!
	_spawn("bench_wood", -12.5, -3.5, -42.0, 1.0, 0.85)
	_spawn("mushroom_cluster", -24.2, -18.5, 40.0, 1.15, 0.0)
	_spawn("mushroom_cluster", -31.0, -17.0, 130.0, 0.95, 0.0)
	_spawn("mushroom_cluster", -20.8, -12.2, 85.0, 1.0, 0.0)

func _place_trees_and_nature() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261219

	# Hand-picked hero trees framing towns & vistas
	var hero_trees := [
		["tree_maple_red", -8.5, 45.5, 1.18],
		["tree_ginkgo", 8.8, 42.5, 1.25],
		["tree_maple_orange", 11.5, 31.0, 1.1],
		["tree_ginkgo", 35.5, -24.5, 1.22],
		["tree_maple_red", 18.0, -25.0, 1.15],
		["tree_maple_orange", 14.5, -1.5, 0.95],
		["tree_pine", -38.5, -20.0, 1.28],
		["tree_pine", -34.0, -34.5, 1.35],
		["tree_maple_red", -22.0, -28.0, 1.12],
		["tree_ginkgo", -9.0, 24.5, 1.05],
	]
	for t in hero_trees:
		_spawn(t[0], t[1], t[2], rng.randf_range(0, 360), t[3], 0.55)

	# Keep-clear landmark zones
	var clear_spots := [
		Vector3(0.0, 0.0, 36.0),
		Vector3(-11.0, 0.0, 35.0),
		Vector3(27.0, 0.0, -14.0),
		Vector3(27.0, 0.0, -25.0),
		Vector3(-31.0, 0.0, -24.0),
		Vector3(8.5, 0.0, 11.0),
		Vector3(-16.0, 0.0, 9.0),
		Vector3(13.8, 0.0, 5.2),
		Vector3(-12.5, 0.0, -3.5),
	]

	# Procedural cozy forest & valley rim scattering
	var placed := 0
	var attempts := 0
	while placed < 155 and attempts < 900:
		attempts += 1
		var gx := rng.randf_range(-62.0, 62.0)
		var gz := rng.randf_range(-56.0, 58.0)

		# Stay off roads, stream & village clearings
		if TerrainHeight.road_distance(gx, gz) < 4.5:
			continue
		if absf(gz - TerrainHeight.stream_center_z(gx)) < 6.5:
			continue
		var too_close := false
		for cs in clear_spots:
			if Vector2(gx - cs.x, gz - cs.z).length() < 9.5:
				too_close = true
				break
		if too_close:
			continue

		# Pick tree species by zone for distinct cozy atmosphere!
		var key := "tree_maple_orange"
		var r := rng.randf()
		if gx < -10.0 and gz < 5.0:
			# Misty Pine Forest: mostly pines & deep red maples
			if r < 0.62:
				key = "tree_pine"
			elif r < 0.88:
				key = "tree_maple_red"
			else:
				key = "tree_maple_orange"
		elif gx > 10.0 and gz < 5.0:
			# Golden Valley: golden ginkgos & warm orange maples
			if r < 0.48:
				key = "tree_ginkgo"
			elif r < 0.82:
				key = "tree_maple_orange"
			else:
				key = "tree_maple_red"
		else:
			if r < 0.34:
				key = "tree_maple_red"
			elif r < 0.66:
				key = "tree_maple_orange"
			elif r < 0.86:
				key = "tree_ginkgo"
			else:
				key = "tree_pine"

		var sc := rng.randf_range(0.85, 1.38)
		_spawn(key, gx, gz, rng.randf_range(0, 360), sc, 0.55)
		placed += 1

	# Scatter cozy autumn bushes & mossy boulders
	for i in range(42):
		var gx := rng.randf_range(-52.0, 52.0)
		var gz := rng.randf_range(-44.0, 48.0)
		if TerrainHeight.road_distance(gx, gz) < 3.4:
			continue
		if absf(gz - TerrainHeight.stream_center_z(gx)) < 4.0 and i % 3 != 0:
			continue
		var too_c := false
		for cs in clear_spots:
			if Vector2(gx - cs.x, gz - cs.z).length() < 6.0:
				too_c = true
				break
		if too_c:
			continue
		var kind := "bush_autumn" if i % 3 != 0 else ("rock_a" if i % 2 == 0 else "rock_b")
		var rad := 0.55 if kind != "bush_autumn" else 0.0
		_spawn(kind, gx, gz, rng.randf_range(0, 360), rng.randf_range(0.75, 1.25), rad)

	# Extra picturesque rocks along the brook bank
	for bx in [-28.0, -22.0, -8.0, -2.0, 2.8, 17.5, 24.0, 34.0]:
		var bz := TerrainHeight.stream_center_z(bx) + (4.2 if int(bx) % 2 == 0 else -4.1)
		_spawn("rock_b" if int(bx) % 2 == 0 else "rock_a", bx, bz, rng.randf_range(0, 360), rng.randf_range(0.75, 1.15), 0.55)

func _setup_autumn_particles() -> void:
	# Gentle falling maple & ginkgo leaves drifting across the sky!
	for cfg in [
		[Color(0.88, 0.30, 0.18), 75],
		[Color(0.95, 0.62, 0.18), 75],
		[Color(0.98, 0.80, 0.24), 55],
	]:
		var lp := CPUParticles3D.new()
		lp.position = Vector3(0.0, 16.0, 0.0)
		lp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		lp.emission_box_extents = Vector3(48.0, 4.0, 48.0)
		lp.amount = cfg[1]
		lp.lifetime = 8.5
		lp.preprocess = 6.0
		lp.direction = Vector3(0.55, -1.0, 0.25)
		lp.spread = 30.0
		lp.initial_velocity_min = 1.1
		lp.initial_velocity_max = 2.0
		lp.gravity = Vector3(0.28, -0.45, 0.12)
		lp.angular_velocity_min = -1.8
		lp.angular_velocity_max = 1.8
		var bm := BoxMesh.new()
		bm.size = Vector3(0.19, 0.035, 0.14)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = cfg[0]
		bmat.roughness = 0.9
		bm.material = bmat
		lp.mesh = bm
		add_child(lp)

	# Cozy twilight fireflies (fade in during dusk!)
	fireflies = CPUParticles3D.new()
	fireflies.position = Vector3(0.0, 3.8, 0.0)
	fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fireflies.emission_box_extents = Vector3(44.0, 2.2, 44.0)
	fireflies.amount = 48
	fireflies.lifetime = 4.5
	fireflies.emitting = false
	fireflies.direction = Vector3(0.0, 0.3, 0.0)
	fireflies.spread = 180.0
	fireflies.initial_velocity_min = 0.2
	fireflies.initial_velocity_max = 0.65
	fireflies.gravity = Vector3.ZERO
	var fm := SphereMesh.new()
	fm.radius = 0.08
	fm.height = 0.16
	fm.radial_segments = 5
	fm.rings = 3
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.92, 0.45)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.88, 0.35)
	fmat.emission_energy_multiplier = 3.2
	fm.material = fmat
	fireflies.mesh = fm
	add_child(fireflies)

func _process(delta: float) -> void:
	# Smoothly advance autumn day lighting toward target_time_progress
	GameState.time_progress = lerpf(GameState.time_progress, GameState.target_time_progress, delta * 0.55)
	var t := GameState.time_progress

	# Keyframes: Morning -> Noon -> Afternoon Gold -> Cozy Twilight Dusk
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
		sun_e = lerpf(1.45, 0.72, k)
		sun_pitch = lerpf(-24.0, -14.0, k)
		amb_e = lerpf(0.58, 0.42, k)
		fog_c = Color(0.95, 0.68, 0.48).lerp(Color(0.42, 0.32, 0.42), k)

	sky_mat.set_shader_parameter("top_color", top_c)
	sky_mat.set_shader_parameter("mid_color", mid_c)
	sky_mat.set_shader_parameter("horizon_color", hor_c)
	sun_light.light_color = sun_c
	sun_light.light_energy = sun_e
	sun_light.rotation_degrees = Vector3(sun_pitch, lerpf(32.0, -48.0, t), 0.0)
	world_env.environment.ambient_light_energy = amb_e
	world_env.environment.fog_light_color = fog_c

	# Warm up glowing town/village lanterns & wake fireflies in late afternoon/dusk!
	var lantern_e := lerpf(0.45, 3.6, clampf((t - 0.5) / 0.45, 0.0, 1.0))
	for l in lantern_lights:
		l.light_energy = lantern_e
	fireflies.emitting = t > 0.62

	# Hide straw hat once picked up
	if hat_node != null:
		hat_node.visible = not GameState.found_straw_hat

	# Gentle cozy idle bob on animal NPCs
	var bob := Time.get_ticks_msec() * 0.003
	var idx := 0
	for key in npc_nodes.keys():
		var n: Node3D = npc_nodes[key]
		var gy := TerrainHeight.terrain_height(n.position.x, n.position.z)
		n.position.y = gy + maxf(0.0, sin(bob + idx * 1.3)) * 0.045
		idx += 1
