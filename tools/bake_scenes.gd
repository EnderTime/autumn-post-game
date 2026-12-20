extends Node

## One-shot baker that generates clean, human-editable static Godot 4.8 .tscn scenes:
##   - res://scenes/characters/*.tscn
##   - res://scenes/buildings/*.tscn
##   - res://scenes/props/*.tscn
##   - res://scenes/ui/game_ui.tscn
##   - res://scenes/world.tscn
##   - res://scenes/main.tscn
##
## Run via a scene so autoloads (GameState, AudioManager) are active.

var _placed_trees: Array[Vector2] = []

func _ready() -> void:
	for d in ["res://scenes/characters", "res://scenes/buildings", "res://scenes/props", "res://scenes/ui"]:
		DirAccess.make_dir_recursive_absolute(d)

	_bake_characters()
	_bake_buildings()
	_bake_props()
	_bake_ui()
	_bake_world()
	_bake_main()
	print("ALL STATIC SCENES BAKED SUCCESSFULLY!")
	get_tree().quit(0)

func _set_owner_recursive(node: Node, owner_node: Node) -> void:
	if node != owner_node:
		node.owner = owner_node
	for c in node.get_children():
		# Do not recurse into instanced subscenes! Keeps .tscn clean & modular.
		if c.scene_file_path != "" and c != owner_node:
			c.owner = owner_node
		else:
			_set_owner_recursive(c, owner_node)

func _save_scene(root: Node, path: String) -> void:
	_set_owner_recursive(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("Failed to pack %s: %d" % [path, err])
		return
	err = ResourceSaver.save(ps, path)
	if err != OK:
		push_error("Failed to save %s: %d" % [path, err])
		return
	print("BAKED: ", path)
	root.free()

func _make_smoke(pos: Vector3) -> CPUParticles3D:
	var cp := CPUParticles3D.new()
	cp.name = "ChimneySmoke"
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
	return cp

func _make_interactable(id: String, dname: String, verb: String, radius: float, y_off: float) -> Interactable:
	var inter := Interactable.new()
	inter.name = "Interactable"
	inter.interact_id = id
	inter.display_name = dname
	inter.prompt_verb = verb
	inter.interact_radius = radius
	inter.marker_y_offset = y_off
	return inter

func _bake_characters() -> void:
	# 1. Player CatCyclist subscene
	var root := Node3D.new()
	root.name = "CatCyclist"
	root.set_script(load("res://scripts/player/cat_cyclist.gd"))

	var bike_v: Node3D = (load("res://assets/models/cat_cyclist.glb") as PackedScene).instantiate()
	bike_v.name = "BikeVisual"
	root.add_child(bike_v)

	var walk_v: Node3D = (load("res://assets/models/cat_walker.glb") as PackedScene).instantiate()
	walk_v.name = "WalkerVisual"
	walk_v.visible = false
	root.add_child(walk_v)

	var pbike: Node3D = (load("res://assets/models/parked_bike.glb") as PackedScene).instantiate()
	pbike.name = "ParkedBike"
	pbike.visible = false
	pbike.add_child(_make_interactable("bike", "红单车", "骑上", 3.4, 1.75))
	root.add_child(pbike)

	var hl := OmniLight3D.new()
	hl.name = "Headlight"
	hl.position = Vector3(0.0, 0.95, -0.9)
	hl.light_color = Color(1.0, 0.85, 0.56)
	hl.light_energy = 0.35
	hl.omni_range = 10.5
	root.add_child(hl)

	var tp := CPUParticles3D.new()
	tp.name = "TireParticles"
	tp.position = Vector3(0.0, 0.16, 0.65)
	tp.emitting = false
	tp.amount = 18
	tp.lifetime = 0.55
	tp.direction = Vector3(0.0, 1.0, 0.8)
	tp.spread = 40.0
	tp.initial_velocity_min = 0.9
	tp.initial_velocity_max = 2.1
	tp.gravity = Vector3(0.0, -3.5, 0.0)
	var pm := BoxMesh.new()
	pm.size = Vector3(0.11, 0.06, 0.11)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.92, 0.62, 0.28)
	pmat.roughness = 1.0
	pm.material = pmat
	tp.mesh = pm
	root.add_child(tp)

	var cp := Node3D.new()
	cp.name = "CameraPivot"
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = 52.0
	cam.near = 0.2
	cam.far = 300.0
	cam.position = Vector3(0.0, 0.0, 8.4)
	cp.add_child(cam)
	root.add_child(cp)

	_save_scene(root, "res://scenes/characters/cat_cyclist.tscn")

	# 2. Five Animal NPC subscenes
	var npcs := [
		["npc_bear", "Bear", "bear", "熊局长", 4.3, 2.2, 0.55],
		["npc_rabbit", "Rabbit", "rabbit", "兔婶婶", 4.2, 2.15, 0.50],
		["npc_dog", "Dog", "dog", "柴犬阿木", 4.3, 2.0, 0.55],
		["npc_squirrel", "Squirrel", "squirrel", "松鼠奶奶", 4.3, 1.85, 0.50],
		["npc_fox", "Fox", "fox", "猎户阿松", 4.3, 2.05, 0.55],
	]
	for cfg in npcs:
		var nr := Node3D.new()
		nr.name = cfg[1]
		nr.set_meta("col_radius", cfg[6])
		var model: Node3D = (load("res://assets/models/%s.glb" % cfg[0]) as PackedScene).instantiate()
		model.name = "Model"
		nr.add_child(model)
		nr.add_child(_make_interactable(cfg[2], cfg[3], "交谈", cfg[4], cfg[5]))
		_save_scene(nr, "res://scenes/characters/%s.tscn" % cfg[0])

