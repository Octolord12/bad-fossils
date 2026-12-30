extends Node
## Plays sounds by file name: Sfx.play("bite")

# The sound files, and the players that play them.
const NAMES := ["bite", "swing", "heavy", "pop", "pickup", "grow", "jump", "splat", "roar", "crack", "impact", "tick", "select"]
var _sounds := {}
## One tune for each arena, in the same order as Maps.LIST, and "night" for everything else:
## the menus, the stories, The Dig and the museum.
const ARENAS := ["music", "volcano", "ice", "jungle", "geysers", "river"]
const QUIET := "night"
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var muted := false
var tunes := true             # is the music switched on?
var wanted := ""              # the tune the game wants right now, or "" for none
var playing := ""             # the tune you can hear
var _tunes := {}
const SAVE := "user://sound.cfg"

# Loads the sounds and makes ten players so several can overlap.
func _ready() -> void:
	for n in NAMES:
		_sounds[n] = load("res://audio/%s.wav" % n)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voices.append(p)
	_music = AudioStreamPlayer.new()
	for n in ARENAS + [QUIET]: _tunes[n] = load("res://audio/%s.wav" % n)
	_music.volume_db = -11.0
	_music.finished.connect(func(): _music.play())
	add_child(_music)
	var f := ConfigFile.new()
	if f.load(SAVE) == OK:
		tunes = f.get_value("sound", "tunes", true)
		set_muted(f.get_value("sound", "muted", false))

# Plays a sound on the next player in line. A higher pitch sounds higher and shorter.
func play(sound: String, pitch := 1.0) -> void:
	var v := _voices[_next]
	_next = (_next + 1) % _voices.size()
	v.stream = _sounds[sound]
	v.pitch_scale = pitch
	v.play()

# Asks for a tune, or for silence. _process does the switching, so a menu that opens another
# menu keeps its tune going instead of starting it again.
func music(on: bool, tune := "music") -> void:
	wanted = tune if on else ""

func _process(_d: float) -> void:
	var next := wanted if tunes else ""
	if next == playing: return
	playing = next
	_music.stop()
	if next == "": return
	_music.stream = _tunes[next]
	_music.volume_db = -15.0 if next == QUIET else -11.0
	_music.pitch_scale = 1.0
	_music.play()

# How fast the music plays: 1 is normal.
func tempo(speed: float) -> void:
	_music.pitch_scale = speed

# Mutes or unmutes everything.
func set_muted(m: bool) -> void:
	muted = m
	AudioServer.set_bus_mute(0, m)
	_save()

## The sound button steps through: everything, then effects only, then silence.
func cycle() -> void:
	if muted:
		set_muted(false)
		tunes = true
	elif tunes:
		tunes = false
	else:
		set_muted(true)
	_save()

# What the sound button says.
func label() -> String:
	if muted: return "Sound: off"
	return "Sound: on" if tunes else "Music: off"


# Remember the sound button for next time.
func _save() -> void:
	var f := ConfigFile.new()
	f.set_value("sound", "tunes", tunes)
	f.set_value("sound", "muted", muted)
	f.save(SAVE)
