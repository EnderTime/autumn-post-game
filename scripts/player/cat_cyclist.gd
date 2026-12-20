class_name CatCyclist
extends Node3D

signal bell_rung(world_pos: Vector3)
signal nearest_interactable_changed(inter: Interactable)

@export var max_speed: float = 10.5
@export var sprint_speed: float = 14.5
@export var accel: float = 14.0
@export var brake_decel: float = 18.0
@export var coast_decel: float = 5.5
@export var steer_rate: float = 2.55

var speed: float = 0.0
var yaw: float = 0.0 # 0 = facing -Z (North)
var steer_angle: float = 0.0
var hop_y: float = 0.0
var hop_vel: float = 0.0
var crank_angle: float = 0.0
var wheel_angle: float = 0.0
var _anim_t: float = 0.0
var _bell_cooldown: float = 0.0
var _last_pos: Vector3

# References inside cat_cyclist.glb
var visual_root: Node3D
var wheel_front: Node3D
var wheel_rear: Node3D
var handlebar: Node3D
var crank: Node3D
var rider_body: Node3D
var scarf_tail: Node3D
var cat_tail: Node3D
var tire_particles: CPUParticles3D
var headlight_light: OmniLight3D

# Camera
var cam_pivot: Node3D
var cam: Camera3D
var cam_yaw_offset: float = 0.0
var _dragging_cam: bool = false

# World hooks set by WorldBuilder
var colliders: Array[Dictionary] = [] # {pos: Vector2, r: float}
var interactables: Array[Interactable] = []
var nearest_interactable: Interactable = null

func _ready() -> void:
	var model_scene: PackedScene = load("res://assets/models/cat_cyclist.glb")
	visual_root = model_scene.instantiate()
	add_child(visual_root)
	_enforce_nearest_textures(visual_root)

	wheel_front = _find_node_recursive(visual_root, "WheelFront")
	wheel_rear = _find_node_recursive(visual_root, "WheelRear")
	handlebar = _find_node_recursive(visual_root, "Handlebar")
	crank = _find_node_recursive(visual_root, "Crank")
	rider_body = _find_node_recursive(visual_root, "RiderBody")
	scarf_tail = _find_node_recursive(visual_root, "ScarfTail")
	cat_tail = _find_node_recursive(visual_root, "CatTail")

	# Cozy bicycle headlight glow (warms up nicely at dusk!)
	headlight_light = OmniLight3D.new()
	headlight_light.position = Vector3(0.0, 0.95, -0.9)
	headlight_light.light_color = Color(1.0, 0.85, 0.56)
	headlight_light.light_energy = 0.35
	headlight_light.omni_range = 10.0
	add_child(headlight_light)

	# Rear tire autumn leaf/dust puffs
	tire_particles = CPUParticles3D.new()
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

	# Setup smooth third-person follow camera
	cam_pivot = Node3D.new()
	cam_pivot.top_level = true
	add_child(cam_pivot)

	cam = Camera3D.new()
	cam.fov = 52.0
	cam.near = 0.2
	cam.far = 260.0
	cam.position = Vector3(0.0, 5.2, 8.6)
	cam.rotation_degrees = Vector3(-24.0, 0.0, 0.0)
	cam_pivot.add_child(cam)

	reset_spawn()

func reset_spawn() -> void:
	var spawn_x := 0.0
	var spawn_z := 33.2
	var spawn_y := TerrainHeight.surface_height(spawn_x, spawn_z)
	global_position = Vector3(spawn_x, spawn_y, spawn_z)
	_last_pos = global_position
	yaw = 0.0
	speed = 0.0
	steer_angle = 0.0
	hop_y = 0.0
	hop_vel = 0.0
	cam_yaw_offset = 0.0
	rotation = Vector3(0.0, yaw, 0.0)
	if cam_pivot != null:
		cam_pivot.global_position = global_position + Vector3(0.0, 1.3, 0.0)
		cam_pivot.rotation = Vector3(0.0, yaw + cam_yaw_offset, 0.0)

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

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging_cam = mb.pressed
	elif event is InputEventMouseMotion and _dragging_cam and not GameState.is_ui_blocking:
		var mm := event as InputEventMouseMotion
		cam_yaw_offset -= mm.relative.x * 0.0065