func _bake_buildings() -> void:
	var list := [
		["post_office", "PostOffice", 3.6, Vector3(2.0, 6.9, 1.0)],
		["bakery", "Bakery", 3.1, Vector3(0.0, 6.6, 0.0)],
		["cottage_honey", "CottageHoney", 2.8, Vector3(0.0, 6.3, 0.0)],
		["cottage_slate", "CottageSlate", 2.8, Vector3(0.0, 6.3, 0.0)],
		["cabin_hunter", "CabinHunter", 3.4, Vector3(0.0, 6.8, 0.0)],
	]
	for cfg in list:
		var br := Node3D.new()
		br.name = cfg[1]
		br.set_meta("col_radius", cfg[2])
		var model: Node3D = (load("res://assets/models/%s.glb" % cfg[0]) as PackedScene).instantiate()
		model.name = "Model"
		br.add_child(model)
		br.add_child(_make_smoke(cfg[3]))
		_save_scene(br, "res://scenes/buildings/%s.tscn" % cfg[0])

func _bake_props() -> void:
	var simple := [
		["bridge_wood", "BridgeWood", 0.0],
		["bench_wood", "BenchWood", 0.85],
		["fence_wood", "FenceWood", 0.80],
		["signpost", "Signpost", 0.35],
		["pumpkin", "Pumpkin", 0.42],
		["mushroom_cluster", "MushroomCluster", 0.0],
		["bush_autumn", "BushAutumn", 0.0],
		["rock_a", "RockA", 0.55],
		["rock_b", "RockB", 0.55],
		["tree_maple_red", "TreeMapleRed", 0.55],
		["tree_maple_orange", "TreeMapleOrange", 0.55],
		["tree_ginkgo", "TreeGinkgo", 0.55],
		["tree_pine", "TreePine", 0.55],
	]
	for cfg in simple:
		var pr := Node3D.new()
		pr.name = cfg[1]
		if cfg[2] > 0.0:
			pr.set_meta("col_radius", cfg[2])
		var model: Node3D = (load("res://assets/models/%s.glb" % cfg[0]) as PackedScene).instantiate()
		model.name = "Model"
		pr.add_child(model)
		_save_scene(pr, "res://scenes/props/%s.tscn" % cfg[0])

	# LanternPost with warm OmniLight3D
	var lr := Node3D.new()
	lr.name = "LanternPost"
	lr.set_meta("col_radius", 0.35)
	var lm: Node3D = (load("res://assets/models/lantern_post.glb") as PackedScene).instantiate()
	lm.name = "Model"
	lr.add_child(lm)
	var light := OmniLight3D.new()
	light.name = "LampLight"
	light.position = Vector3(0.0, 2.55, 0.0)
	light.light_color = Color(1.0, 0.78, 0.42)
	light.light_energy = 0.6
	light.omni_range = 12.0
	lr.add_child(light)
	_save_scene(lr, "res://scenes/props/lantern_post.tscn")

	# Red Mailbox with Interactable
	var mb := Node3D.new()
	mb.name = "MailboxRed"
	mb.set_meta("col_radius", 0.45)
	var mm: Node3D = (load("res://assets/models/mailbox_red.glb") as PackedScene).instantiate()
	mm.name = "Model"
	mb.add_child(mm)
	mb.add_child(_make_interactable("mailbox", "红色邮箱", "寄信", 3.8, 2.45))
	_save_scene(mb, "res://scenes/props/mailbox_red.tscn")

	# Straw Hat with Interactable
	var sh := Node3D.new()
	sh.name = "StrawHat"
	var sm: Node3D = (load("res://assets/models/straw_hat.glb") as PackedScene).instantiate()
	sm.name = "Model"
	sh.add_child(sm)
	sh.add_child(_make_interactable("straw_hat", "金黄草帽", "拾起", 3.8, 1.2))
	_save_scene(sh, "res://scenes/props/straw_hat.tscn")

