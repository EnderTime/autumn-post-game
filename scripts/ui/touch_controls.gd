class_name TouchControls
extends Control

## Cozy parchment mobile touch controls:
## - Fixed bottom-left D-Pad (↑ ↓ ← →) with PURE PRESS/SLIDE detection:
##   press ↑ and slide straight onto ← without lifting to turn left immediately!
## - Right empty screen area: drag to rotate camera.
## - Bottom-right circular buttons: Sprint (with expanding ripple rings when held!), Bell/Hop, Dismount/Mount.
## - NO Interact button (mobile interacts directly by tapping NPC/item speech bubbles!).

var player: CatCyclist
var ui_font: Font

# Active pointer positions (touch index -> Vector2; -99 = mouse drag preview when testing on PC)
var _active_pointers: Dictionary = {}
var _cam_touch_id: int = -1

# Fixed D-pad button rects (computed relative to bottom-left)
var _dir_rects: Dictionary = {}
var _dir_pressed: Dictionary = {"up": false, "down": false, "left": false, "right": false}

# Right-side action buttons
var _btn_sprint: Button
var _btn_bell: Button
var _btn_dismount: Button
var _sprint_held: bool = false
var _sprint_ring_t: float = 0.0

const C_PAPER := Color(0.98, 0.94, 0.86, 0.84)
const C_PAPER_ON := Color(0.92, 0.68, 0.22, 0.95)
const C_INK := Color(0.28, 0.18, 0.11)
const C_ACCENT := Color(0.78, 0.33, 0.20, 0.92)
const C_GOLD := Color(0.96, 0.78, 0.28)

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
	st_p.bg_color = C_GOLD
	b.add_theme_stylebox_override("pressed", st_p)
	b.add_theme_stylebox_override("hover", st)
	if ui_font != null:
		b.add_theme_font_override("font", ui_font)
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", C_INK)
	return b

func _build_buttons() -> void:
	# Sprint button (bottom-right) with expanding ripple ring feedback when held!
	_btn_sprint = _make_round_btn("加速", C_PAPER, 78.0, 17)
	_btn_sprint.anchor_left = 1.0
	_btn_sprint.anchor_right = 1.0
	_btn_sprint.anchor_top = 1.0
	_btn_sprint.anchor_bottom = 1.0
	_btn_sprint.offset_left = -114
	_btn_sprint.offset_right = -36
	_btn_sprint.offset_top = -114
	_btn_sprint.offset_bottom = -36
	_btn_sprint.button_down.connect(func():
		_sprint_held = true
		if player != null: player.touch_sprint = true
	)
	_btn_sprint.button_up.connect(func():
		_sprint_held = false
		if player != null: player.touch_sprint = false
	)
	add_child(_btn_sprint)

	# Bell / Hop button
	_btn_bell = _make_round_btn("叮铃", C_PAPER, 66.0, 16)
	_btn_bell.anchor_left = 1.0
	_btn_bell.anchor_right = 1.0
	_btn_bell.anchor_top = 1.0
	_btn_bell.anchor_bottom = 1.0
	_btn_bell.offset_left = -200
	_btn_bell.offset_right = -134
	_btn_bell.offset_top = -102
	_btn_bell.offset_bottom = -36
	_btn_bell.pressed.connect(func():
		if player != null: player.trigger_bell_action()
	)
	add_child(_btn_bell)

	# Dismount / Mount toggle button (compact, above Bell/Sprint!)
	_btn_dismount = _make_round_btn("下车", C_PAPER, 62.0, 15)
	_btn_dismount.anchor_left = 1.0
	_btn_dismount.anchor_right = 1.0
	_btn_dismount.anchor_top = 1.0
	_btn_dismount.anchor_bottom = 1.0
	_btn_dismount.offset_left = -106
	_btn_dismount.offset_right = -44
	_btn_dismount.offset_top = -196
	_btn_dismount.offset_bottom = -134
	_btn_dismount.pressed.connect(func():
		if player != null: player.toggle_dismount()
	)
	add_child(_btn_dismount)

func set_font(f: Font) -> void:
	ui_font = f
	for b in [_btn_sprint, _btn_bell, _btn_dismount]:
		if b != null:
			b.add_theme_font_override("font", f)

func set_riding_label(is_riding: bool) -> void:
	if _btn_dismount != null:
		_btn_dismount.text = "下车" if is_riding else "上车"
	if _btn_bell != null:
		_btn_bell.text = "叮铃" if is_riding else "跳跃"

func _update_dpad_rects() -> void:
	var h := size.y
	if h <= 10.0:
		h = 720.0
	var cx := 132.0
	var cy := h - 134.0
	var bw := 64.0
	var bh := 64.0
	var gap := 8.0
	_dir_rects = {
		"up": Rect2(cx - bw * 0.5, cy - bh * 1.5 - gap * 0.5, bw, bh),
		"down": Rect2(cx - bw * 0.5, cy + bh * 0.5 + gap * 0.5, bw, bh),
		"left": Rect2(cx - bw * 1.5 - gap * 0.5, cy - bh * 0.5, bw, bh),
		"right": Rect2(cx + bw * 0.5 + gap * 0.5, cy - bh * 0.5, bw, bh),
	}

