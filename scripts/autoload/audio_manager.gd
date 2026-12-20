extends Node

var bgm_player: AudioStreamPlayer
var amb_player: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
var streams: Dictionary = {}
var muted: bool = false

# Live user settings (0.0 .. 1.0)
var master_vol: float = 0.85
var bgm_vol: float = 0.72
var sfx_vol: float = 0.85

func _ready() -> void:
	var names := {
		"bgm": "res://assets/audio/bgm_autumn.wav",
		"amb": "res://assets/audio/amb_autumn_breeze.wav",
		"bell": "res://assets/audio/sfx_bell.wav",
		"deliver": "res://assets/audio/sfx_deliver.wav",
		"pickup": "res://assets/audio/sfx_pickup.wav",
		"paper": "res://assets/audio/sfx_paper.wav",
		"hop": "res://assets/audio/sfx_hop.wav",
		"talk_cat": "res://assets/audio/sfx_talk_cat.wav",
		"talk_bear": "res://assets/audio/sfx_talk_bear.wav",
		"talk_rabbit": "res://assets/audio/sfx_talk_rabbit.wav",
		"talk_dog": "res://assets/audio/sfx_talk_dog.wav",
		"talk_squirrel": "res://assets/audio/sfx_talk_squirrel.wav",
		"talk_fox": "res://assets/audio/sfx_talk_fox.wav",
	}
	for key in names.keys():
		if ResourceLoader.exists(names[key]):
			streams[key] = load(names[key])

	bgm_player = AudioStreamPlayer.new()
	add_child(bgm_player)
	bgm_player.finished.connect(_on_bgm_finished)
	if streams.has("bgm"):
		bgm_player.stream = streams["bgm"]
		bgm_player.play()

	amb_player = AudioStreamPlayer.new()
	add_child(amb_player)
	amb_player.finished.connect(_on_amb_finished)
	if streams.has("amb"):
		amb_player.stream = streams["amb"]
		amb_player.play()

	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_pool.append(p)

	apply_volumes()

func apply_volumes() -> void:
	var m_db := linear_to_db(maxf(0.0001, master_vol)) if master_vol > 0.005 else -80.0
	AudioServer.set_bus_volume_db(0, m_db)
	AudioServer.set_bus_mute(0, muted or master_vol <= 0.005)
	if bgm_player != null:
		bgm_player.volume_db = -8.5 + (linear_to_db(maxf(0.01, bgm_vol)) if bgm_vol > 0.005 else -70.0)
	if amb_player != null:
		amb_player.volume_db = -14.5 + (linear_to_db(maxf(0.01, bgm_vol)) if bgm_vol > 0.005 else -70.0)

func _on_bgm_finished() -> void:
	if not muted and bgm_player.stream != null:
		bgm_player.play()

func _on_amb_finished() -> void:
	if not muted and amb_player.stream != null:
		amb_player.play()

func play_sfx(key: String, volume_db: float = -4.0, pitch: float = 1.0) -> void:
	if muted or sfx_vol <= 0.005 or not streams.has(key):
		return
	var final_db := volume_db + linear_to_db(maxf(0.01, sfx_vol))
	for p in sfx_pool:
		if not p.playing:
			p.stream = streams[key]
			p.volume_db = final_db
			p.pitch_scale = pitch
			p.play()
			return
	var fallback := sfx_pool[0]
	fallback.stream = streams[key]
	fallback.volume_db = final_db
	fallback.pitch_scale = pitch
	fallback.play()

func play_talk(species: String) -> void:
	var key := "talk_" + species
	if not streams.has(key):
		key = "talk_cat"
	play_sfx(key, -11.5, randf_range(0.92, 1.12))

func toggle_mute() -> bool:
	muted = not muted
	bgm_player.stream_paused = muted
	amb_player.stream_paused = muted
	apply_volumes()
	return muted
