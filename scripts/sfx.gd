extends Node
## Plays sounds by file name: Sfx.play("bite")

# The sound files, and the players that play them.
const NAMES := ["bite", "swing", "heavy", "pop", "pickup", "grow", "jump", "splat", "roar", "crack", "impact", "tick", "select", "honk"]
var _sounds := {}
## One tune for each arena, in the same order as Maps.LIST, and "night" for everything else:
## the menus, the stories, The Dig and the museum.
const ARENAS := ["music", "volcano", "ice", "jungle", "geysers", "river", "badlands"]
const QUIET := "night"
const BOSS := "deep"          # the Mosasaur, and the giants in survival
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var muted := false
const LOUDEST := 5
var music_loud := LOUDEST     # from 0, silent, to LOUDEST
var fx_loud := LOUDEST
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
	for n in ARENAS + [QUIET, BOSS]: _tunes[n] = load("res://audio/%s.wav" % n)
	_music.volume_db = -11.0
	_music.finished.connect(func(): _music.play())
	add_child(_music)
	var f := ConfigFile.new()
	if f.load(SAVE) == OK:
		var old: int = LOUDEST if f.get_value("sound", "tunes", true) else 0     # saved before there were volumes
		music_loud = clampi(f.get_value("sound", "music", old), 0, LOUDEST)
		fx_loud = clampi(f.get_value("sound", "effects", LOUDEST), 0, LOUDEST)
		set_muted(f.get_value("sound", "muted", false))

# Plays a sound on the next player in line. A higher pitch sounds higher and shorter.
func play(sound: String, pitch := 1.0) -> void:
	if fx_loud == 0: return
	var v := _voices[_next]
	_next = (_next + 1) % _voices.size()
	v.stream = _sounds[sound]
	v.pitch_scale = pitch
	v.volume_db = _db(fx_loud)
	v.play()

# Asks for a tune, or for silence. _process does the switching, so a menu that opens another
# menu keeps its tune going instead of starting it again.
func music(on: bool, tune := "music") -> void:
	wanted = tune if on else ""

func _process(_d: float) -> void:
	var next := wanted if music_loud > 0 else ""
	if next == playing: return
	playing = next
	_music.stop()
	if next == "": return
	_music.stream = _tunes[next]
	_level()
	_music.pitch_scale = 1.0
	_music.play()

# Sets the music as loud as the settings say. The quiet tune sits a little lower.
func _level() -> void:
	_music.volume_db = (-15.0 if playing == QUIET else -11.0) + _db(music_loud)

# Each step down is a little quieter to the ear.
func _db(loud: int) -> float:
	return (loud - LOUDEST) * 5.0

## From the settings screen. Turning anything up also ends the mute.
func set_loud(tune: int, fx: int) -> void:
	if tune > music_loud or fx > fx_loud: set_muted(false)
	music_loud = tune
	fx_loud = fx
	_level()
	_save()

# How fast the music plays: 1 is normal.
func tempo(speed: float) -> void:
	_music.pitch_scale = speed

# Mutes or unmutes everything.
func set_muted(m: bool) -> void:
	muted = m
	AudioServer.set_bus_mute(0, m)
	_save()

# Remember it all for next time.
func _save() -> void:
	var f := ConfigFile.new()
	f.set_value("sound", "music", music_loud)
	f.set_value("sound", "effects", fx_loud)
	f.set_value("sound", "muted", muted)
	f.save(SAVE)