func _process(delta: float) -> void:
	_anim_t += delta
	_bell_cooldown = maxf(0.0, _bell_cooldown - delta)

	# Warm up bike headlight as dusk approaches
	headlight_light.light_energy = lerpf(0.25, 2.8, clampf((GameState.time_progress - 0.55) / 0.45, 0.0, 1.0))

	if GameState.is_ui_blocking:
		speed = move_toward(speed, 0.0, coast_decel * 2.0 * delta)
		_update_visual_animations(delta)
		_update_camera(delta)
		return

	# Read movement input
	var fwd := Input.get_axis("move_back", "move_forward")
	var turn := Input.get_axis("turn_right", "turn_left") # positive = left (+Y)
	var is_sprint := Input.is_action_pressed("sprint")

	if Input.is_action_pressed("cam_left"):
		cam_yaw_offset += 1.9 * delta
	if Input.is_action_pressed("cam_right"):
		cam_yaw_offset -= 1.9 * delta

	var target_max := sprint_speed if is_sprint else max_speed
	if fwd > 0.05:
		speed = move_toward(speed, target_max * fwd, accel * delta)
	elif fwd < -0.05:
		speed = move_toward(speed, -4.2 * absf(fwd), brake_decel * delta)
	else:
		speed = move_toward(speed, 0.0, coast_decel * delta)

	# Gentle steering that works nicely even at slow speeds
	var steer_factor := clampf(absf(speed) / 3.2, 0.38, 1.0)
	if speed < -0.2:
		steer_factor = -steer_factor * 0.75
	yaw += turn * steer_rate * steer_factor * delta
	steer_angle = lerpf(steer_angle, turn * 0.38, 9.0 * delta)

	# Gentle automatic camera recenter when pedaling
	if absf(speed) > 1.2 and not _dragging_cam and not Input.is_action_pressed("cam_left") and not Input.is_action_pressed("cam_right"):
		cam_yaw_offset = lerpf(cam_yaw_offset, 0.0, 0.9 * delta)

	# Move along forward vector (-Z local)
	var forward_vec := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var next_pos := global_position + forward_vec * speed * delta

	# Keep gently inside the picturesque valley bowl
	next_pos.x = clampf(next_pos.x, -56.0, 56.0)
	next_pos.z = clampf(next_pos.z, -46.0, 52.0)

	# Soft shallow-stream wading slowdown (encourages using the wooden bridges!)
	if TerrainHeight.is_in_stream_water(next_pos.x, next_pos.z):
		speed = clampf(speed, -2.5, 4.2)

	# Gentle circle collision pushout against buildings/trees/rocks
	var p2 := Vector2(next_pos.x, next_pos.z)
	for col in colliders:
		var cpos: Vector2 = col["pos"]
		var min_d: float = col["r"] + 0.65
		var diff := p2 - cpos
		var d := diff.length()
		if d < min_d and d > 0.0001:
			p2 = cpos + diff / d * min_d
			speed *= 0.88
	next_pos.x = p2.x
	next_pos.z = p2.y

	# Track riding distance
	GameState.distance_m += Vector2(next_pos.x - _last_pos.x, next_pos.z - _last_pos.z).length()
	_last_pos = next_pos

	# Cute bicycle bell + hop on Space!
	if Input.is_action_just_pressed("bell") and _bell_cooldown <= 0.0:
		_bell_cooldown = 0.45
		GameState.bells_rung += 1
		AudioManager.play_sfx("bell", -3.0, randf_range(0.97, 1.05))
		bell_rung.emit(global_position)
		if hop_y <= 0.01:
			hop_vel = 3.8
			AudioManager.play_sfx("hop", -9.0, 1.15)

	# Hop physics
	if hop_y > 0.0 or hop_vel > 0.0:
		hop_y += hop_vel * delta
		hop_vel -= 16.0 * delta
		if hop_y <= 0.0:
			hop_y = 0.0
			hop_vel = 0.0

	# Stick smoothly to terrain / wooden bridge height
	var ground_y := TerrainHeight.surface_height(next_pos.x, next_pos.z)
	global_position = Vector3(next_pos.x, ground_y + hop_y, next_pos.z)

	# Smooth pitch/roll aligned with ground normal + playful turning lean
	var nrm := TerrainHeight.surface_normal(next_pos.x, next_pos.z)
	var right_vec := Vector3(cos(yaw), 0.0, -sin(yaw))
	var pitch_target := clampf(-asin(clampf(nrm.dot(forward_vec), -0.5, 0.5)), -0.35, 0.35)
	var roll_slope := clampf(asin(clampf(nrm.dot(right_vec), -0.5, 0.5)), -0.25, 0.25)
	var turn_lean := turn * clampf(absf(speed) / 10.0, 0.0, 1.0) * 0.16
	rotation.x = lerpf(rotation.x, pitch_target, 9.0 * delta)
	rotation.y = yaw
	rotation.z = lerpf(rotation.z, roll_slope + turn_lean, 9.0 * delta)

	# Check nearest interactable
	_update_nearest_interactable()
	if Input.is_action_just_pressed("interact") and nearest_interactable != null:
		nearest_interactable.trigger()

	_update_visual_animations(delta)
	_update_camera(delta)