func _bake_ui() -> void:
	var ui := CanvasLayer.new()
	ui.name = "GameUI"
	ui.set_script(load("res://scripts/ui/game_ui.gd"))
	_save_scene(ui, "res://scenes/ui/game_ui.tscn")

func _inst(parent: Node3D, scene_path: String, node_name: String, gx: float, gz: float, yaw_deg: float = 0.0, sc: float = 1.0, y_override: float = -999.0) -> Node3D:
	var ps: PackedScene = load(scene_path)
	var node: Node3D = ps.instantiate()
	node.name = node_name
	var gy := TerrainHeight.terrain_height(gx, gz) if y_override < -500.0 else y_override
	node.position = Vector3(gx, gy, gz)
	node.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	node.scale = Vector3.ONE * sc
	parent.add_child(node)
	return node

func _inst_bench(parent: Node3D, node_name: String, gx: float, gz: float, yaw_deg: float) -> void:
	var b := _inst(parent, "res://scenes/props/bench_wood.tscn", node_name, gx, gz, yaw_deg, 1.0)
	var yaw_r := deg_to_rad(yaw_deg)
	var right_v := Vector3(cos(yaw_r), 0.0, -sin(yaw_r)) * 0.8
	var h_center := TerrainHeight.terrain_height(gx, gz)
	var h_left := TerrainHeight.terrain_height(gx - right_v.x, gz - right_v.z)
	var h_right := TerrainHeight.terrain_height(gx + right_v.x, gz + right_v.z)
	b.position.y = minf(h_center, minf(h_left, h_right)) - 0.04
	var nrm := TerrainHeight.surface_normal(gx, gz)
	var fwd_v := Vector3(-sin(yaw_r), 0.0, -cos(yaw_r))
	b.rotation.x = clampf(-asin(clampf(nrm.dot(fwd_v), -0.35, 0.35)), -0.22, 0.22)
	b.rotation.z = clampf(asin(clampf(nrm.dot(right_v.normalized()), -0.35, 0.35)), -0.22, 0.22)

func _can_place_tree(gx: float, gz: float, min_spacing: float = 6.2) -> bool:
	if TerrainHeight.road_distance(gx, gz) < 6.4:
		return false
	if absf(gz - TerrainHeight.stream_center_z(gx)) < 7.6:
		return false
	for bx in [TerrainHeight.BRIDGE_EAST_X, TerrainHeight.BRIDGE_WEST_X]:
		var bc := TerrainHeight.stream_center_z(bx)
		if absf(gx - bx) < 7.0 and absf(gz - bc) < 11.5:
			return false
	for p in _placed_trees:
		if Vector2(gx - p.x, gz - p.y).length() < min_spacing:
			return false
	return true

