class_name GameUI
extends CanvasLayer

signal start_game_clicked
signal restart_game_clicked
signal continue_roam_clicked
signal command_submitted(cmd_line: String)

var ui_font: SystemFont
var player: CatCyclist
var bubble_layer: BubbleLayer
var touch_controls: TouchControls

const C_PAPER := Color(0.98, 0.94, 0.86, 0.96)
const C_PAPER_DIM := Color(0.95, 0.90, 0.79, 0.94)
const C_INK := Color(0.26, 0.17, 0.11)
const C_INK_SOFT := Color(0.46, 0.34, 0.24)
const C_ACCENT := Color(0.78, 0.33, 0.20)
const C_GOLD := Color(0.92, 0.68, 0.22)
const C_BORDER := Color(0.36, 0.23, 0.14)

# Panels
var title_overlay: Control
var hud_root: Control
var clock_label: Label
var region_label: Label
var obj_label: Label
var compass_label: Label
var interact_btn: Button
var toast_pill: PanelContainer
var toast_label: Label
var controls_pill: PanelContainer
var bell_pop_label: Label
var alt_hint_pill: PanelContainer
var gear_btn: Button
var chat_btn: Button
var title_foot_lbl: Label
var dlg_next_hint_lbl: Label
var letter_close_btn: Button
var map_hint_lbl: Label
var bag_tip_lbl: Label
var pause_controls_lbl: Label
var map_close_btn: Button
var bag_close_btn: Button
var _last_mobile_ui: int = -1

# Chat bar
var chat_panel: PanelContainer
var chat_input: LineEdit
var chat_active: bool = false

# Pause & Settings
var pause_overlay: Control
var pause_active: bool = false
var settings_overlay: Control
var settings_active: bool = false
var sens_val_lbl: Label
var gamma_val_lbl: Label
var master_val_lbl: Label
var bgm_val_lbl: Label
var sfx_val_lbl: Label
var touch_mode_btn: Button

# Dialogue
var dlg_panel: PanelContainer
var dlg_speaker_label: Label
var dlg_text_label: Label
var dlg_lines: Array = []
var dlg_idx: int = 0
var dlg_species: String = "cat"
var dlg_callback: Callable
var dlg_full_text: String = ""
var dlg_shown_chars: float = 0.0
var dlg_last_blip: int = 0
var dlg_active: bool = false

# Letter reader
var letter_overlay: Control
var letter_title_lbl: Label
var letter_body_lbl: Label
var letter_sender_lbl: Label
var letter_stamp_lbl: Label
var letter_callback: Callable
var letter_active: bool = false

# Map & Bag & Ending
var map_overlay: Control
var map_canvas: MapCanvas
var map_active: bool = false

var bag_overlay: Control
var bag_list_vbox: VBoxContainer
var bag_active: bool = false

var ending_overlay: Control
var ending_stats_lbl: Label
var ending_active: bool = false

var _toast_timer: float = 0.0
var _bell_pop_timer: float = 0.0

func _ready() -> void:
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC", "PingFang SC"])
	ui_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY

	bubble_layer = BubbleLayer.new()
	bubble_layer.ui_font = ui_font
	add_child(bubble_layer)

	touch_controls = TouchControls.new()
	touch_controls.set_font(ui_font)
	add_child(touch_controls)

	_build_hud()
	_build_title_overlay()
	_build_chat_bar()
	_build_dialogue_box()
	_build_letter_overlay()
	_build_map_overlay()
	_build_bag_overlay()
	_build_pause_overlay()
	_build_settings_overlay()
	_build_ending_overlay()
	# Ensure speech bubbles draw above HUD chrome (except modal overlays), and touch buttons on top of HUD
	move_child(bubble_layer, hud_root.get_index() + 1)
	move_child(touch_controls, bubble_layer.get_index() + 1)

	GameState.state_changed.connect(_refresh_hud)
	GameState.dialogue_requested.connect(_open_dialogue)
	GameState.letter_requested.connect(_open_letter)
	GameState.toast_requested.connect(_show_toast)
	GameState.ending_requested.connect(_open_ending)

	_refresh_hud()

func bind_world(p: CatCyclist, wb: WorldBuilder, svp: SubViewport) -> void:
	player = p
	bubble_layer.player = p
	bubble_layer.world_builder = wb
	bubble_layer.sub_viewport = svp
	touch_controls.player = p
	player.bell_rung.connect(_on_bell_rung)
	player.nearest_interactable_changed.connect(_on_nearest_changed)
	player.mode_changed.connect(func(is_riding: bool):
		touch_controls.set_riding_label(is_riding)
		_refresh_platform_copy(true)
	)
	player.npc_interacted.connect(func(npc_id: String):
		wb.set_npc_talk_target(npc_id, player.global_position)
	)
	bubble_layer.interactable_clicked.connect(func(inter: Interactable):
		player.trigger_interact_target(inter)
	)
	GameState.settings_changed.connect(func(): _refresh_platform_copy(true))
	_refresh_platform_copy(true)

