class_name CatCyclist
extends Node3D

signal bell_rung(world_pos: Vector3)
signal nearest_interactable_changed(inter: Interactable)
signal mode_changed(is_riding: bool)
signal npc_interacted(npc_id: String)

# Relaxed cozy default riding speeds
@export var max_speed: float = 6.2
@export var sprint_speed: float = 12.2
@export var accel: float = 9.5
@export var brake_decel: float = 14.0
@export var coast_decel: float = 5.0
@export var steer_rate: float = 2.25

# Cozy walking speeds when dismounted
@export var walk_speed: float = 3.6
@export var walk_sprint_speed: float = 5.8

var bike_mode: bool = true
var speed: float = 0.0
var yaw: float = 0.0 # 0 = facing -Z (North)
var steer_angle: float = 0.0
var hop_y: float = 0.0
var hop_vel: float = 0.0
var crank_angle: float = 0.0
var wheel_angle: float = 0.0
var _walk_phase: float = 0.0
var _anim_t: float = 0.0
var _bell_cooldown: float = 0.0
var _last_pos: Vector3

# Visuals: mounted bike + standing walker + parked bike
var bike_visual: Node3D
var wheel_front: Node3D
var wheel_rear: Node3D
var handlebar: Node3D
var crank: Node3D
var rider_body: Node3D
var scarf_tail: Node3D
var cat_tail: Node3D

var walker_visual: Node3D
var w_leg_l: Node3D
var w_leg_r: Node3D
var w_arm_l: Node3D
var w_arm_r: Node3D
var w_scarf: Node3D
var w_tail: Node3D

var parked_bike_node: Node3D
var parked_bike_inter: Interactable

var tire_particles: CPUParticles3D
var headlight_light: OmniLight3D

# Genshin-style Camera
var cam_pivot: Node3D
var cam: Camera3D
var cam_yaw: float = 0.0
var cam_pitch: float = -22.0
var cam_dist: float = 8.4
var cam_manual_mode: bool = false
var alt_held: bool = false
var lock_mouse_enabled: bool = true

# Mobile / Touch inputs driven by TouchControls fixed D-Pad
var touch_move_vec: Vector2 = Vector2.ZERO
var touch_sprint: bool = false

# World hooks set by WorldBuilder
var colliders: Array[Dictionary] = []
var interactables: Array[Interactable] = []
var nearest_interactable: Interactable = null

