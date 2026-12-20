extends Node

var world_builder: WorldBuilder
var player: CatCyclist
var ui: GameUI
var viewport_container: SubViewportContainer
var sub_viewport: SubViewport

func _ready() -> void:
	# Dual-resolution *A Short Hike* magic:
	# 3D world renders inside a 640x360 SubViewport scaled with NEAREST filter!
	viewport_container = SubViewportContainer.new()
	viewport_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport_container.stretch = true
	viewport_container.stretch_shrink = 2
	viewport_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(viewport_container)

	sub_viewport = SubViewport.new()
	sub_viewport.handle_input_locally = false
	sub_viewport.snap_2d_transforms_to_pixel = true
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(sub_viewport)

	world_builder = WorldBuilder.new()
	sub_viewport.add_child(world_builder)

	player = CatCyclist.new()
	sub_viewport.add_child(player)
	player.colliders = world_builder.colliders
	player.interactables = world_builder.interactables

	# Native crisp Simplified Chinese UI layer on top!
	ui = GameUI.new()
	add_child(ui)
	ui.bind_player(player)
	ui.start_game_clicked.connect(_on_start_game)
	ui.restart_game_clicked.connect(_on_restart_game)

	# Keep camera gently showcasing Maple Town while on title screen
	GameState.is_ui_blocking = true

	# Optional screenshot verification mode: godot --path . -- --verify-shots
	if "--verify-shots" in OS.get_cmdline_user_args():
		_run_verify_shots()

func _process(delta: float) -> void:
	if ui != null and ui.title_overlay.visible and player != null:
		# Gentle showcase orbit showing cat cyclist, post office & autumn town!
		player.cam_yaw_offset = sin(Time.get_ticks_msec() * 0.00035) * 0.35 + 2.65
		player.cam_pivot.rotation.y = lerp_angle(player.cam_pivot.rotation.y, player.yaw + player.cam_yaw_offset, delta * 2.0)

func _run_verify_shots() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	DirAccess.make_dir_recursive_absolute("res://tmp")
	await _save_shot("res://tmp/shot_title.png")

	# Enter gameplay view facing Bear Postmaster & Post Office
	ui.title_overlay.visible = false
	ui.hud_root.visible = true
	_on_start_game()
	player.global_position = Vector3(0.0, TerrainHeight.surface_height(0.0, 33.2), 33.2)
	player.yaw = 0.0
	player.cam_yaw_offset = 0.0
	await get_tree().create_timer(0.45).timeout
	await _save_shot("res://tmp/shot_town.png")

	# Turn to face Post Office & Bear
	player.yaw = PI
	player.cam_yaw_offset = 0.15
	player.cam_pivot.rotation.y = PI + 0.15
	await get_tree().create_timer(0.45).timeout
	await _save_shot("res://tmp/shot_post_office.png")

	# Show East bridge & Golden Valley
	player.global_position = Vector3(8.5, TerrainHeight.surface_height(8.5, 16.5), 16.5)
	player.yaw = -0.15
	player.cam_yaw_offset = 0.0
	player.cam_pivot.global_position = player.global_position + Vector3(0, 1.45, 0)
	player.cam_pivot.rotation.y = -0.15
	GameState.target_time_progress = 0.42
	GameState.time_progress = 0.42
	await get_tree().create_timer(0.45).timeout
	await _save_shot("res://tmp/shot_bridge.png")

	# Show Misty Pine Forest & Red Fox at Golden Afternoon / Dusk
	player.global_position = Vector3(-24.5, TerrainHeight.surface_height(-24.5, -16.5), -16.5)
	player.yaw = 0.72
	player.cam_yaw_offset = 0.0
	player.cam_pivot.global_position = player.global_position + Vector3(0, 1.45, 0)
	player.cam_pivot.rotation.y = 0.72
	GameState.target_time_progress = 0.88
	GameState.time_progress = 0.88
	await get_tree().create_timer(0.55).timeout
	await _save_shot("res://tmp/shot_forest_dusk.png")

	# Show Hand-drawn Autumn Map
	ui._toggle_map()
	await get_tree().create_timer(0.25).timeout
	await _save_shot("res://tmp/shot_map.png")
	ui._toggle_map()

	# Show Dialogue box with Bear Postmaster
	GameState.interact_bear()
	await get_tree().create_timer(0.85).timeout
	await _save_shot("res://tmp/shot_dialogue.png")
	ui._advance_dialogue()
	ui.dlg_active = false
	ui.dlg_panel.visible = false
	GameState.is_ui_blocking = false

	# Show Illustrated Letter Reader
	GameState.letter_requested.emit(
		"给金穗谷奶奶的信",
		"落款：在南城念书的小栗",
		"奶奶：\n　　这几天南城也终于凉下来了，街角开了一家卖糖炒栗子的小摊，可是怎么闻也没有您和兔婶婶烤的桂花板栗香。\n　　听说山谷里的银杏又全黄啦，等下个月放假，我就坐早班小火车回来陪您晒太阳、扫门口的红叶。\n　　晚上风大，记得早点进屋戴上紫色披肩哦。",
		"秋",
		Callable()
	)
	await get_tree().create_timer(0.25).timeout
	await _save_shot("res://tmp/shot_letter.png")

	print("VERIFY_SHOTS_COMPLETE")
	get_tree().quit(0)

func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(path)
		print("SAVED_SHOT: ", path, " ", img.get_width(), "x", img.get_height())

func _on_start_game() -> void:
	GameState.reset_game()
	player.reset_spawn()
	GameState.is_ui_blocking = false

func _on_restart_game() -> void:
	GameState.reset_game()
	player.reset_spawn()
	GameState.is_ui_blocking = false
	if ui.title_overlay.visible:
		ui.title_overlay.visible = false
	ui.hud_root.visible = true