func is_mobile_ui() -> bool:
	return touch_controls != null and touch_controls.should_show_touch()

func _refresh_platform_copy(force: bool = false) -> void:
	var mob := is_mobile_ui()
	var flag := 1 if mob else 0
	if not force and flag == _last_mobile_ui:
		return
	_last_mobile_ui = flag
	if chat_btn != null:
		chat_btn.text = "聊天" if mob else "聊天 [T]"
	if title_foot_lbl != null:
		title_foot_lbl.text = "左下方向键滑按 · 右侧拖屏转视角 · 点击气泡交互" if mob else "鼠标转视角 · Alt 呼出鼠标 · F 下车 · T 聊天 · Esc 设置"
	if dlg_next_hint_lbl != null:
		dlg_next_hint_lbl.text = "点击继续 ▸" if mob else "按 [E] / 空格 / 点击 继续 ▸"
	if letter_close_btn != null:
		letter_close_btn.text = "轻轻折好信纸" if mob else "轻轻折好信纸 [E]"
	if map_hint_lbl != null:
		map_hint_lbl.text = "红圈为当前目标" if mob else "按 [M] 关闭 · 红圈为当前目标"
	if bag_tip_lbl != null:
		bag_tip_lbl.text = "点击下方按钮关闭" if mob else "按 [J] / [Tab] 关闭"
	if pause_controls_lbl != null:
		if mob:
			pause_controls_lbl.text = "操作说明（触控模式）：\n左下方向键支持按住滑动转向  ·  右侧滑动屏幕旋转视角\n点击角色/物品气泡交互  ·  长按「加速」触发冲刺  ·  点击「下车/上车」切换步行"
		else:
			pause_controls_lbl.text = "操作说明（键鼠模式）：\nWASD 骑行/行走 · Shift 加速 · 空格 车铃/小跳 · F 下车/上车\n鼠标转视角 · 长按 Alt 呼出鼠标 · E/点击气泡 交互\nT 聊天/命令 · M 地图 · J 邮袋 · Esc 暂停设置"
	if chat_input != null:
		chat_input.placeholder_text = "输入消息以聊天气泡显示..." if mob else "输入消息以聊天气泡显示，或输入 /help 执行调试命令..."
	if player != null:
		_on_nearest_changed(player.nearest_interactable)

