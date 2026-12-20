class_name BubbleLayer
extends Control

## Projects active speech bubbles (NPC reaction kaomoji & player chat) into crisp screen space,
## AND makes nearby NPC / item / parked-bike bubbles directly CLICKABLE to trigger interaction!

signal interactable_clicked(inter: Interactable)

var player: CatCyclist
var world_builder: WorldBuilder
var sub_viewport: SubViewport
var ui_font: Font

# Active bubbles: target_id -> {text, age, duration}
var bubbles: Dictionary = {}
# Clickable screen-space hit zones rebuilt each draw frame
var _hit_zones: Array[Dictionary] = [] # {rect: Rect2, inter: Interactable}

const C_PAPER := Color(0.99, 0.96, 0.89)
const C_INK := Color(0.24, 0.16, 0.10)
const C_BORDER := Color(0.38, 0.24, 0.14)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.bubble_requested.connect(show_bubble)

func show_bubble(target_id: String, text: String, duration: float = 2.8) -> void:
	if text.strip_edges() == "":
		return
	bubbles[target_id] = {
		"text": text.strip_edges(),
		"age": 0.0,
		"duration": maxf(1.2, duration),
	}

func try_click_at(screen_pos: Vector2) -> bool:
	if player == null or GameState.is_ui_blocking:
		return false
	for z in _hit_zones:
		var r: Rect2 = z["rect"]
		if r.has_point(screen_pos):
			var inter: Interactable = z["inter"]
			interactable_clicked.emit(inter)
			return true
	return false

func _input(event: InputEvent) -> void:
	if GameState.is_ui_blocking or player == null:
		return
	# Direct tap on mobile OR left-click when mouse is visible (e.g. holding Alt or touch mode)
	if event is InputEventScreenTouch and event.pressed:
		if try_click_at((event as InputEventScreenTouch).position):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			if try_click_at((event as InputEventMouseButton).position):
				get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not bubbles.is_empty():
		var expired: Array[String] = []
		for k in bubbles.keys():
			bubbles[k]["age"] += delta
			if bubbles[k]["age"] >= bubbles[k]["duration"]:
				expired.append(k)
		for k in expired:
			bubbles.erase(k)
	queue_redraw()

func _get_world_head_pos(target_id: String) -> Variant:
	if target_id == "player" and player != null:
		return player.global_position + Vector3(0.0, 2.25 if player.bike_mode else 1.85, 0.0)
	if world_builder != null:
		var n := world_builder.get_npc_node(target_id)
		if n != null:
			var y_off := 2.45 if target_id == "bear" else (2.10 if target_id == "squirrel" else 2.25)
			return n.global_position + Vector3(0.0, y_off, 0.0)
	return null

func _draw() -> void:
	_hit_zones.clear()
	if player == null or player.cam == null or sub_viewport == null or ui_font == null:
		return
	var cam := player.cam
	var vp_size := Vector2(sub_viewport.size)
	var my_size := size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var scale_v := Vector2(my_size.x / vp_size.x, my_size.y / vp_size.y)

	# 1. Record clickable hitboxes around nearby interactables (their body & overhead icon)
	for inter in player.interactables:
		if inter.interact_id == "straw_hat" and GameState.found_straw_hat:
			continue
		if inter.interact_id == "bike" and player.bike_mode:
			continue
		var d := player.global_position.distance_to(inter.global_position)
		if d > inter.interact_radius + 1.5:
			continue
		var head_w := inter.global_position + Vector3(0.0, 1.35, 0.0)
		if cam.is_position_behind(head_w):
			continue
		var sp := cam.unproject_position(head_w) * scale_v
		var hit_rect := Rect2(sp - Vector2(46.0, 68.0), Vector2(92.0, 118.0))
		_hit_zones.append({"rect": hit_rect, "inter": inter})

	# 2. Draw crisp active speech bubbles (NPC reactions & player chat)
	for k in bubbles.keys():
		var wpos: Variant = _get_world_head_pos(k)
		if wpos == null:
			continue
		var wp: Vector3 = wpos
		if cam.is_position_behind(wp):
			continue
		var sp: Vector2 = cam.unproject_position(wp) * scale_v
		var b: Dictionary = bubbles[k]
		var age: float = b["age"]
		var dur: float = b["duration"]
		var alpha := 1.0
		var lift := 0.0
		if age < 0.14:
			alpha = age / 0.14
			lift = (1.0 - alpha) * 10.0
		elif age > dur - 0.85:
			var f := clampf((dur - age) / 0.85, 0.0, 1.0)
			alpha = f
			lift = -(1.0 - f) * 16.0

		var txt: String = b["text"]
		var fsz := 16
		var tsize := ui_font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var pad_x := 14.0
		var pad_y := 8.0
		var bw := maxf(68.0, tsize.x + pad_x * 2.0)
		var bh := tsize.y + pad_y * 2.0
		var center := Vector2(clampf(sp.x, bw * 0.5 + 10.0, my_size.x - bw * 0.5 - 10.0), clampf(sp.y - bh * 0.5 - 14.0 + lift, bh * 0.5 + 10.0, my_size.y - 80.0))
		var rect := Rect2(center - Vector2(bw * 0.5, bh * 0.5), Vector2(bw, bh))

		var bg := Color(C_PAPER.r, C_PAPER.g, C_PAPER.b, alpha * 0.96)
		var bd := Color(C_BORDER.r, C_BORDER.g, C_BORDER.b, alpha)
		var fg := Color(C_INK.r, C_INK.g, C_INK.b, alpha)

		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = bd
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(12)
		sb.shadow_color = Color(0.16, 0.09, 0.05, 0.22 * alpha)
		sb.shadow_size = 4
		sb.draw(get_canvas_item(), rect)

		var tx := clampf(sp.x, rect.position.x + 16.0, rect.end.x - 16.0)
		var tail := PackedVector2Array([
			Vector2(tx - 6.0, rect.end.y - 1.0),
			Vector2(tx + 6.0, rect.end.y - 1.0),
			Vector2(tx, rect.end.y + 8.0),
		])
		draw_colored_polygon(tail, bg)
		draw_line(tail[0], tail[2], bd, 2.0, true)
		draw_line(tail[1], tail[2], bd, 2.0, true)

		var text_pos := Vector2(rect.position.x + (bw - tsize.x) * 0.5, rect.position.y + pad_y + ui_font.get_ascent(fsz) - 1.0)
		draw_string(ui_font, text_pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, fg)