func _update_visual_animations(delta: float) -> void:
	# Spin bicycle wheels & pedals proportional to forward speed!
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

	# Cute rider pedaling bounce & wind flutter!
	var spd_norm := clampf(absf(speed) / max_speed, 0.0, 1.3)
	if rider_body != null:
		rider_body.rotation.x = lerpf(rider_body.rotation.x, -spd_norm * 0.12, 6.0 * delta)
		rider_body.rotation.z = sin(_anim_t * 6.5) * 0.035 * spd_norm
	if scarf_tail != null:
		scarf_tail.rotation.x = 0.08 + spd_norm * 0.28 + sin(_anim_t * (5.0 + spd_norm * 10.0)) * (0.12 + 0.14 * spd_norm)
		scarf_tail.rotation.y = sin(_anim_t * 7.2) * (0.16 + 0.18 * spd_norm)
	if cat_tail != null:
		cat_tail.rotation.y = sin(_anim_t * 4.2) * (0.28 + 0.15 * spd_norm)
		cat_tail.rotation.x = sin(_anim_t * 2.5) * 0.08

	tire_particles.emitting = absf(speed) > 2.2 and hop_y <= 0.05

func _update_camera(delta: float) -> void:
	var target_pivot := global_position + Vector3(0.0, 1.45, 0.0)
	cam_pivot.global_position = cam_pivot.global_position.lerp(target_pivot, 7.5 * delta)
	var desired_yaw := yaw + cam_yaw_offset
	cam_pivot.rotation.y = lerp_angle(cam_pivot.rotation.y, desired_yaw, 5.2 * delta)
	# Gentle dynamic zoom-out at fast speed
	var spd_t := clampf(absf(speed) / sprint_speed, 0.0, 1.0)
	cam.position = cam.position.lerp(Vector3(0.0, lerpf(5.0, 5.7, spd_t), lerpf(8.3, 9.8, spd_t)), 4.0 * delta)

func _update_nearest_interactable() -> void:
	var best: Interactable = null
	var best_d := 999.0
	for it in interactables:
		if it.interact_id == "straw_hat" and GameState.found_straw_hat:
			continue
		var d := global_position.distance_to(it.global_position)
		if d <= it.interact_radius and d < best_d:
			best = it
			best_d = d
	if best != nearest_interactable:
		nearest_interactable = best
		nearest_interactable_changed.emit(best)
