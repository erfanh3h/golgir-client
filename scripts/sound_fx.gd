extends Node

## Offline SFX manager using generated WAV streams.

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []

func _ready() -> void:
	var names := [
		"tap_soft", "tap_firm", "ui_click", "ui_hover",
		"shuffle_swish", "probe_ping", "pooch_empty",
		"gol_win", "gol_wrong", "reveal"
	]
	for n in names:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	for i in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)

func play(sfx_name: String, volume_db: float = -4.0, pitch: float = 1.0) -> void:
	if not GameData.sound_enabled:
		return
	if not _streams.has(sfx_name):
		return
	for p in _pool:
		if not p.playing:
			p.stream = _streams[sfx_name]
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			return
	_pool[0].stream = _streams[sfx_name]
	_pool[0].volume_db = volume_db
	_pool[0].pitch_scale = pitch
	_pool[0].play()