func _ready() -> void:
	# Bind to static scene children from res://scenes/characters/cat_cyclist.tscn if present!
	bike_visual = get_node_or_null("BikeVisual") as Node3D
	if bike_visual == null:
		var bike_scene: PackedScene = load("res://assets/models/cat_cyclist.glb")
		bike_visual = bike_scene.instantiate()
		bike_visual.name = "BikeVisual"
		add_child(bike_visual)
	_enforce_nearest_textures(bike_visual)

	wheel_front = _find_node_recursive(bike_visual, "WheelFront")
	wheel_rear = _find_node_recursive(bike_visual, "WheelRear")
	handlebar = _find_node_recursive(bike_visual, "Handlebar")
	crank = _find_node_recursive(bike_visual, "Crank")
	rider_body = _find_node_recursive(bike_visual, "RiderBody")
	scarf_tail = _find_node_recursive(bike_visual, "ScarfTail")
	cat_tail = _find_node_recursive(bike_visual, "CatTail")

	walker_visual = get_node_or_null("WalkerVisual") as Node3D
	if walker_visual == null:
		var walk_scene: PackedScene = load("res://assets/models/cat_walker.glb")
		walker_visual = walk_scene.instantiate()
		walker_visual.name = "WalkerVisual"
		walker_visual.visible = false
		add_child(walker_visual)
	_enforce_nearest_textures(walker_visual)

	w_leg_l = _find_node_recursive(walker_visual, "LegL")
	w_leg_r = _find_node_recursive(walker_visual, "LegR")
	w_arm_l = _find_node_recursive(walker_visual, "ArmL")
	w_arm_r = _find_node_recursive(walker_visual, "ArmR")
	w_scarf = _find_node_recursive(walker_visual, "ScarfTail")
	w_tail = _find_node_recursive(walker_visual, "CatTail")

	parked_bike_node = get_node_or_null("ParkedBike") as Node3D
	if parked_bike_node == null:
		var pbike_scene: PackedScene = load("res://assets/models/parked_bike.glb")
		parked_bike_node = pbike_scene.instantiate()
		parked_bike_node.name = "ParkedBike"
		parked_bike_node.top_level = true
		parked_bike_node.visible = false
		add_child(parked_bike_node)
	else:
		parked_bike_node.top_level = true
	_enforce_nearest_textures(parked_bike_node)

	parked_bike_inter = parked_bike_node.get_node_or_null("Interactable") as Interactable
	if parked_bike_inter == null:
		parked_bike_inter = Interactable.new()
		parked_bike_inter.name = "Interactable"
		parked_bike_inter.position = Vector3.ZERO
		parked_bike_node.add_child(parked_bike_inter)
		parked_bike_inter.setup("bike", "红单车", "骑上", 3.4, 1.75)
	parked_bike_inter.active_callback = func(): mount_bike()

	headlight_light = get_node_or_null("Headlight") as OmniLight3D
	if headlight_light == null:
		headlight_light = OmniLight3D.new()
		headlight_light.name = "Headlight"
		headlight_light.position = Vector3(0.0, 0.95, -0.9)
		headlight_light.light_color = Color(1.0, 0.85, 0.56)
		headlight_light.light_energy = 0.35
		headlight_light.omni_range = 10.5
		add_child(headlight_light)

	tire_particles = get_node_or_null("TireParticles") as CPUParticles3D
	if tire_particles == null:
		tire_particles = CPUParticles3D.new()
		tire_particles.name = "TireParticles"
		tire_particles.position = Vector3(0.0, 0.16, 0.65)
		tire_particles.emitting = false
		tire_particles.amount = 18
		tire_particles.lifetime = 0.55
		tire_particles.direction = Vector3(0.0, 1.0, 0.8)
		tire_particles.spread = 40.0
		tire_particles.initial_velocity_min = 0.9
		tire_particles.initial_velocity_max = 2.1
		tire_particles.gravity = Vector3(0.0, -3.5, 0.0)
		var pm := BoxMesh.new()
		pm.size = Vector3(0.11, 0.06, 0.11)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.92, 0.62, 0.28)
		pmat.roughness = 1.0
		pm.material = pmat
		tire_particles.mesh = pm
		add_child(tire_particles)

	cam_pivot = get_node_or_null("CameraPivot") as Node3D
	if cam_pivot == null:
		cam_pivot = Node3D.new()
		cam_pivot.name = "CameraPivot"
		cam_pivot.top_level = true
		add_child(cam_pivot)
	else:
		cam_pivot.top_level = true

	cam = cam_pivot.get_node_or_null("Camera3D") as Camera3D
	if cam == null:
		cam = Camera3D.new()
		cam.name = "Camera3D"
		cam.fov = 52.0
		cam.near = 0.2
		cam.far = 300.0
		cam_pivot.add_child(cam)

	reset_spawn()

func reset_spawn() -> void:
	bike_mode = true
	bike_visual.visible = true
	walker_visual.visible = false
	parked_bike_node.visible = false
	interactables.erase(parked_bike_inter)
	teleport_to(Vector3(0.0, 0.0, 33.2), 0.0)
	cam_yaw = 0.0
	cam_pitch = -22.0
	cam_dist = 8.4
	cam_manual_mode = false
	mode_changed.emit(true)