func _make_box_style(bg: Color = C_PAPER, border: Color = C_BORDER, radius: int = 12, bw: int = 3, pad: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.68
	s.content_margin_bottom = pad * 0.68
	s.shadow_color = Color(0.16, 0.09, 0.05, 0.24)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	return s

func _lbl(text: String, sz: int = 18, col: Color = C_INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", ui_font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _btn(text: String, bg: Color = C_ACCENT, fg: Color = C_PAPER, sz: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", ui_font)
	b.add_theme_font_size_override("font_size", sz)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_stylebox_override("normal", _make_box_style(bg, C_BORDER, 10, 3, 12))
	b.add_theme_stylebox_override("hover", _make_box_style(bg.lightened(0.12), C_BORDER, 10, 3, 12))
	b.add_theme_stylebox_override("pressed", _make_box_style(bg.darkened(0.12), C_BORDER, 10, 3, 12))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b

func _any_modal_open() -> bool:
	return title_overlay.visible or dlg_active or letter_active or map_active or bag_active or pause_active or settings_active or chat_active or ending_active

func _sync_ui_block() -> void:
	GameState.is_ui_blocking = _any_modal_open()

func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	add_child(hud_root)

	# Top-left: Gear button (Pause / Settings) + Time & Region pill
	gear_btn = _btn("⚙", C_PAPER, C_INK, 20)
	gear_btn.position = Vector2(18, 17)
	gear_btn.custom_minimum_size = Vector2(46, 44)
	gear_btn.pressed.connect(func(): toggle_pause())
	hud_root.add_child(gear_btn)

	var tl := PanelContainer.new()
	tl.position = Vector2(72, 18)
	tl.add_theme_stylebox_override("panel", _make_box_style(C_PAPER, C_BORDER, 12, 2, 12))
	var tl_h := HBoxContainer.new()
	tl_h.add_theme_constant_override("separation", 10)
	clock_label = _lbl("清晨 08:00", 18, C_INK)
	region_label = _lbl("· 红叶镇", 17, C_ACCENT)
	tl_h.add_child(clock_label)
	tl_h.add_child(region_label)
	tl.add_child(tl_h)
	hud_root.add_child(tl)

	# Top-right: Chat button + Objective & Compass arrow card
	chat_btn = _btn("聊天 [T]", C_PAPER_DIM, C_INK, 15)
	chat_btn.anchor_left = 1.0
	chat_btn.anchor_right = 1.0
	chat_btn.offset_left = -454
	chat_btn.offset_right = -364
	chat_btn.offset_top = 18
	chat_btn.offset_bottom = 60
	chat_btn.pressed.connect(func(): open_chat())
	hud_root.add_child(chat_btn)

	var tr := PanelContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -355
	tr.offset_right = -20
	tr.offset_top = 18
	tr.add_theme_stylebox_override("panel", _make_box_style(C_PAPER, C_BORDER, 12, 2, 12))
	var tr_v := VBoxContainer.new()
	tr_v.add_theme_constant_override("separation", 4)
	var tr_top := HBoxContainer.new()
	tr_top.add_theme_constant_override("separation", 8)
	var tag := _lbl("当前邮务", 14, C_ACCENT)
	compass_label = _lbl("↑ 5m", 14, C_INK_SOFT)
	compass_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	compass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tr_top.add_child(tag)
	tr_top.add_child(compass_label)
	obj_label = _lbl("前往邮局找 熊局长 领取早班邮袋", 15, C_INK)
	obj_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr_v.add_child(tr_top)
	tr_v.add_child(obj_label)
	tr.add_child(tr_v)
	hud_root.add_child(tr)

	# Bottom-center: Clickable Interact prompt button (cleanly lifted above bottom hint bar!)
	interact_btn = _btn("[E] 或点击气泡 · 交谈 熊局长", C_GOLD, C_INK, 16)
	interact_btn.anchor_left = 0.5
	interact_btn.anchor_right = 0.5
	interact_btn.anchor_top = 1.0
	interact_btn.anchor_bottom = 1.0
	interact_btn.offset_left = -165
	interact_btn.offset_right = 165
	interact_btn.offset_top = -114
	interact_btn.offset_bottom = -68
	interact_btn.pressed.connect(func():
		if player != null:
			player.trigger_interact_action()
	)
	interact_btn.visible = false
	hud_root.add_child(interact_btn)

	# Alt cursor mode indicator (shows when holding Alt)
	alt_hint_pill = PanelContainer.new()
	alt_hint_pill.offset_left = 18
	alt_hint_pill.offset_top = 72
	alt_hint_pill.add_theme_stylebox_override("panel", _make_box_style(C_GOLD, C_BORDER, 10, 2, 8))
	alt_hint_pill.add_child(_lbl("🖱 鼠标已呼出（松开 Alt 恢复视角）", 13, C_INK))
	alt_hint_pill.visible = false
	hud_root.add_child(alt_hint_pill)

	# Bottom-right: Cozy key hints (PC only!)
	controls_pill = PanelContainer.new()
	controls_pill.anchor_left = 1.0
	controls_pill.anchor_right = 1.0
	controls_pill.anchor_top = 1.0
	controls_pill.anchor_bottom = 1.0
	controls_pill.offset_left = -530
	controls_pill.offset_right = -16
	controls_pill.offset_top = -58
	controls_pill.offset_bottom = -14
	controls_pill.add_theme_stylebox_override("panel", _make_box_style(Color(0.98, 0.94, 0.86, 0.84), C_BORDER, 10, 2, 8))
	var hint := _lbl("WASD 骑行  Shift 加速  空格 车铃  F 下车  Alt 鼠标  T 聊天  M 地图  Esc 设置", 12, C_INK_SOFT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_pill.add_child(hint)
	hud_root.add_child(controls_pill)

	# Toast notification near top-center
	toast_pill = PanelContainer.new()
	toast_pill.anchor_left = 0.5
	toast_pill.anchor_right = 0.5
	toast_pill.offset_left = -250
	toast_pill.offset_right = 250
	toast_pill.offset_top = 86
	toast_pill.add_theme_stylebox_override("panel", _make_box_style(C_ACCENT, C_BORDER, 14, 2, 10))
	toast_label = _lbl("", 15, C_PAPER)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_pill.add_child(toast_label)
	toast_pill.visible = false
	hud_root.add_child(toast_pill)

	# Floating bell ring note
	bell_pop_label = _lbl("叮铃~ ♪", 24, Color(1.0, 0.94, 0.52))
	bell_pop_label.add_theme_color_override("font_outline_color", C_INK)
	bell_pop_label.add_theme_constant_override("outline_size", 6)
	bell_pop_label.anchor_left = 0.5
	bell_pop_label.anchor_right = 0.5
	bell_pop_label.anchor_top = 0.5
	bell_pop_label.anchor_bottom = 0.5
	bell_pop_label.offset_left = -56
	bell_pop_label.offset_right = 56
	bell_pop_label.offset_top = -120
	bell_pop_label.visible = false
	hud_root.add_child(bell_pop_label)

func _build_title_overlay() -> void:
	title_overlay = Control.new()
	title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title_overlay)

	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.18, 0.10, 0.05, 0.12)
	title_overlay.add_child(scrim)

	var card := PanelContainer.new()
	card.offset_left = 44
	card.offset_right = 474
	card.offset_top = 42
	card.offset_bottom = 342
	card.add_theme_stylebox_override("panel", _make_box_style(Color(0.98, 0.94, 0.85, 0.92), C_BORDER, 18, 4, 22))
	title_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 11)
	var badge := _lbl("· 秋日骑行邮务 Demo ·", 15, C_ACCENT)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title := _lbl("秋风邮路", 52, C_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _lbl("骑着红单车的小黑猫，穿过金穗谷与雾松林\n把清晨的报纸、家书与晚风里的回信一一送达", 15, C_INK_SOFT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var start_b := _btn("开始早班邮路", C_ACCENT, C_PAPER, 22)
	start_b.custom_minimum_size = Vector2(220, 50)
	start_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_b.pressed.connect(func():
		AudioManager.play_sfx("bell", -5.0, 1.04)
		title_overlay.visible = false
		hud_root.visible = true
		start_game_clicked.emit()
	)
	title_foot_lbl = _lbl("鼠标转视角 · Alt 呼出鼠标 · F 下车 · T 聊天 · Esc 设置", 12, C_INK_SOFT)
	title_foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(badge)
	v.add_child(title)
	v.add_child(sub)
	v.add_child(start_b)
	v.add_child(title_foot_lbl)
	card.add_child(v)

func _build_chat_bar() -> void:
	chat_panel = PanelContainer.new()
	chat_panel.anchor_left = 0.5
	chat_panel.anchor_right = 0.5
	chat_panel.anchor_top = 1.0
	chat_panel.anchor_bottom = 1.0
	chat_panel.offset_left = -290
	chat_panel.offset_right = 290
	chat_panel.offset_top = -126
	chat_panel.offset_bottom = -70
	chat_panel.add_theme_stylebox_override("panel", _make_box_style(C_PAPER, C_BORDER, 14, 3, 8))
	chat_panel.visible = false
	add_child(chat_panel)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	chat_input = LineEdit.new()
	chat_input.placeholder_text = "输入消息以聊天气泡显示，或输入 /help 执行调试命令..."
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_input.add_theme_font_override("font", ui_font)
	chat_input.add_theme_font_size_override("font_size", 16)
	chat_input.add_theme_color_override("font_color", C_INK)
	chat_input.add_theme_color_override("font_placeholder_color", C_INK_SOFT)
	var le_bg := StyleBoxFlat.new()
	le_bg.bg_color = Color(1.0, 0.98, 0.94)
	le_bg.border_color = Color(0.62, 0.48, 0.34)
	le_bg.set_border_width_all(1)
	le_bg.set_corner_radius_all(8)
	le_bg.content_margin_left = 10
	le_bg.content_margin_right = 10
	chat_input.add_theme_stylebox_override("normal", le_bg)
	chat_input.add_theme_stylebox_override("focus", le_bg)
	chat_input.text_submitted.connect(_on_chat_submitted)

	var send_b := _btn("发送", C_ACCENT, C_PAPER, 15)
	send_b.pressed.connect(func(): _on_chat_submitted(chat_input.text))
	h.add_child(chat_input)
	h.add_child(send_b)
	chat_panel.add_child(h)

func open_chat() -> void:
	if title_overlay.visible or dlg_active or letter_active or pause_active or settings_active or ending_active:
		return
	if map_active:
		_toggle_map()
	if bag_active:
		_toggle_bag()
	chat_active = true
	chat_panel.visible = true
	controls_pill.visible = false
	chat_input.text = ""
	chat_input.grab_focus()
	_sync_ui_block()

func close_chat() -> void:
	if not chat_active:
		return
	chat_active = false
	chat_panel.visible = false
	controls_pill.visible = true
	chat_input.release_focus()
	_sync_ui_block()

func _on_chat_submitted(raw: String) -> void:
	var txt := raw.strip_edges()
	close_chat()
	if txt == "":
		return
	if txt.begins_with("/"):
		command_submitted.emit(txt.substr(1).strip_edges())
	else:
		AudioManager.play_talk("cat")
		GameState.emit_bubble("player", txt, 3.2)

func _build_dialogue_box() -> void:
	dlg_panel = PanelContainer.new()
	dlg_panel.anchor_left = 0.5
	dlg_panel.anchor_right = 0.5
	dlg_panel.anchor_top = 1.0
	dlg_panel.anchor_bottom = 1.0
	dlg_panel.offset_left = -380
	dlg_panel.offset_right = 380
	dlg_panel.offset_top = -188
	dlg_panel.offset_bottom = -28
	dlg_panel.add_theme_stylebox_override("panel", _make_box_style(C_PAPER, C_BORDER, 16, 4, 20))
	dlg_panel.visible = false
	add_child(dlg_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	var sp_pill := PanelContainer.new()
	sp_pill.add_theme_stylebox_override("panel", _make_box_style(C_ACCENT, C_BORDER, 8, 2, 6))
	dlg_speaker_label = _lbl("熊局长", 18, C_PAPER)
	sp_pill.add_child(dlg_speaker_label)
	dlg_next_hint_lbl = _lbl("按 [E] / 空格 / 点击 继续 ▸", 14, C_INK_SOFT)
	dlg_next_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_next_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(sp_pill)
	top.add_child(dlg_next_hint_lbl)

	dlg_text_label = _lbl("", 19, C_INK)
	dlg_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text_label.custom_minimum_size = Vector2(0, 74)

	v.add_child(top)
	v.add_child(dlg_text_label)
	dlg_panel.add_child(v)

func _build_letter_overlay() -> void:
	letter_overlay = Control.new()
	letter_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	letter_overlay.visible = false
	add_child(letter_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.14, 0.08, 0.04, 0.56)
	letter_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -310
	card.offset_right = 310
	card.offset_top = -220
	card.offset_bottom = 220
	card.add_theme_stylebox_override("panel", _make_box_style(Color(0.99, 0.96, 0.89), Color(0.55, 0.36, 0.22), 14, 4, 28))
	letter_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	var header := HBoxContainer.new()
	letter_title_lbl = _lbl("家书", 24, C_INK)
	letter_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stamp_box := PanelContainer.new()
	stamp_box.add_theme_stylebox_override("panel", _make_box_style(C_ACCENT, Color(0.52, 0.16, 0.10), 22, 2, 8))
	letter_stamp_lbl = _lbl("秋", 18, C_PAPER)
	stamp_box.add_child(letter_stamp_lbl)
	header.add_child(letter_title_lbl)
	header.add_child(stamp_box)

	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 2)
	line.color = Color(0.76, 0.62, 0.44, 0.6)

	letter_body_lbl = _lbl("", 18, C_INK)
	letter_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	letter_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	letter_body_lbl.add_theme_constant_override("line_spacing", 8)

	letter_sender_lbl = _lbl("", 17, C_INK_SOFT)
	letter_sender_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	letter_close_btn = _btn("轻轻折好信纸 [E]", C_ACCENT, C_PAPER, 18)
	letter_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	letter_close_btn.pressed.connect(_close_letter)

	v.add_child(header)
	v.add_child(line)
	v.add_child(letter_body_lbl)
	v.add_child(letter_sender_lbl)
	v.add_child(letter_close_btn)
	card.add_child(v)

func _build_map_overlay() -> void:
	map_overlay = Control.new()
	map_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_overlay.visible = false
	add_child(map_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.14, 0.08, 0.04, 0.5)
	map_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -330
	card.offset_right = 330
	card.offset_top = -280
	card.offset_bottom = 280
	card.add_theme_stylebox_override("panel", _make_box_style(C_PAPER, C_BORDER, 16, 4, 18))
	map_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	var t := _lbl("手绘秋日邮路地图", 22, C_INK)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_hint_lbl = _lbl("按 [M] 关闭  ·  红圈为当前目标", 14, C_INK_SOFT)
	map_close_btn = _btn("关闭", C_ACCENT, C_PAPER, 14)
	map_close_btn.pressed.connect(func(): _toggle_map())
	head.add_child(t)
	head.add_child(map_hint_lbl)
	head.add_child(map_close_btn)

	map_canvas = MapCanvas.new()
	map_canvas.ui_font = ui_font
	map_canvas.custom_minimum_size = Vector2(600, 470)
	v.add_child(head)
	v.add_child(map_canvas)
	card.add_child(v)

func _build_bag_overlay() -> void:
	bag_overlay = Control.new()
	bag_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	bag_overlay.visible = false
	add_child(bag_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.14, 0.08, 0.04, 0.45)
	bag_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -250
	card.offset_right = 250
	card.offset_top = -210
	card.offset_bottom = 210
	card.add_theme_stylebox_override("panel", _make_box_style(C_PAPER, C_BORDER, 16, 4, 20))
	bag_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var t := _lbl("邮袋清单", 24, C_INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bag_tip_lbl = _lbl("按 [J] / [Tab] 关闭", 14, C_INK_SOFT)
	bag_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bag_list_vbox = VBoxContainer.new()
	bag_list_vbox.add_theme_constant_override("separation", 8)
	bag_list_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bag_close_btn = _btn("关闭邮袋", C_ACCENT, C_PAPER, 16)
	bag_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bag_close_btn.pressed.connect(func(): _toggle_bag())
	v.add_child(t)
	v.add_child(bag_list_vbox)
	v.add_child(bag_tip_lbl)
	v.add_child(bag_close_btn)
	card.add_child(v)

func _build_pause_overlay() -> void:
	pause_overlay = Control.new()
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.visible = false
	add_child(pause_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.14, 0.09, 0.05, 0.52)
	pause_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -280
	card.offset_right = 280
	card.offset_top = -220
	card.offset_bottom = 225
	card.add_theme_stylebox_override("panel", _make_box_style(C_PAPER, C_BORDER, 18, 4, 24))
	pause_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 13)
	var title := _lbl("游戏暂停", 30, C_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var resume_b := _btn("继续骑行", C_ACCENT, C_PAPER, 19)
	resume_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume_b.custom_minimum_size = Vector2(220, 44)
	resume_b.pressed.connect(func(): toggle_pause())
	var settings_b := _btn("系统设置", Color(0.36, 0.54, 0.48), C_PAPER, 19)
	settings_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	settings_b.custom_minimum_size = Vector2(220, 44)
	settings_b.pressed.connect(func(): open_settings())
	var restart_b := _btn("重新开始", C_PAPER_DIM, C_INK, 18)
	restart_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restart_b.custom_minimum_size = Vector2(220, 42)
	restart_b.pressed.connect(func():
		pause_active = false
		pause_overlay.visible = false
		restart_game_clicked.emit()
	)
	var ctrl_card := PanelContainer.new()
	ctrl_card.add_theme_stylebox_override("panel", _make_box_style(C_PAPER_DIM, Color(0.60, 0.46, 0.30), 10, 2, 12))
	pause_controls_lbl = _lbl("", 13, C_INK_SOFT)
	pause_controls_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pause_controls_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_controls_lbl.add_theme_constant_override("line_spacing", 5)
	ctrl_card.add_child(pause_controls_lbl)

	v.add_child(title)
	v.add_child(resume_b)
	v.add_child(settings_b)
	v.add_child(restart_b)
	v.add_child(ctrl_card)
	card.add_child(v)

func _add_slider_row(parent: VBoxContainer, label_text: String, min_v: float, max_v: float, step_v: float, init_v: float, fmt_cb: Callable, on_change: Callable) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := _lbl(label_text, 16, C_INK)
	l.custom_minimum_size = Vector2(124, 0)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.value = init_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(180, 24)
	var val_l := _lbl(str(fmt_cb.call(init_v)), 15, C_ACCENT)
	val_l.custom_minimum_size = Vector2(56, 0)
	val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sl.value_changed.connect(func(v: float):
		val_l.text = str(fmt_cb.call(v))
		on_change.call(v)
	)
	row.add_child(l)
	row.add_child(sl)
	row.add_child(val_l)
	parent.add_child(row)
	return val_l

func _build_settings_overlay() -> void:
	settings_overlay = Control.new()
	settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_overlay.visible = false
	add_child(settings_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.14, 0.09, 0.05, 0.56)
	settings_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -260
	card.offset_right = 260
	card.offset_top = -225
	card.offset_bottom = 225
	card.add_theme_stylebox_override("panel", _make_box_style(C_PAPER, C_BORDER, 18, 4, 24))
	settings_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	var title := _lbl("系统设置", 28, C_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	sens_val_lbl = _add_slider_row(v, "视角灵敏度", 0.3, 2.5, 0.1, GameState.mouse_sensitivity,
		func(x): return "%.1fx" % x,
		func(x): GameState.mouse_sensitivity = x; GameState.settings_changed.emit()
	)
	gamma_val_lbl = _add_slider_row(v, "画面亮度/Gamma", 0.7, 1.4, 0.05, GameState.gamma_brightness,
		func(x): return "%.2f" % x,
		func(x): GameState.gamma_brightness = x; GameState.settings_changed.emit()
	)
	master_val_lbl = _add_slider_row(v, "主音量", 0.0, 1.0, 0.05, AudioManager.master_vol,
		func(x): return "%d%%" % int(round(x * 100.0)),
		func(x): AudioManager.master_vol = x; AudioManager.apply_volumes()
	)
	bgm_val_lbl = _add_slider_row(v, "背景音乐", 0.0, 1.0, 0.05, AudioManager.bgm_vol,
		func(x): return "%d%%" % int(round(x * 100.0)),
		func(x): AudioManager.bgm_vol = x; AudioManager.apply_volumes()
	)
	sfx_val_lbl = _add_slider_row(v, "音效音量", 0.0, 1.0, 0.05, AudioManager.sfx_vol,
		func(x): return "%d%%" % int(round(x * 100.0)),
		func(x): AudioManager.sfx_vol = x; AudioManager.apply_volumes()
	)

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 12)
	var t_lbl := _lbl("触控虚拟按键", 16, C_INK)
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	touch_mode_btn = _btn("自动检测", C_PAPER_DIM, C_INK, 15)
	touch_mode_btn.pressed.connect(func():
		GameState.touch_mode = (GameState.touch_mode + 1) % 3
		touch_mode_btn.text = ["自动检测", "强制显示", "强制隐藏"][GameState.touch_mode]
		GameState.settings_changed.emit()
	)
	t_row.add_child(t_lbl)
	t_row.add_child(touch_mode_btn)
	v.add_child(t_row)

	var back_b := _btn("返回并继续", C_ACCENT, C_PAPER, 18)
	back_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back_b.pressed.connect(func():
		settings_active = false
		settings_overlay.visible = false
		pause_active = false
		pause_overlay.visible = false
		_sync_ui_block()
	)
	v.add_child(back_b)
	card.add_child(v)

func toggle_pause() -> void:
	if title_overlay.visible or ending_active:
		return
	if settings_active:
		settings_active = false
		settings_overlay.visible = false
		pause_active = true
		pause_overlay.visible = true
		_sync_ui_block()
		return
	if chat_active:
		close_chat()
		return
	if map_active:
		_toggle_map()
		return
	if bag_active:
		_toggle_bag()
		return
	if dlg_active or letter_active:
		return
	pause_active = not pause_active
	pause_overlay.visible = pause_active
	_sync_ui_block()

func open_settings() -> void:
	pause_active = false
	pause_overlay.visible = false
	settings_active = true
	settings_overlay.visible = true
	_sync_ui_block()

func close_all_overlays() -> void:
	map_active = false; map_overlay.visible = false
	bag_active = false; bag_overlay.visible = false
	pause_active = false; pause_overlay.visible = false
	settings_active = false; settings_overlay.visible = false
	ending_active = false; ending_overlay.visible = false
	dlg_active = false; dlg_panel.visible = false
	letter_active = false; letter_overlay.visible = false
	close_chat()
	controls_pill.visible = true
	_sync_ui_block()

func _build_ending_overlay() -> void:
	ending_overlay = Control.new()
	ending_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending_overlay.visible = false
	add_child(ending_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.12, 0.08, 0.14, 0.58)
	ending_overlay.add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -270
	card.offset_right = 270
	card.offset_top = -210
	card.offset_bottom = 210
	card.add_theme_stylebox_override("panel", _make_box_style(C_PAPER, C_BORDER, 18, 4, 26))
	ending_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	var stamp := _lbl("✦ 今日邮路圆满结束 ✦", 16, C_ACCENT)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title := _lbl("晚安，红叶镇", 38, C_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_stats_lbl = _lbl("", 18, C_INK)
	ending_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_stats_lbl.add_theme_constant_override("line_spacing", 8)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	var roam_b := _btn("继续自由骑行", Color(0.32, 0.54, 0.48), C_PAPER, 18)
	var retry_b := _btn("开始新的一天", C_ACCENT, C_PAPER, 18)
	roam_b.pressed.connect(func():
		ending_overlay.visible = false
		ending_active = false
		GameState.free_roam_after_end = true
		_sync_ui_block()
		continue_roam_clicked.emit()
	)
	retry_b.pressed.connect(func():
		ending_overlay.visible = false
		ending_active = false
		restart_game_clicked.emit()
	)
	btns.add_child(roam_b)
	btns.add_child(retry_b)

	v.add_child(stamp)
	v.add_child(title)
	v.add_child(ending_stats_lbl)
	v.add_child(btns)
	card.add_child(v)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_ESCAPE:
			toggle_pause()
			get_viewport().set_input_as_handled()
			return
		if ke.keycode == KEY_T and not chat_active and not _any_modal_open():
			open_chat()
			get_viewport().set_input_as_handled()
			return

	if title_overlay.visible or ending_active or pause_active or settings_active or chat_active:
		return
	if dlg_active:
		if event.is_action_pressed("interact") or event.is_action_pressed("bell") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			_advance_dialogue()
			get_viewport().set_input_as_handled()
		return
	if letter_active:
		if event.is_action_pressed("interact") or event.is_action_pressed("bell"):
			_close_letter()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_map"):
		_toggle_map()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_bag"):
		_toggle_bag()
		get_viewport().set_input_as_handled()

func _open_dialogue(speaker: String, species: String, lines: Array, on_done: Callable) -> void:
	dlg_active = true
	dlg_speaker_label.text = speaker
	dlg_species = species
	dlg_lines = lines
	dlg_idx = 0
	dlg_callback = on_done
	dlg_panel.visible = true
	interact_btn.visible = false
	controls_pill.visible = false
	_sync_ui_block()
	_show_dlg_line()

func _show_dlg_line() -> void:
	dlg_full_text = str(dlg_lines[dlg_idx])
	dlg_shown_chars = 0.0
	dlg_last_blip = 0
	dlg_text_label.text = ""

func _advance_dialogue() -> void:
	if dlg_shown_chars < dlg_full_text.length():
		dlg_shown_chars = float(dlg_full_text.length())
		dlg_text_label.text = dlg_full_text
		return
	dlg_idx += 1
	if dlg_idx < dlg_lines.size():
		_show_dlg_line()
	else:
		dlg_active = false
		dlg_panel.visible = false
		controls_pill.visible = not is_mobile_ui()
		_sync_ui_block()
		var cb := dlg_callback
		dlg_callback = Callable()
		if cb.is_valid():
			cb.call()
		elif bubble_layer != null and bubble_layer.world_builder != null:
			bubble_layer.world_builder.clear_npc_talk_target()

func _open_letter(title: String, sender: String, body: String, stamp: String, on_done: Callable) -> void:
	letter_active = true
	letter_title_lbl.text = title
	letter_sender_lbl.text = sender
	letter_body_lbl.text = body
	letter_stamp_lbl.text = stamp
	letter_callback = on_done
	letter_overlay.visible = true
	_sync_ui_block()

func _close_letter() -> void:
	if not letter_active:
		return
	AudioManager.play_sfx("paper", -5.0, 1.08)
	letter_active = false
	letter_overlay.visible = false
	_sync_ui_block()
	var cb := letter_callback
	letter_callback = Callable()
	if cb.is_valid():
		cb.call()

func _toggle_map() -> void:
	if bag_active:
		_toggle_bag()
	map_active = not map_active
	map_overlay.visible = map_active
	_sync_ui_block()
	if map_active:
		AudioManager.play_sfx("paper", -6.0, 1.1)
		map_canvas.queue_redraw()

func _toggle_bag() -> void:
	if map_active:
		_toggle_map()
	bag_active = not bag_active
	bag_overlay.visible = bag_active
	_sync_ui_block()
	if bag_active:
		AudioManager.play_sfx("paper", -6.0, 0.96)
		_refresh_bag()

func _refresh_bag() -> void:
	for c in bag_list_vbox.get_children():
		c.queue_free()
	if GameState.bag_items.is_empty():
		var empty := _lbl("邮袋里暂时空空的，去镇里的邮局看看吧。", 16, C_INK_SOFT)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bag_list_vbox.add_child(empty)
		return
	for it in GameState.bag_items:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_box_style(C_PAPER_DIM, Color(0.56, 0.42, 0.28), 8, 2, 10))
		var h := HBoxContainer.new()
		var t_lbl := _lbl("[" + it["tag"] + "]  " + it["name"], 16, C_INK)
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var d_lbl := _lbl(it["desc"], 13, C_INK_SOFT)
		h.add_child(t_lbl)
		h.add_child(d_lbl)
		row.add_child(h)
		bag_list_vbox.add_child(row)

func _open_ending() -> void:
	ending_active = true
	_sync_ui_block()
	ending_stats_lbl.text = "送达邮件：%d / 3 份   ·   寄出回信：%d / 2 封\n帮忙跑腿：%d 件   ·   帮忙读信：%d 封\n骑行里程：%d 米   ·   按响车铃：%d 次" % [
		GameState.deliveries_done,
		GameState.replies_mailed,
		GameState.errands_done,
		GameState.letters_read,
		int(GameState.distance_m),
		GameState.bells_rung,
	]
	ending_overlay.visible = true

func _show_toast(msg: String) -> void:
	toast_label.text = msg
	toast_pill.visible = true
	_toast_timer = 3.2

func _on_bell_rung(_pos: Vector3) -> void:
	bell_pop_label.visible = true
	_bell_pop_timer = 0.75

func _on_nearest_changed(inter: Interactable) -> void:
	var show := (inter != null) and (not _any_modal_open())
	if show:
		if is_mobile_ui():
			interact_btn.text = "点击气泡 · %s %s" % [inter.prompt_verb, inter.display_name]
		else:
			interact_btn.text = "[E] 或点击气泡 · %s %s" % [inter.prompt_verb, inter.display_name]
		interact_btn.visible = true
	else:
		interact_btn.visible = false

func _refresh_hud() -> void:
	clock_label.text = "%s %s" % [GameState.get_period_label(), GameState.get_clock_text()]
	obj_label.text = GameState.get_objective_title()

func _process(delta: float) -> void:
	if dlg_active and dlg_shown_chars < dlg_full_text.length():
		dlg_shown_chars = minf(dlg_full_text.length(), dlg_shown_chars + 28.0 * delta)
		var count := int(dlg_shown_chars)
		dlg_text_label.text = dlg_full_text.substr(0, count)
		if count - dlg_last_blip >= 3:
			dlg_last_blip = count
			AudioManager.play_talk(dlg_species)

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_pill.visible = false

	if _bell_pop_timer > 0.0:
		_bell_pop_timer -= delta
		bell_pop_label.offset_top = -120.0 - (0.75 - _bell_pop_timer) * 48.0
		bell_pop_label.modulate.a = clampf(_bell_pop_timer / 0.45, 0.0, 1.0)
		if _bell_pop_timer <= 0.0:
			bell_pop_label.visible = false

	if player != null and hud_root.visible:
		_refresh_platform_copy(false)
		alt_hint_pill.visible = player.alt_held and (not _any_modal_open()) and (not is_mobile_ui())
		clock_label.text = "%s %s" % [GameState.get_period_label(), GameState.get_clock_text()]
		region_label.text = "· " + GameState.get_region_name(player.global_position)
		controls_pill.visible = (not _any_modal_open()) and (not is_mobile_ui())
		var target := GameState.get_primary_target_pos()
		if target == Vector3.ZERO:
			compass_label.text = "✿ 自由骑行"
		else:
			var diff := target - player.global_position
			var dist := Vector2(diff.x, diff.z).length()
			var cam_fwd := Vector2(-sin(player.cam_pivot.rotation.y), -cos(player.cam_pivot.rotation.y))
			var to_t := Vector2(diff.x, diff.z).normalized()
			var cross := cam_fwd.x * to_t.y - cam_fwd.y * to_t.x
			var dot := cam_fwd.dot(to_t)
			var ang := atan2(cross, dot)
			var arrow := "↑"
			if ang > 0.6 and ang < 2.2:
				arrow = "→"
			elif ang < -0.6 and ang > -2.2:
				arrow = "←"
			elif absf(ang) >= 2.2:
				arrow = "↓"
			compass_label.text = "%s %dm" % [arrow, int(dist)]

		if map_active:
			map_canvas.player_pos = player.global_position
			map_canvas.player_yaw = player.yaw
			map_canvas.queue_redraw()
