class_name Interactable
extends Node3D

@export var interact_id: String = ""
@export var display_name: String = ""
@export var prompt_verb: String = "交谈"
@export var interact_radius: float = 3.6
@export var marker_y_offset: float = 2.05
@export var bob_height: float = 0.08
@export var bob_speed: float = 2.4

var marker_mesh: MeshInstance3D
var marker_label: Label3D
var base_y: float = 0.0
var _t: float = 0.0
var active_callback: Callable

func _ready() -> void:
	if marker_label == null:
		ensure_marker_label()

func setup(p_id: String, p_name: String, p_verb: String, p_radius: float = 3.6, p_y_offset: float = 1.95) -> void:
	interact_id = p_id
	display_name = p_name
	prompt_verb = p_verb
	interact_radius = p_radius
	marker_y_offset = p_y_offset
	base_y = global_position.y
	ensure_marker_label()

func ensure_marker_label() -> void:
	if marker_label != null:
		return
	var existing := get_node_or_null("MarkerLabel") as Label3D
	if existing != null:
		marker_label = existing
		return
	marker_label = Label3D.new()
	marker_label.name = "MarkerLabel"
	marker_label.position = Vector3(0.0, marker_y_offset, 0.0)
	marker_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker_label.pixel_size = 0.015
	marker_label.font_size = 56
	marker_label.outline_size = 12
	marker_label.modulate = Color(1.0, 0.92, 0.35)
	marker_label.outline_modulate = Color(0.24, 0.14, 0.08)
	marker_label.no_depth_test = true
	marker_label.render_priority = 10
	add_child(marker_label)

func _process(delta: float) -> void:
	_t += delta
	if marker_label != null:
		var badge := _get_status_badge()
		marker_label.text = badge
		marker_label.visible = badge != ""
		marker_label.position.y = _get_marker_y() + sin(_t * bob_speed) * bob_height

func _get_marker_y() -> float:
	if interact_id == "straw_hat":
		return 1.25
	elif interact_id == "mailbox":
		return 2.45
	elif interact_id == "bike":
		return 1.75
	return 2.05

func _get_status_badge() -> String:
	match interact_id:
		"bear":
			if not GameState.got_morning_bag:
				return "!"
			elif GameState.got_squirrel_reply and GameState.got_fox_reply and not GameState.mailbox_posted:
				return "✓"
		"rabbit":
			if not GameState.got_chestnut_cake:
				return "★"
		"dog":
			if GameState.got_morning_bag and not GameState.dog_paper_delivered:
				return "✉"
			elif GameState.found_straw_hat and not GameState.dog_hat_returned:
				return "★"
		"squirrel":
			if GameState.got_morning_bag and not GameState.squirrel_letter_delivered:
				return "✉"
		"fox":
			if GameState.got_morning_bag and not GameState.fox_postcard_delivered:
				return "✉"
		"straw_hat":
			if not GameState.found_straw_hat:
				return "★"
		"mailbox":
			if GameState.got_squirrel_reply and GameState.got_fox_reply and not GameState.mailbox_posted:
				return "✉"
		"bike":
			return "◈"
	return ""

func trigger() -> void:
	match interact_id:
		"bear":
			GameState.interact_bear()
		"rabbit":
			GameState.interact_rabbit()
		"dog":
			GameState.interact_dog()
		"squirrel":
			GameState.interact_squirrel()
		"fox":
			GameState.interact_fox()
		"straw_hat":
			GameState.interact_straw_hat()
		"mailbox":
			GameState.interact_mailbox()
		"bike":
			if active_callback.is_valid():
				active_callback.call()