func dismount() -> void:
	if not bike_mode:
		return
	var bike_pos := global_position
	var bike_y := TerrainHeight.surface_height(bike_pos.x, bike_pos.z)
	# Park bicycle cleanly at current spot with slight kickstand tilt!
	parked_bike_node.global_position = Vector3(bike_pos.x, bike_y, bike_pos.z)
	parked_bike_node.rotation = Vector3(rotation.x, yaw, 0.085)
	parked_bike_node.visible = true
	if not interactables.has(parked_bike_inter):
		interactables.append(parked_bike_inter)

	# Place walking black cat cleanly on the LEFT side of the bicycle!
	var left_vec := Vector3(-cos(yaw), 0.0, sin(yaw))
	var wx := clampf(bike_pos.x + left_vec.x * 1.18, -72.0, 72.0)
	var wz := clampf(bike_pos.z + left_vec.z * 1.18, -60.0, 56.0)
	var wy := TerrainHeight.surface_height(wx, wz)
	global_position = Vector3(wx, wy, wz)
	_last_pos = global_position
	speed = 0.0
	hop_y = 0.0
	hop_vel = 0.0
	bike_mode = false
	bike_visual.visible = false
	walker_visual.visible = true
	rotation = Vector3(0.0, yaw, 0.0)
	AudioManager.play_sfx("hop", -9.0, 0.92)
	mode_changed.emit(false)
	_update_nearest_interactable()

func mount_bike() -> void:
	if bike_mode:
		return
	var bp := parked_bike_node.global_position
	var by := TerrainHeight.surface_height(bp.x, bp.z)
	global_position = Vector3(bp.x, by, bp.z)
	yaw = parked_bike_node.rotation.y
	_last_pos = global_position
	speed = 0.0
	hop_y = 0.0
	hop_vel = 0.0
	bike_mode = true
	bike_visual.visible = true
	walker_visual.visible = false
	parked_bike_node.visible = false
	interactables.erase(parked_bike_inter)
	rotation = Vector3(0.0, yaw, 0.0)
	AudioManager.play_sfx("bell", -7.0, 1.08)
	mode_changed.emit(true)
	_update_nearest_interactable()

func toggle_dismount() -> void:
	if GameState.is_ui_blocking:
		return
	if bike_mode:
		dismount()
	else:
		if global_position.distance_to(parked_bike_node.global_position) <= 4.0:
			mount_bike()
		else:
			GameState.toast_requested.emit("走回红单车旁边就可以重新骑上啦！")

func teleport_to(target_pos: Vector3, yaw_deg: float = 0.0) -> void:
	var gx := target_pos.x
	var gz := target_pos.z
	var gy := TerrainHeight.surface_height(gx, gz)
	global_position = Vector3(gx, gy, gz)
	_last_pos = global_position
	yaw = deg_to_rad(yaw_deg)
	cam_yaw = yaw
	speed = 0.0
	steer_angle = 0.0
	hop_y = 0.0
	hop_vel = 0.0
	rotation = Vector3(0.0, yaw, 0.0)
	if cam_pivot != null:
		cam_pivot.global_position = global_position + Vector3(0.0, 1.45, 0.0)
		cam_pivot.rotation = Vector3(deg_to_rad(cam_pitch), cam_yaw, 0.0)
		cam.position = Vector3(0.0, 0.0, cam_dist)
		cam.rotation = Vector3.ZERO

func set_cam_angles(yaw_deg: float, pitch_deg: float, dist: float = 8.4) -> void:
	cam_yaw = deg_to_rad(yaw_deg)
	cam_pitch = clampf(pitch_deg, -56.0, -4.0)
	cam_dist = clampf(dist, 2.2, 16.0)
	cam_manual_mode = true
	cam_pivot.global_position = global_position + Vector3(0.0, 1.45, 0.0)
	cam_pivot.rotation = Vector3(deg_to_rad(cam_pitch), cam_yaw, 0.0)
	cam.position = Vector3(0.0, 0.0, cam_dist)
	cam.rotation = Vector3.ZERO

func _find_node_recursive(node: Node, target_name: String) -> Node3D:
	if node.name == target_name and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _find_node_recursive(child, target_name)
		if found != null:
			return found
	return null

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

func _is_touch_active() -> bool:
	if GameState.touch_mode == 1:
		return true
	if GameState.touch_mode == 2:
		return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")