func _dpad_zone() -> Rect2:
	var h := size.y if size.y > 10.0 else 720.0
	return Rect2(10.0, h - 280.0, 260.0, 270.0)

func _recalc_dpad_state() -> void:
	_dir_pressed = {"up": false, "down": false, "left": false, "right": false}
	for pid in _active_pointers.keys():
		var p: Vector2 = _active_pointers[pid]
		for k in _dir_rects.keys():
			# Slightly padded hit zone so sliding across buttons feels silky and responsive!
			var r: Rect2 = (_dir_rects[k] as Rect2).grow(10.0)
			if r.has_point(p):
				_dir_pressed[k] = true
	if player != null:
		var mx := (1.0 if _dir_pressed["right"] else 0.0) - (1.0 if _dir_pressed["left"] else 0.0)
		var my := (1.0 if _dir_pressed["down"] else 0.0) - (1.0 if _dir_pressed["up"] else 0.0)
		player.touch_move_vec = Vector2(mx, my)

func _input(event: InputEvent) -> void:
	if not visible or player == null or GameState.is_ui_blocking:
		if not _active_pointers.is_empty():
			_active_pointers.clear()
			_sprint_held = false
			player.touch_move_vec = Vector2.ZERO
			player.touch_sprint = false
			queue_redraw()
		return

	_update_dpad_rects()
	var dz := _dpad_zone()

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if dz.has_point(st.position):
				_active_pointers[st.index] = st.position
				_recalc_dpad_state()
				queue_redraw()
			elif st.position.x > size.x * 0.45 and _cam_touch_id == -1:
				_cam_touch_id = st.index
		else:
			if _active_pointers.has(st.index):
				_active_pointers.erase(st.index)
				_recalc_dpad_state()
				queue_redraw()
			if st.index == _cam_touch_id:
				_cam_touch_id = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _active_pointers.has(sd.index):
			_active_pointers[sd.index] = sd.position
			_recalc_dpad_state()
			queue_redraw()
		elif sd.index == _cam_touch_id:
			player.add_touch_camera_delta(sd.relative.x, sd.relative.y)
	# Also support mouse click-and-slide on D-pad when previewing touch UI on PC!
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed and dz.has_point(mb.position):
			_active_pointers[-99] = mb.position
			_recalc_dpad_state()
			queue_redraw()
		elif not mb.pressed and _active_pointers.has(-99):
			_active_pointers.erase(-99)
			_recalc_dpad_state()
			queue_redraw()
	elif event is InputEventMouseMotion and _active_pointers.has(-99):
		var mm := event as InputEventMouseMotion
		_active_pointers[-99] = mm.position
		_recalc_dpad_state()
		queue_redraw()

func _process(delta: float) -> void:
	visible = should_show_touch() and (not GameState.is_ui_blocking)
	if not visible:
		return
	_update_dpad_rects()
	if _sprint_held:
		_sprint_ring_t += delta
		queue_redraw()
	elif _sprint_ring_t > 0.0:
		_sprint_ring_t = 0.0
		queue_redraw()

func should_show_touch() -> bool:
	if GameState.touch_mode == 1:
		return true
	if GameState.touch_mode == 2:
		return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")

func _draw() -> void:
	if not visible:
		return
	_update_dpad_rects()

	# Draw expanding golden ripple rings around the Sprint button while held!
	if _sprint_held and _btn_sprint != null:
		var center := _btn_sprint.position + _btn_sprint.size * 0.5
		var base_r := _btn_sprint.size.x * 0.5
		for i in range(2):
			var phase := fmod(_sprint_ring_t * 1.45 + float(i) * 0.5, 1.0)
			var r := base_r + phase * 42.0
			var alpha := (1.0 - phase) * 0.92
			draw_arc(center, r, 0.0, TAU, 36, Color(C_GOLD.r, C_GOLD.g, C_GOLD.b, alpha), 4.6 * (1.0 - phase * 0.45), true)

	# Draw fixed parchment D-Pad buttons (↑ ↓ ← →)
	var glyphs := {"up": "▲", "down": "▼", "left": "◀", "right": "▶"}
	for k in ["up", "down", "left", "right"]:
		var rect: Rect2 = _dir_rects[k]
		var pressed: bool = _dir_pressed[k]
		var sb := StyleBoxFlat.new()
		sb.bg_color = C_PAPER_ON if pressed else C_PAPER
		sb.border_color = C_INK
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(14)
		sb.shadow_color = Color(0.16, 0.09, 0.05, 0.24)
		sb.shadow_size = 4
		sb.draw(get_canvas_item(), rect)
		if ui_font != null:
			var g: String = glyphs[k]
			var fsz := 24
			var ts := ui_font.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
			var tp := Vector2(rect.position.x + (rect.size.x - ts.x) * 0.5, rect.position.y + (rect.size.y + ui_font.get_ascent(fsz) - ui_font.get_descent(fsz)) * 0.5 - 1.0)
			draw_string(ui_font, tp, g, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, C_INK)
