class_name TouchControls
extends Control

## Cozy parchment mobile touch controls (Genshin-inspired layout).
## Left: Virtual joystick for steering & pedaling.
## Right empty area: Touch drag rotates camera.
## Bottom-right buttons: Interact (E), Bell/Hop, Sprint.

var player: CatCyclist
var ui_font: Font

var _joy_touch_id: int = -1
var _joy_origin: Vector2 = Vector2(140, 560)
var _joy_knob: Vector2 = Vector2(140, 560)
const JOY_RADIUS := 68.0

var _cam_touch_id: int = -1
var _btn_sprint: Button
var _btn_bell: Button
var _btn_interact: Button

const C_PAPER := Color(0.98, 0.94, 0.86, 0.82)
const C_INK := Color(0.28, 0.18, 0.11)
const C_ACCENT := Color(0.78, 0.33, 0.20, 0.90)
const C_GOLD := Color(0.92, 0.68, 0.22, 0.92)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_buttons()

func _make_round_btn(label_text: String, bg: Color, sz: float, font_sz: int) -> Button:
	var b := Button.new()
	b.text = label_text
	b.custom_minimum_size = Vector2(sz, sz)
	b.size = Vector2(sz, sz)
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = C_INK
	st.set_border_width_all(3)
	st.set_corner_radius_all(int(sz * 0.5))
	st.shadow_color = Color(0.16, 0.09, 0.05, 0.25)
	st.shadow_size = 5
	b.add_theme_stylebox_override("normal", st)
	var st_p := st.duplicate() as StyleBoxFlat
	st_p.bg_color = bg.darkened(0.15)
	b.add_theme_stylebox_override("pressed", st_p)
	b.add_theme_stylebox_override("hover", st)
	if ui_font != null:
		b.add_theme_font_override("font", ui_font)
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", C_INK)
	return b

func _build_buttons() -> void:
	_btn_sprint = _make_round_btn("加速", C_PAPER, 74.0, 17)
	_btn_sprint.anchor_left = 1.0
	_btn_sprint.anchor_right = 1.0
	_btn_sprint.anchor_top = 1.0
	_btn_sprint.anchor_bottom = 1.0
	_btn_sprint.offset_left = -108
	_btn_sprint.offset_right = -34
	_btn_sprint.offset_top = -108
	_btn_sprint.offset_bottom = -34
	_btn_sprint.button_down.connect(func():
		if player != null: player.touch_sprint = true
	)
	_btn_sprint.button_up.connect(func():
		if player != null: player.touch_sprint = false
	)
	add_child(_btn_sprint)

	_btn_bell = _make_round_btn("叮铃", C_PAPER, 66.0, 16)
	_btn_bell.anchor_left = 1.0
	_btn_bell.anchor_right = 1.0
	_btn_bell.anchor_top = 1.0
	_btn_bell.anchor_bottom = 1.0
	_btn_bell.offset_left = -196
	_btn_bell.offset_right = -130
	_btn_bell.offset_top = -98
	_btn_bell.offset_bottom = -32
	_btn_bell.pressed.connect(func():
		if player != null: player.trigger_bell_action()
	)
	add_child(_btn_bell)

	_btn_interact = _make_round_btn("交互", C_GOLD, 74.0, 17)
	_btn_interact.anchor_left = 1.0
	_btn_interact.anchor_right = 1.0
	_btn_interact.anchor_top = 1.0
	_btn_interact.anchor_bottom = 1.0
	_btn_interact.offset_left = -132
	_btn_interact.offset_right = -58
	_btn_interact.offset_top = -202
	_btn_interact.offset_bottom = -128
	_btn_interact.visible = false
	_btn_interact.pressed.connect(func():
		if player != null: player.trigger_interact_action()
	)
	add_child(_btn_interact)

func set_font(f: Font) -> void:
	ui_font = f
	for b in [_btn_sprint, _btn_bell, _btn_interact]:
		if b != null:
			b.add_theme_font_override("font", f)

func set_interact_visible(show: bool) -> void:
	if _btn_interact != null:
		_btn_interact.visible = show

func _input(event: InputEvent) -> void:
	if not visible or player == null or GameState.is_ui_blocking:
		if _joy_touch_id != -1:
			_joy_touch_id = -1
			player.touch_move_vec = Vector2.ZERO
			queue_redraw()
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var vp_half := get_viewport_rect().size.x * 0.45
		if st.pressed:
			if st.position.x < vp_half and _joy_touch_id == -1:
				_joy_touch_id = st.index
				_joy_origin = st.position
				_joy_knob = st.position
				queue_redraw()
			elif st.position.x >= vp_half and _cam_touch_id == -1:
				_cam_touch_id = st.index
		else:
			if st.index == _joy_touch_id:
				_joy_touch_id = -1
				player.touch_move_vec = Vector2.ZERO
				_joy_origin = Vector2(140, get_viewport_rect().size.y - 140)
				_joy_knob = _joy_origin
				queue_redraw()
			elif st.index == _cam_touch_id:
				_cam_touch_id = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _joy_touch_id:
			var diff := sd.position - _joy_origin
			if diff.length() > JOY_RADIUS:
				diff = diff.normalized() * JOY_RADIUS
			_joy_knob = _joy_origin + diff
			player.touch_move_vec = diff / JOY_RADIUS
			queue_redraw()
		elif sd.index == _cam_touch_id:
			player.add_touch_camera_delta(sd.relative.x, sd.relative.y)

func _process(_delta: float) -> void:
	var should_show := _should_show_touch() and (not GameState.is_ui_blocking)
	visible = should_show
	if _joy_touch_id == -1:
		_joy_origin = Vector2(140, get_viewport_rect().size.y - 140)
		_joy_knob = _joy_origin

func _should_show_touch() -> bool:
	if GameState.touch_mode == 1:
		return true
	if GameState.touch_mode == 2:
		return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")

func _draw() -> void:
	if not visible:
		return
	draw_circle(_joy_origin, JOY_RADIUS, C_PAPER)
	draw_arc(_joy_origin, JOY_RADIUS, 0.0, TAU, 28, C_INK, 3.0, true)
	draw_circle(_joy_knob, 28.0, C_ACCENT)
	draw_arc(_joy_knob, 28.0, 0.0, TAU, 20, C_INK, 2.5, true)