func _sync_mouse_mode() -> void:
	if _is_touch_active() or not lock_mouse_enabled:
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	var should_capture := (not GameState.is_ui_blocking) and (not alt_held)
	var desired := Input.MOUSE_MODE_CAPTURED if should_capture else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != desired:
		Input.mouse_mode = desired

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode == KEY_ALT:
			alt_held = ke.pressed
			_sync_mouse_mode()
		elif ke.pressed and not ke.echo and ke.keycode == KEY_F and not GameState.is_ui_blocking:
			toggle_dismount()

func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_ui_blocking:
		return
	if event is InputEventMouseMotion and not alt_held and not _is_touch_active():
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm := event as InputEventMouseMotion
			var sens := 0.0032 * GameState.mouse_sensitivity
			cam_yaw -= mm.relative.x * sens
			cam_pitch = clampf(cam_pitch - mm.relative.y * (0.16 * GameState.mouse_sensitivity), -54.0, -6.0)
			cam_manual_mode = false
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = clampf(cam_dist - 0.75, 4.0, 14.0)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = clampf(cam_dist + 0.75, 4.0, 14.0)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not alt_held and not _is_touch_active() and lock_mouse_enabled:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func add_touch_camera_delta(dx: float, dy: float) -> void:
	var sens := 0.0052 * GameState.mouse_sensitivity
	cam_yaw -= dx * sens
	cam_pitch = clampf(cam_pitch - dy * (0.20 * GameState.mouse_sensitivity), -54.0, -6.0)
	cam_manual_mode = false

func trigger_bell_action() -> void:
	if _bell_cooldown > 0.0 or GameState.is_ui_blocking:
		return
	_bell_cooldown = 0.45
	if bike_mode:
		GameState.bells_rung += 1
		AudioManager.play_sfx("bell", -3.0, randf_range(0.97, 1.05))
		bell_rung.emit(global_position)
	if hop_y <= 0.01:
		hop_vel = 3.6 if bike_mode else 4.2
		AudioManager.play_sfx("hop", -9.0, 1.15 if bike_mode else 1.25)

func trigger_interact_target(inter: Interactable) -> void:
	if GameState.is_ui_blocking or inter == null:
		return
	if inter.interact_id in ["bear", "rabbit", "dog", "squirrel", "fox"]:
		npc_interacted.emit(inter.interact_id)
	inter.trigger()

func trigger_interact_action() -> void:
	if nearest_interactable != null:
		trigger_interact_target(nearest_interactable)