func _bake_world() -> void:
	var world := Node3D.new()
	world.name = "World"
	world.set_script(load("res://scripts/world/world_builder.gd"))

	# 1. Environment & Sunlight
	var env_grp := Node3D.new()
	env_grp.name = "Environment"
	world.add_child(env_grp)

	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky_gradient.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.60
	env.fog_enabled = true
	env.fog_light_color = Color(0.95, 0.84, 0.68)
	env.fog_density = 0.0032
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	env_grp.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.light_color = Color(1.0, 0.88, 0.68)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-36.0, 38.0, 0.0)
	env_grp.add_child(sun)

	# 2. Terrain, Brook Water & Arched Wooden Bridges
	var ter_grp := Node3D.new()
	ter_grp.name = "TerrainAndWater"
	world.add_child(ter_grp)

	var ter: Node3D = (load("res://assets/models/terrain.glb") as PackedScene).instantiate()
	ter.name = "TerrainMesh"
	ter_grp.add_child(ter)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 80
	var half_w := 6.6
	for i in range(segs):
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var x0 := lerpf(-96.0, 96.0, t0)
		var x1 := lerpf(-96.0, 96.0, t1)
		var z0 := TerrainHeight.stream_center_z(x0)
		var z1 := TerrainHeight.stream_center_z(x1)
		var y := TerrainHeight.WATER_LEVEL
		st.set_uv(Vector2(t0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x0, y, z0 - half_w))
		st.set_uv(Vector2(t1, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x1, y, z1 - half_w))
		st.set_uv(Vector2(t1, 1.0)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x1, y, z1 + half_w))
		st.set_uv(Vector2(t0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x0, y, z0 - half_w))
		st.set_uv(Vector2(t1, 1.0)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x1, y, z1 + half_w))
		st.set_uv(Vector2(t0, 1.0)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(x0, y, z0 + half_w))
	var water := MeshInstance3D.new()
	water.name = "AutumnBrook"
	water.mesh = st.commit()
	var wmat := ShaderMaterial.new()
	wmat.shader = load("res://shaders/autumn_water.gdshader")
	water.material_override = wmat
	ter_grp.add_child(water)

	_inst(ter_grp, "res://scenes/props/bridge_wood.tscn", "BridgeEast", TerrainHeight.BRIDGE_EAST_X, TerrainHeight.stream_center_z(TerrainHeight.BRIDGE_EAST_X), 0.0, 1.0, TerrainHeight.BRIDGE_DECK_BASE)
	_inst(ter_grp, "res://scenes/props/bridge_wood.tscn", "BridgeWest", TerrainHeight.BRIDGE_WEST_X, TerrainHeight.stream_center_z(TerrainHeight.BRIDGE_WEST_X), 0.0, 1.0, TerrainHeight.BRIDGE_DECK_BASE)

	# 3. 红叶镇 (Maple Town)
	var town := Node3D.new()
	town.name = "MapleTown"
	world.add_child(town)
	_inst(town, "res://scenes/buildings/post_office.tscn", "PostOffice", 0.0, 44.0, 0.0)
	_inst(town, "res://scenes/characters/npc_bear.tscn", "Bear", 0.0, 38.5, 0.0, 1.05)
	_inst(town, "res://scenes/props/mailbox_red.tscn", "MailboxRed", 4.6, 39.2, 0.0, 1.05)
	_inst(town, "res://scenes/buildings/bakery.tscn", "Bakery", -12.5, 36.2, -98.0)
	_inst(town, "res://scenes/characters/npc_rabbit.tscn", "Rabbit", -8.8, 33.8, -110.0)
	_inst(town, "res://scenes/props/lantern_post.tscn", "LanternTownW", -5.6, 39.2, -90.0)
	_inst(town, "res://scenes/props/lantern_post.tscn", "LanternTownE", 5.8, 29.0, 180.0)
	_inst(town, "res://scenes/props/signpost.tscn", "SignpostTown", 7.2, 26.2, -18.0, 1.05)
	_inst_bench(town, "BenchTown", 7.4, 34.5, 90.0)
	_inst(town, "res://scenes/props/pumpkin.tscn", "PumpkinTown1", -5.2, 41.0, 22.0, 0.95)
	_inst(town, "res://scenes/props/pumpkin.tscn", "PumpkinTown2", -6.1, 41.6, 65.0, 0.72)

	# 4. 金穗谷 (Golden Valley)
	var valley := Node3D.new()
	valley.name = "GoldenValley"
	world.add_child(valley)
	_inst(valley, "res://scenes/buildings/cottage_honey.tscn", "CottageHoney", 32.5, -10.5, 86.0)
	_inst(valley, "res://scenes/characters/npc_dog.tscn", "Dog", 21.5, -11.5, 92.0)
	_inst(valley, "res://scenes/props/pumpkin.tscn", "PumpkinV1", 24.5, -5.2, 15.0, 1.1)
	_inst(valley, "res://scenes/props/pumpkin.tscn", "PumpkinV2", 26.2, -4.4, 52.0, 0.9)
	_inst(valley, "res://scenes/props/pumpkin.tscn", "PumpkinV3", 25.5, -6.5, 110.0, 0.78)
	_inst(valley, "res://scenes/props/fence_wood.tscn", "FenceV1", 28.0, -3.5, 0.0)
	_inst(valley, "res://scenes/props/fence_wood.tscn", "FenceV2", 31.0, -3.5, 0.0)
	_inst(valley, "res://scenes/props/straw_hat.tscn", "StrawHat", 13.8, 1.8, 28.0, 1.15)
	_inst(valley, "res://scenes/buildings/cottage_slate.tscn", "CottageSlate", 29.5, -27.5, 150.0)
	_inst(valley, "res://scenes/characters/npc_squirrel.tscn", "Squirrel", 25.2, -22.8, 165.0)
	_inst(valley, "res://scenes/props/lantern_post.tscn", "LanternValley1", 16.8, -14.8, 120.0)
	_inst(valley, "res://scenes/props/lantern_post.tscn", "LanternValley2", 30.4, -21.2, 145.0)
	_inst_bench(valley, "BenchValley", 20.6, -24.8, 18.0)

	# 5. 望谷山坡 (Hill Overlook)
	var hill := Node3D.new()
	hill.name = "HillOverlook"
	world.add_child(hill)
	_inst_bench(hill, "BenchHill", -21.2, -16.8, -118.0)
	_inst(hill, "res://scenes/props/signpost.tscn", "SignpostHill", -22.0, -21.6, 48.0, 1.05)
	_inst(hill, "res://scenes/props/lantern_post.tscn", "LanternHill", -21.2, -19.2, -45.0)
	_inst(hill, "res://scenes/props/mushroom_cluster.tscn", "MushroomHill1", -31.5, -16.5, 20.0, 1.1)
	_inst(hill, "res://scenes/props/mushroom_cluster.tscn", "MushroomHill2", -20.5, -23.5, 110.0, 0.9)

	# 6. 雾松林深处 (Forest Hollow)
	var forest := Node3D.new()
	forest.name = "ForestHollow"
	world.add_child(forest)
	_inst(forest, "res://scenes/buildings/cabin_hunter.tscn", "CabinHunter", -48.2, -39.8, -135.0, 1.08)
	_inst(forest, "res://scenes/characters/npc_fox.tscn", "Fox", -42.5, -34.0, -138.0, 1.02)
	_inst(forest, "res://scenes/props/lantern_post.tscn", "LanternForest1", -39.6, -37.2, -130.0)
	_inst(forest, "res://scenes/props/lantern_post.tscn", "LanternForest2", -32.2, -35.8, -145.0)
	_inst(forest, "res://scenes/props/lantern_post.tscn", "LanternBridgeW", -20.4, 2.0, 90.0)
	_inst(forest, "res://scenes/props/mushroom_cluster.tscn", "MushroomF1", -38.8, -31.0, 40.0, 1.15)
	_inst(forest, "res://scenes/props/mushroom_cluster.tscn", "MushroomF2", -45.2, -29.5, 130.0, 0.95)
	_inst(forest, "res://scenes/props/mushroom_cluster.tscn", "MushroomF3", -35.5, -25.2, 85.0, 1.0)

	# 7. Trees, Bushes & Brook Rocks
	var nat := Node3D.new()
	nat.name = "TreesAndNature"
	world.add_child(nat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261221

	var hero_trees := [
		["tree_maple_red", -8.5, 45.5, 1.18],
		["tree_ginkgo", 8.8, 42.5, 1.25],
		["tree_maple_orange", 11.8, 31.0, 1.1],
		["tree_ginkgo", 36.2, -24.5, 1.22],
		["tree_maple_red", 15.8, -32.0, 1.15],
		["tree_maple_orange", 17.5, -3.2, 0.98],
		["tree_maple_red", -13.5, -18.2, 1.15],
		["tree_pine", -33.0, -37.2, 1.22],
		["tree_pine", -54.5, -34.0, 1.32],
		["tree_pine", -50.5, -48.5, 1.38],
		["tree_maple_red", -39.5, -43.5, 1.16],
		["tree_ginkgo", -12.5, 29.5, 1.05],
	]
	var t_idx := 0
	for t in hero_trees:
		if _can_place_tree(t[1], t[2], 5.2):
			t_idx += 1
			_inst(nat, "res://scenes/props/%s.tscn" % t[0], "TreeHero_%02d" % t_idx, t[1], t[2], rng.randf_range(0, 360), t[3])
			_placed_trees.append(Vector2(t[1], t[2]))

	var clear_spots := [
		Vector3(0.0, 0.0, 36.0),
		Vector3(-11.0, 0.0, 35.0),
		Vector3(27.0, 0.0, -14.0),
		Vector3(27.0, 0.0, -25.0),
		Vector3(-25.5, 0.0, -19.5),
		Vector3(-45.5, 0.0, -37.0),
		Vector3(-39.5, 0.0, -31.0),
		Vector3(8.5, 0.0, 10.5),
		Vector3(8.5, 0.0, 20.5),
		Vector3(-16.0, 0.0, 10.5),
		Vector3(-16.0, 0.0, 20.5),
		Vector3(13.8, 0.0, 1.8),
	]
	var placed := 0
	var attempts := 0
	while placed < 190 and attempts < 2200:
		attempts += 1
		var gx := rng.randf_range(-78.0, 78.0)
		var gz := rng.randf_range(-72.0, 70.0)
		if not _can_place_tree(gx, gz, 6.4):
			continue
		var too_close := false
		for cs in clear_spots:
			if Vector2(gx - cs.x, gz - cs.z).length() < 11.2:
				too_close = true
				break
		if too_close:
			continue
		var key := "tree_maple_orange"
		var r := rng.randf()
		if gx < -14.0 and gz < 0.0:
			key = "tree_pine" if r < 0.64 else ("tree_maple_red" if r < 0.88 else "tree_maple_orange")
		elif gx > 10.0 and gz < 5.0:
			key = "tree_ginkgo" if r < 0.48 else ("tree_maple_orange" if r < 0.82 else "tree_maple_red")
		else:
			key = "tree_maple_red" if r < 0.34 else ("tree_maple_orange" if r < 0.66 else ("tree_ginkgo" if r < 0.86 else "tree_pine"))
		placed += 1
		_inst(nat, "res://scenes/props/%s.tscn" % key, "Tree_%03d" % placed, gx, gz, rng.randf_range(0, 360), rng.randf_range(0.86, 1.38))
		_placed_trees.append(Vector2(gx, gz))

	for i in range(52):
		var gx := rng.randf_range(-68.0, 68.0)
		var gz := rng.randf_range(-60.0, 56.0)
		if TerrainHeight.road_distance(gx, gz) < 4.8:
			continue
		if absf(gz - TerrainHeight.stream_center_z(gx)) < 4.8 and i % 3 != 0:
			continue
		var too_c := false
		for cs in clear_spots:
			if Vector2(gx - cs.x, gz - cs.z).length() < 7.0:
				too_c = true
				break
		if too_c:
			continue
		var kind := "bush_autumn" if i % 3 != 0 else ("rock_a" if i % 2 == 0 else "rock_b")
		_inst(nat, "res://scenes/props/%s.tscn" % kind, "Nature_%02d" % i, gx, gz, rng.randf_range(0, 360), rng.randf_range(0.75, 1.25))

	for bx in [-36.0, -28.0, -24.0, -8.0, -2.0, 2.0, 17.5, 24.0, 34.0, 44.0]:
		var bz := TerrainHeight.stream_center_z(bx) + (4.9 if int(bx) % 2 == 0 else -4.9)
		var kind := "rock_b" if int(bx) % 2 == 0 else "rock_a"
		_inst(nat, "res://scenes/props/%s.tscn" % kind, "StreamRock_%d" % int(bx), bx, bz, rng.randf_range(0, 360), rng.randf_range(0.75, 1.12))

	# 8. Autumn Falling Leaves & Dusk Fireflies
	var pgrp := Node3D.new()
	pgrp.name = "Particles"
	world.add_child(pgrp)
	var leaf_cfgs := [
		["LeavesRed", Color(0.88, 0.30, 0.18), 85],
		["LeavesOrange", Color(0.95, 0.62, 0.18), 85],
		["LeavesGold", Color(0.98, 0.80, 0.24), 60],
	]
	for cfg in leaf_cfgs:
		var lp := CPUParticles3D.new()
		lp.name = cfg[0]
		lp.position = Vector3(-10.0, 17.0, -8.0)
		lp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		lp.emission_box_extents = Vector3(68.0, 4.0, 62.0)
		lp.amount = cfg[2]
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
		bmat.albedo_color = cfg[1]
		bmat.roughness = 0.9
		bm.material = bmat
		lp.mesh = bm
		pgrp.add_child(lp)

	var ff := CPUParticles3D.new()
	ff.name = "DuskFireflies"
	ff.position = Vector3(-10.0, 4.0, -10.0)
	ff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ff.emission_box_extents = Vector3(64.0, 2.8, 56.0)
	ff.amount = 64
	ff.lifetime = 4.5
	ff.emitting = false
	ff.direction = Vector3(0.0, 0.3, 0.0)
	ff.spread = 180.0
	ff.initial_velocity_min = 0.2
	ff.initial_velocity_max = 0.65
	ff.gravity = Vector3.ZERO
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
	ff.mesh = fm
	pgrp.add_child(ff)

	_save_scene(world, "res://scenes/world.tscn")

func _bake_main() -> void:
	var root := Node.new()
	root.name = "Main"
	root.set_script(load("res://scripts/main.gd"))

	var vpc := SubViewportContainer.new()
	vpc.name = "SubViewportContainer"
	vpc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vpc.stretch = true
	vpc.stretch_shrink = 2
	vpc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(vpc)

	var svp := SubViewport.new()
	svp.name = "SubViewport"
	svp.handle_input_locally = false
	svp.snap_2d_transforms_to_pixel = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.size = Vector2i(640, 360)
	vpc.add_child(svp)

	var world: Node3D = (load("res://scenes/world.tscn") as PackedScene).instantiate()
	world.name = "World"
	svp.add_child(world)

	var cat: Node3D = (load("res://scenes/characters/cat_cyclist.tscn") as PackedScene).instantiate()
	cat.name = "CatCyclist"
	cat.position = Vector3(0.0, TerrainHeight.surface_height(0.0, 33.2), 33.2)
	svp.add_child(cat)

	var ui: CanvasLayer = (load("res://scenes/ui/game_ui.tscn") as PackedScene).instantiate()
	ui.name = "GameUI"
	root.add_child(ui)

	_save_scene(root, "res://scenes/main.tscn")
