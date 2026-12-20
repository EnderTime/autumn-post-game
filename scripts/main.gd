extends Node

var world_builder: WorldBuilder
var player: CatCyclist
var ui: GameUI
var viewport_container: SubViewportContainer
var sub_viewport: SubViewport
var _exec_running: bool = false

const TP_SPOTS := {
	"town": [Vector3(0.0, 0.0, 33.2), 0.0],
	"红叶镇": [Vector3(0.0, 0.0, 33.2), 0.0],
	"post": [Vector3(0.0, 0.0, 34.5), 180.0],
	"邮局": [Vector3(0.0, 0.0, 34.5), 180.0],
	"bear": [Vector3(0.0, 0.0, 34.8), 180.0],
	"熊局长": [Vector3(0.0, 0.0, 34.8), 180.0],
	"bakery": [Vector3(-6.2, 0.0, 33.8), 90.0],
	"面包房": [Vector3(-6.2, 0.0, 33.8), 90.0],
	"rabbit": [Vector3(-6.2, 0.0, 33.8), 90.0],
	"兔婶婶": [Vector3(-6.2, 0.0, 33.8), 90.0],
	"bridge_e": [Vector3(8.5, 0.0, 19.2), 0.0],
	"东桥": [Vector3(8.5, 0.0, 19.2), 0.0],
	"bridge_w": [Vector3(-16.0, 0.0, 19.0), 0.0],
	"西桥": [Vector3(-16.0, 0.0, 19.0), 0.0],
	"hat": [Vector3(13.8, 0.0, 4.6), 0.0],
	"草帽": [Vector3(13.8, 0.0, 4.6), 0.0],
	"dog": [Vector3(18.5, 0.0, -11.5), -90.0],
	"阿木": [Vector3(18.5, 0.0, -11.5), -90.0],
	"valley": [Vector3(18.5, 0.0, -11.5), -90.0],
	"金穗谷": [Vector3(18.5, 0.0, -11.5), -90.0],
	"squirrel": [Vector3(24.0, 0.0, -19.5), -160.0],
	"松鼠奶奶": [Vector3(24.0, 0.0, -19.5), -160.0],
	"hill": [Vector3(-25.8, 0.0, -16.8), 42.0],
	"山坡": [Vector3(-25.8, 0.0, -16.8), 42.0],
	"fox": [Vector3(-39.5, 0.0, -31.0), 42.0],
	"阿松": [Vector3(-39.5, 0.0, -31.0), 42.0],
	"forest": [Vector3(-39.5, 0.0, -31.0), 42.0],
	"雾松林": [Vector3(-39.5, 0.0, -31.0), 42.0],
}

func _ready() -> void:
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

	ui = GameUI.new()
	add_child(ui)
	ui.bind_world(player, world_builder, sub_viewport)
	ui.start_game_clicked.connect(_on_start_game)
	ui.restart_game_clicked.connect(_on_restart_game)
	ui.command_submitted.connect(_on_command_submitted)

	GameState.is_ui_blocking = true

	# Support startup CLI command injection: godot --path . -- --exec="cmd1; cmd2; ..."
	var user_args := OS.get_cmdline_user_args()
	for arg in user_args:
		if arg.begins_with("--exec="):
			var script_str := arg.substr(7)
			player.lock_mouse_enabled = false # don't trap mouse during automated CLI test runs
			_run_cli_sequence(script_str)
			return
		elif arg.begins_with("--cmd="):
			var script_str := arg.substr(6)
			player.lock_mouse_enabled = false
			_run_cli_sequence(script_str)
			return

func _process(delta: float) -> void:
	if ui != null and ui.title_overlay.visible and player != null and not _exec_running:
		player.cam_yaw = lerp_angle(player.cam_yaw, PI + sin(Time.get_ticks_msec() * 0.00035) * 0.30, delta * 2.5)
		player.cam_pitch = -20.0

func _on_start_game() -> void:
	GameState.reset_game()
	player.reset_spawn()
	GameState.is_ui_blocking = false

func _on_restart_game() -> void:
	GameState.reset_game()
	player.reset_spawn()
	ui.close_all_overlays()
	ui.title_overlay.visible = false
	ui.hud_root.visible = true
	GameState.is_ui_blocking = false