func _process(delta: float) -> void:
	_anim_t += delta
	_bell_cooldown = maxf(0.0, _bell_cooldown - delta)
	alt_held = Input.is_key_pressed(KEY_ALT)
	_sync_mouse_mode()

	headlight_light.light_energy = lerpf(0.25, 2.8, clampf((GameState.time_progress - 0.55) / 0.45, 0.0, 1.0)) if bike_mode else 0.0

	if GameState.is_ui_blocking:
		speed = move_toward(speed, 0.0, coast_decel * 2.0 * delta)
		_update_visual_animations(delta)
		_update_camera(delta)
		return

	var fwd := Input.get_axis("move_back", "move_forward")
	var turn := Input.get_axis("turn_right", "turn_left")
	if touch_move_vec.length() > 0.05:
		fwd = clampf(-touch_move_vec.y, -1.0, 1.0)
		turn = clampf(-touch_move_vec.x, -1.0, 1.0)
	var is_sprint := Input.is_action_pressed("sprint") or touch_sprint

	if Input.is_action_pressed("cam_left"):
		cam_yaw += 1.9 * delta
	if Input.is_action_pressed("cam_right"):
		cam_yaw -= 1.9 * delta

	var next_pos := global_position

	if bike_mode:
		var target_max := sprint_speed if is_sprint else max_speed
		if fwd > 0.05:
			speed = move_toward(speed, target_max * fwd, accel * delta)
		elif fwd < -0.05:
			speed = move_toward(speed, -3.6 * absf(fwd), brake_decel * delta)
		else:
			speed = move_toward(speed, 0.0, coast_decel * delta)

		var steer_factor := clampf(absf(speed) / 2.8, 0.42, 1.0)
		if speed < -0.2:
			steer_factor = -steer_factor * 0.72
		yaw += turn * steer_rate * steer_factor * delta
		steer_angle = lerpf(steer_angle, turn * 0.38, 9.0 * delta)

		if absf(speed) > 1.8 and absf(turn) > 0.1 and not cam_manual_mode:
			cam_yaw = lerp_angle(cam_yaw, yaw, 0.65 * delta)

		var forward_vec := Vector3(-sin(yaw), 0.0, -cos(yaw))
		next_pos = global_position + forward_vec * speed * delta
	else:
		# Cozy camera-relative walking when dismounted!
		var cam_fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
		var cam_right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
		var move_dir := cam_fwd * fwd - cam_right * turn
		var wmax := walk_sprint_speed if is_sprint else walk_speed
		if move_dir.length() > 0.08:
			move_dir = move_dir.normalized()
			speed = move_toward(speed, wmax, 14.0 * delta)
			var target_yaw := atan2(-move_dir.x, -move_dir.z)
			yaw = lerp_angle(yaw, target_yaw, 10.5 * delta)
			next_pos = global_position + move_dir * speed * delta
		else:
			speed = move_toward(speed, 0.0, 16.0 * delta)
		steer_angle = 0.0

	next_pos.x = clampf(next_pos.x, -72.0, 72.0)
	next_pos.z = clampf(next_pos.z, -60.0, 56.0)

	if TerrainHeight.is_in_stream_water(next_pos.x, next_pos.z):
		speed = clampf(speed, -2.0, 3.0 if bike_mode else 2.2)

	var p2 := Vector2(next_pos.x, next_pos.z)
	for col in colliders:
		var cpos: Vector2 = col["pos"]
		var min_d: float = col["r"] + (0.65 if bike_mode else 0.42)
		var diff := p2 - cpos
		var d := diff.length()
		if d < min_d and d > 0.0001:
			p2 = cpos + diff / d * min_d
			speed *= 0.88
	next_pos.x = p2.x
	next_pos.z = p2.y

	GameState.distance_m += Vector2(next_pos.x - _last_pos.x, next_pos.z - _last_pos.z).length()
	_last_pos = next_pos

	if Input.is_action_just_pressed("bell"):
		trigger_bell_action()

	if hop_y > 0.0 or hop_vel > 0.0:
		hop_y += hop_vel * delta
		hop_vel -= 16.0 * delta
		if hop_y <= 0.0:
			hop_y = 0.0
			hop_vel = 0.0

	var ground_y := TerrainHeight.surface_height(next_pos.x, next_pos.z)
	global_position = Vector3(next_pos.x, ground_y + hop_y, next_pos.z)

	if bike_mode:
		var forward_v := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var right_v := Vector3(cos(yaw), 0.0, -sin(yaw))
		var nrm := TerrainHeight.surface_normal(next_pos.x, next_pos.z)
		var pitch_target := clampf(-asin(clampf(nrm.dot(forward_v), -0.5, 0.5)), -0.38, 0.38)
		var roll_slope := clampf(asin(clampf(nrm.dot(right_v), -0.5, 0.5)), -0.25, 0.25)
		var turn_lean := turn * clampf(absf(speed) / 8.0, 0.0, 1.0) * 0.14
		rotation.x = lerpf(rotation.x, pitch_target, 9.0 * delta)
		rotation.y = yaw
		rotation.z = lerpf(rotation.z, roll_slope + turn_lean, 9.0 * delta)
	else:
		rotation.x = lerpf(rotation.x, 0.0, 10.0 * delta)
		rotation.y = yaw
		rotation.z = lerpf(rotation.z, 0.0, 10.0 * delta)

	_update_nearest_interactable()
	if Input.is_action_just_pressed("interact") and nearest_interactable != null:
		trigger_interact_target(nearest_interactable)

	_update_visual_animations(delta)
	_update_camera(delta)

