extends Node
## Plays sounds by file name: Sfx.play("bite")

const NAMES := ["bite", "swing", "heavy", "pop", "pickup", "grow", "jump", "splat", "roar", "crack", "impact", "tick", "select"]
var _sounds := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var muted := false

func _ready() -> void:
	for n in NAMES:
		_sounds[n] = load("res://audio/%s.wav" % n)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	_music = AudioStreamPlayer.new()
	_music.stream = load("res://audio/music.wav")
	_music.volume_db = -11.0
	_music.finished.connect(func(): _music.play())
	add_child(_music)

func play(sound: String, pitch := 1.0) -> void:
	var v := _voices[_next]
	_next = (_next + 1) % _voices.size()
	v.stream = _sounds[sound]
	v.pitch_scale = pitch
	v.play()

func music(on: bool) -> void:
	if on and not _music.playing:
		_music.play()
	elif not on:
		_music.stop()

func set_muted(m: bool) -> void:
	muted = m
	AudioServer.set_bus_mute(0, m)