func _on_command_submitted(cmd_line: String) -> void:
	await _exec_single_command(cmd_line)

func _run_cli_sequence(script_str: String) -> void:
	_exec_running = true
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.45).timeout
	var parts := script_str.split(";", false)
	for raw in parts:
		var cmd := raw.strip_edges()
		if cmd != "":
			print("[CLI] > ", cmd)
			await _exec_single_command(cmd)
	_exec_running = false

func _exec_single_command(raw_line: String) -> void:
	var line := raw_line.strip_edges()
	if line.begins_with("/"):
		line = line.substr(1).strip_edges()
	if line == "":
		return
	var tokens := line.split(" ", false)
	var cmd := tokens[0].to_lower()
	var args := tokens.slice(1)

	match cmd:
		"help":
			GameState.toast_requested.emit("命令: /tp <地点>, /time, /speed, /give, /bubble, /cam, /shot, /ui, /touch, /pos")
			print("Commands: help, tp, time, speed, give, bubble, cam, shot, wait, ui, touch, gamma, sens, mouselock, interact, ending, pos, quit")
		"pos":
			var p := player.global_position
			var msg := "POS: (%.1f, %.1f, %.1f) yaw=%.1f°" % [p.x, p.y, p.z, rad_to_deg(player.yaw)]
			print(msg)
			GameState.toast_requested.emit(msg)
		"tp":
			if args.is_empty():
				GameState.toast_requested.emit("传送点: bear, bakery, bridge_e, bridge_w, hat, dog, squirrel, hill, fox")
				return
			var key: String = args[0]
			if TP_SPOTS.has(key) or TP_SPOTS.has(key.to_lower()):
				var spot: Array = TP_SPOTS[key] if TP_SPOTS.has(key) else TP_SPOTS[key.to_lower()]
				player.teleport_to(spot[0], spot[1])
				player.cam_manual_mode = false
				GameState.toast_requested.emit("已传送至：%s" % key)
			elif args.size() >= 2 and args[0].is_valid_float() and args[1].is_valid_float():
				var tx := float(args[0])
				var tz := float(args[1]) if args.size() == 2 else float(args[2])
				player.teleport_to(Vector3(tx, 0.0, tz), rad_to_deg(player.yaw))
				GameState.toast_requested.emit("已传送至 (%.1f, %.1f)" % [tx, tz])
			else:
				GameState.toast_requested.emit("未知传送点：" + key)
		"time":
			if args.is_empty():
				return
			var val := args[0].to_lower()
			var t := -1.0
			match val:
				"morning", "清晨": t = 0.05
				"noon", "正午": t = 0.40
				"afternoon", "午后": t = 0.68
				"dusk", "暮色": t = 0.92
				_:
					if val.is_valid_float():
						t = clampf(float(val), 0.0, 1.0)
			if t >= 0.0:
				GameState.target_time_progress = t
				GameState.time_progress = t
				GameState.state_changed.emit()
				GameState.toast_requested.emit("时间已切换至 %s %s" % [GameState.get_period_label(), GameState.get_clock_text()])
		"speed":
			if args.size() >= 1 and args[0].is_valid_float():
				player.max_speed = clampf(float(args[0]), 2.0, 30.0)
				GameState.toast_requested.emit("默认骑行速度已设为 %.1f" % player.max_speed)
		"gamma":
			if args.size() >= 1 and args[0].is_valid_float():
				GameState.gamma_brightness = clampf(float(args[0]), 0.5, 1.6)
				GameState.settings_changed.emit()
		"sens":
			if args.size() >= 1 and args[0].is_valid_float():
				GameState.mouse_sensitivity = clampf(float(args[0]), 0.2, 3.0)
				GameState.settings_changed.emit()
		"touch":
			if args.is_empty():
				return
			match args[0].to_lower():
				"auto": GameState.touch_mode = 0
				"on", "show": GameState.touch_mode = 1
				"off", "hide": GameState.touch_mode = 2
			GameState.settings_changed.emit()
		"mouselock":
			if args.size() >= 1:
				player.lock_mouse_enabled = args[0].to_lower() in ["on", "true", "1"]
		"give":
			if args.is_empty():
				return
			match args[0].to_lower():
				"bag":
					GameState.got_morning_bag = true
					GameState.add_item("morning_paper", "《秋日早报》", "送往金穗谷 · 柴犬阿木", "报纸")
					GameState.add_item("grandma_letter", "孙子的家书", "送往金穗谷 · 松鼠奶奶", "信件")
					GameState.add_item("hunter_postcard", "旧友明信片", "送往雾松林 · 狐狸猎户阿松", "明信片")
				"cake":
					GameState.got_chestnut_cake = true
					GameState.add_item("chestnut_cake", "桂花烤板栗", "送往金穗谷 · 松鼠奶奶", "捎带")
				"hat":
					GameState.found_straw_hat = true
					GameState.add_item("straw_hat", "阿木的草帽", "还给金穗谷 · 柴犬阿木", "拾物")
				"replies":
					GameState.got_squirrel_reply = true
					GameState.got_fox_reply = true
					GameState.add_item("reply_squirrel", "松鼠奶奶的回信", "带回红叶镇邮局寄出", "回信")
					GameState.add_item("reply_fox", "阿松的回信与松果", "带回红叶镇邮局寄出", "回信")
				"all":
					GameState.got_morning_bag = true
					GameState.got_chestnut_cake = true
					GameState.found_straw_hat = true
					GameState.got_squirrel_reply = true
					GameState.got_fox_reply = true
			GameState.state_changed.emit()
			GameState.toast_requested.emit("已发放调试道具：" + args[0])
		"bubble":
			if args.size() >= 2:
				var tid: String = args[0]
				var txt := " ".join(args.slice(1))
				GameState.emit_bubble(tid, txt, 4.0)
			elif args.size() == 1:
				GameState.emit_bubble("player", args[0], 4.0)
		"cam":
			if args.size() >= 2 and args[0].is_valid_float() and args[1].is_valid_float():
				var d := float(args[2]) if args.size() >= 3 and args[2].is_valid_float() else player.cam_dist
				player.set_cam_angles(float(args[0]), float(args[1]), d)
		"ui":
			if args.is_empty():
				return
			match args[0].to_lower():
				"title":
					ui.close_all_overlays()
					ui.title_overlay.visible = true
					ui.hud_root.visible = false
					GameState.is_ui_blocking = true
				"play":
					ui.close_all_overlays()
					ui.title_overlay.visible = false
					ui.hud_root.visible = true
					if GameState.phase == GameState.Phase.INTRO:
						GameState.reset_game()
					GameState.is_ui_blocking = false
				"close":
					ui.close_all_overlays()
				"map":
					ui.close_all_overlays()
					ui._toggle_map()
				"bag":
					ui.close_all_overlays()
					ui._toggle_bag()
				"pause":
					ui.close_all_overlays()
					ui.toggle_pause()
				"settings":
					ui.close_all_overlays()
					ui.open_settings()
				"chat":
					ui.close_all_overlays()
					ui.open_chat()
		"interact":
			if player.nearest_interactable != null:
				player.trigger_interact_target(player.nearest_interactable)
		"dismount":
			player.dismount()
		"mount":
			player.mount_bike()
		"sprint":
			if args.size() >= 1:
				var on := args[0].to_lower() in ["on", "true", "1"]
				player.touch_sprint = on
				ui.touch_controls._sprint_held = on
				ui.touch_controls.queue_redraw()
		"audit":
			world_builder._audit_road_clearance()
		"ending":
			GameState.ending_requested.emit()
		"wait":
			var sec := float(args[0]) if args.size() >= 1 and args[0].is_valid_float() else 0.3
			await get_tree().create_timer(sec).timeout
		"shot":
			var sname: String = args[0] if args.size() >= 1 else "debug_shot"
			DirAccess.make_dir_recursive_absolute("res://tmp")
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			if img != null:
				var sp := "res://tmp/%s.png" % sname
				img.save_png(sp)
				print("SAVED_SHOT: ", sp)
		"quit":
			get_tree().quit(0)
		_:
			GameState.toast_requested.emit("未知命令 /%s，输入 /help 查看列表" % cmd)
			print("Unknown command: ", cmd)