func _update_visual_animations(delta: float) -> void:
	if bike_mode:
		var w_step := (speed / 0.33) * delta
		wheel_angle -= w_step
		crank_angle -= w_step * 0.62
		if wheel_front != null:
			wheel_front.rotation.x = wheel_angle
			wheel_front.rotation.y = steer_angle
		if wheel_rear != null:
			wheel_rear.rotation.x = wheel_angle
		if crank != null:
			crank.rotation.x = crank_angle
		if handlebar != null:
			handlebar.rotation.y = steer_angle
		var spd_norm := clampf(absf(speed) / max_speed, 0.0, 1.5)
		if rider_body != null:
			rider_body.rotation.x = lerpf(rider_body.rotation.x, -spd_norm * 0.10, 6.0 * delta)
			rider_body.rotation.z = sin(_anim_t * 6.0) * 0.03 * spd_norm
		if scarf_tail != null:
			scarf_tail.rotation.x = 0.08 + spd_norm * 0.26 + sin(_anim_t * (5.0 + spd_norm * 9.0)) * (0.12 + 0.12 * spd_norm)
			scarf_tail.rotation.y = sin(_anim_t * 6.8) * (0.15 + 0.16 * spd_norm)
		if cat_tail != null:
			cat_tail.rotation.y = sin(_anim_t * 4.2) * (0.28 + 0.14 * spd_norm)
			cat_tail.rotation.x = sin(_anim_t * 2.5) * 0.08
		tire_particles.emitting = absf(speed) > 1.8 and hop_y <= 0.05
	else:
		tire_particles.emitting = false
		var w_norm := clampf(speed / walk_speed, 0.0, 1.4)
		_walk_phase += delta * (4.0 + w_norm * 6.5)
		var swing := sin(_walk_phase) * 0.58 * w_norm
		if w_leg_l != null: w_leg_l.rotation.x = swing
		if w_leg_r != null: w_leg_r.rotation.x = -swing
		if w_arm_l != null: w_arm_l.rotation.x = -swing * 0.72
		if w_arm_r != null: w_arm_r.rotation.x = swing * 0.72
		if w_scarf != null:
			w_scarf.rotation.x = 0.06 + w_norm * 0.18 + sin(_anim_t * 5.0) * 0.08
			w_scarf.rotation.y = sin(_anim_t * 4.2) * (0.10 + 0.10 * w_norm)
		if w_tail != null:
			w_tail.rotation.y = sin(_anim_t * 4.5) * 0.30
		walker_visual.position.y = absf(sin(_walk_phase)) * 0.055 * w_norm

func _update_camera(delta: float) -> void:
	var target_pivot := global_position + Vector3(0.0, 1.45 if bike_mode else 1.15, 0.0)
	if cam_manual_mode:
		cam_pivot.global_position = target_pivot
		cam_pivot.rotation = Vector3(deg_to_rad(cam_pitch), cam_yaw, 0.0)
		cam.position = Vector3(0.0, 0.0, cam_dist)
		return
	cam_pivot.global_position = cam_pivot.global_position.lerp(target_pivot, 8.5 * delta)
	cam_pivot.rotation.y = lerp_angle(cam_pivot.rotation.y, cam_yaw, 10.5 * delta)
	cam_pivot.rotation.x = lerpf(cam_pivot.rotation.x, deg_to_rad(cam_pitch), 10.5 * delta)
	var spd_t := clampf(absf(speed) / sprint_speed, 0.0, 1.0)
	var target_d := cam_dist + spd_t * 1.0
	cam.position = cam.position.lerp(Vector3(0.0, 0.0, target_d), 5.0 * delta)
	cam.rotation = Vector3.ZERO

func _update_nearest_interactable() -> void:
	var best: Interactable = null
	var best_d := 999.0
	for it in interactables:
		if it.interact_id == "straw_hat" and GameState.found_straw_hat:
			continue
		if it.interact_id == "bike" and bike_mode:
			continue
		var d := global_position.distance_to(it.global_position)
		if d <= it.interact_radius and d < best_d:
			best = it
			best_d = d
	if best != nearest_interactable:
		nearest_interactable = best
		nearest_interactable_changed.emit(best)
