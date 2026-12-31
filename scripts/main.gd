extends Node2D
## Runs the whole match: menus, rounds, rocks, bones, meteors, the asteroid and the score display.

# How to read this file: it is the "referee" of the game. Godot calls _ready() once at the start,
# then _physics_process() 60 times a second. One of those calls is one "tick".
# Other files are helpers: fighter.gd is a dino, cpu.gd is the computer player, story.gd,
# daily.gd and tutorial.gd are game modes, tuning.gd holds the numbers that set the feel.
# 
# Fixed values: the height of the pit, the height of the platforms, and the colors used in menus.
const TAR_Y := 300.0
const ROCK_Y := 282.0
const CREAM := Color("fff6e0")
const DARK := Color("1c1026")
const HOT := Color("ffc45a")
const TEAM := [Color("3fb08f"), Color("e6cf9e")]

# What is happening right now: which screen, whose turn, the score and who won.
var mode := "menu"            # menu play help intro fight impact result paused
var clock := 0                # ticks in this mode
var fight_ticks := 0
var vs_cpu := true
var level := 1
var pick := 0
var wins := [0, 0]
var round_no := 1
var winner := -1
var reason := ""
var paused_from := ""
var demo := false             # computer against computer, used for testing
var picks := [0, 1]           # which dino each side plays, see Tuning.DINOS
var map := 0                  # which arena, see Maps.LIST
var sel := 0                  # side being picked on the select screen

# Everything that exists in the arena. Each list is filled and emptied as the round goes on.
var fighters: Array[Fighter] = []
var hour := 0                  # the time of day behind the arena (see maps.gd)
var mood := 0                  # what the computer rival is like in this match
var cpus := [Cpu.new(), Cpu.new(), Cpu.new(), Cpu.new()]   # the last two are for pack hunts and brawls
var rocks := []               # {x, w, tex, breaks, fall, vy}
var bones := []               # {p, v, age, from, wait, tar}
var thrown := []              # {p, v, who, power, spin}
var meteors := []             # {x, y, wait}
var bits_fx := []             # {p, v, life, c, s}
var words := []               # {who, text, age}
# Screen effects (freeze on a hit, shaking) and timers for bones, events and meteors.
var hitstop := 0
const FINISH_TICKS := 60
var finishing := 0   # ticks left of the slow-motion ending after a knockout
const Replay := preload("res://scripts/replay.gd")
const Ball := preload("res://scripts/ball.gd")
var ball: Ball       # the egg ball match rule
const Hat := preload("res://scripts/hat.gd")
var hat: Hat         # the party hat match rule
const Fuse := preload("res://scripts/fuse.gd")
var fuse: Fuse       # the hot rock match rule
const Shout := preload("res://scripts/shout.gd")
var shout: Shout     # quick phrases in online games
const Nest := preload("res://scripts/nest.gd")
var nest: Nest       # eggs and the babies that hatch from them
const Brawl := preload("res://scripts/brawl.gd")
var brawl: Brawl     # the four-dino match rule
const Twister := preload("res://scripts/twister.gd")
const Monster := preload("res://scripts/monster.gd")
var monster: Monster # what lives under the ice and in the river
var twister: Twister # what blows through the Badlands
const Hunt := preload("res://scripts/hunt.gd")
var hunt: Hunt       # two against a giant
var replay: Replay   # shows the winning hit again at the end of a match
var hits := [0, 0]         # attacks each side has landed this match, for the result screen
var best_combo := [0, 0]
var touched := [false, false, false, false]   # has each dino been hit this round
var shake := 0.0
var next_bone := 0
var golden_at := 0             # when this round's golden bone drops
var event := SHOWER
var event_at := 0              # when this round's random event is announced
var next_meteor := 0
var ticks := 0

# Links to the other parts of the game: the drawing layer, game modes, touch buttons, fonts and art.
var world: Node2D
const StoryMode := preload("res://scripts/story.gd")
const Tutorial := preload("res://scripts/tutorial.gd")
var tutorial: Tutorial
const Skins := preload("res://scripts/skins.gd")
var skins: Skins
const Daily := preload("res://scripts/daily.gd")
var daily: Daily
const Survival := preload("res://scripts/survival.gd")
const Party := preload("res://scripts/party.gd")
var party: Party     # three to six people taking turns
const Deep := preload("res://scripts/deep.gd")
var deep: Deep       # the Mosasaur, once you have beaten the ladder
const Night := preload("res://scripts/night.gd")
var night: Night     # museum skeletons that fight back
var survival: Survival
const Badges := preload("res://scripts/badges.gd")
var badges: Badges
const Rules := preload("res://scripts/rules.gd")
var rules: Rules
const Settings := preload("res://scripts/settings.gd")
var settings: Settings
const Training := preload("res://scripts/training.gd")
const Dark := preload("res://scripts/dark.gd")
var training: Training     # no clock and no losing
const Fossils := preload("res://scripts/fossils.gd")
var fossils: Fossils
const Dig := preload("res://scripts/dig.gd")
var dig: Dig         # digging up beaten dinos, and the museum they end up in
var story: StoryMode
var limit := 3600             # ticks until the asteroid lands
var touch: TouchPad
var font: Font = load("res://fonts/Silkscreen-Regular.ttf")
var bold: Font = load("res://fonts/Silkscreen-Bold.ttf")
var art := {}
var menu_rects := []
var phone := OS.has_feature("web_ios") or OS.has_feature("web_android") or (OS.has_feature("web_macos") and DisplayServer.is_touchscreen_available())   # iPads say they are Macs
var upright := false            # a phone held upright
var rung := -1                  # which arcade ladder fight, -1 when not on the ladder
# Numbers for the arcade ladder, the boss, the golden bone and the random events.
const RUNGS := [0, 1, 1, 2, 2]   # how smart each ladder rival is, the last is the boss
var climb := []                  # this ladder run: a [rival dino, arena] for every rung
const BOSS_BONES := 6
const GOLDEN_WORTH := 3
const SHOWER := 0              # random events: one of these hits once a round
const TIDE := 1
const MOON := 2               # low gravity for a few seconds
const RAIN := 3               # bones fall from the sky
const WIND := 5               # a gale shoves everyone sideways
const STAMPEDE := 4           # a herd runs across the platforms
const QUAKE := 6              # the ground heaves and tosses dinos up
const EVENT_WARN := 120        # ticks between the banner and the trouble
const EVENT_LEN := 360
const TIDE_RISE := 26.0        # how far up the pit comes, over the platforms
# Tips after the computer wins a round, sorted by what went wrong.
const TIPS := {
	tar = ["Sinking? Tap jump fast to burst out.", "Big dinos sink faster. Mind the gaps.", "Jumping out of the pit costs a bone."],
	bones = ["Dodge a heavy bite, then strike back.", "On your last bone? Run, and eat one.", "The deeper you sink, the harder you hit."],
	weight = ["Bigger dinos hit harder. Grab bones early.", "Roar pulls loose bones to you.", "Throwing costs a bone. You keep your last one."],
	rock = ["Got the hot rock? Any hit passes it on.", "Keep away while they have the rock."],
	hat = ["Any hit knocks the hat off."],
}
# How to get past each dino's own move. The raptor and the Ptero have to land first.
const COUNTERS := ["Bite the raptor just after it lands.", "Jump over the Trike's charge.", "Jump when the T. rex stomps.", "Back off when the Ankylo winds up its tail.", "Bite the Ptero just after it lands.", "Jump over the Spino's wave.", "Dodge as the Para honks."]

func _tip() -> String:
	var n := badges.lost_total
	var kind := "weight"
	if fighters[0].state == "dead": kind = "tar" if fighters[0].lost_by == "tar" else "bones"
	if fuse.on() and n % 2 == 0: kind = "rock"
	elif hat.on(): kind = "hat"
	elif kind == "bones" and n % 2 == 0: return COUNTERS[fighters[1].dino]
	return TIPS[kind][int(n / 2.0) % TIPS[kind].size()]

# Random numbers and everything needed to play online.
var rng := RandomNumberGenerator.new()   # anything that changes the fight, so both online games agree
var net: Net
var online := false
var lobby := ""                 # online screens: choose join wait
var typed := ""                 # room code being typed
var notice := ""                # why online play stopped
var chosen := false             # my dino is picked, waiting for theirs
var leaving := false            # the leave-the-match box is open
var want_next := false
var stalled := 0                # frames since the online fight last moved
var ready_next := [false, false]

# Runs once when the game opens: builds the helpers, loads the art and sets up the drawing layers.
func _ready() -> void:
	randomize()
	# Shuffle the random generators so each game is different.
	rng.randomize()
	# Create the game modes. Each gets "self" so it can reach back into this file.
	story = StoryMode.new(self)
	tutorial = Tutorial.new(self)
	skins = Skins.new(self)
	daily = Daily.new(self)
	survival = Survival.new(self)
	badges = Badges.new(self)
	rules = Rules.new(self)
	settings = Settings.new(self)
	training = Training.new(self)
	fossils = Fossils.new(self)
	dig = Dig.new(self)
	deep = Deep.new(self)
	night = Night.new(self)
	party = Party.new(self)
	replay = Replay.new(self)
	twister = Twister.new(self)
	monster = Monster.new(self)
	hat = Hat.new(self)
	fuse = Fuse.new(self)
	shout = Shout.new(self)
	hunt = Hunt.new(self)
	brawl = Brawl.new(self)
	nest = Nest.new(self)
	ball = Ball.new(self)
	# Set up the online connection and say what to do when a room is ready or fails.
	net = Net.new()
	add_child(net)
	net.started.connect(_room_ready)
	net.failed.connect(_online_failed)
	net.said.connect(shout.heard)
	Input.joy_connection_changed.connect(_pad_changed)
	# Turn off font smoothing so the pixel fonts stay sharp.
	for f: FontFile in [font, bold]:
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	# Load every picture once and keep it in "art" by name.
	for n in ["sky_dusk", "sky_doom", "mountains", "jungle", "slab_a", "slab_b", "bone", "asteroid", "meteor", "raptor1", "raptor2", "trike1", "trike2", "rex1", "rex2", "ankylo1", "ankylo2", "ptero1", "ptero2", "spino1", "spino2", "para1", "para2", "raptor_bones", "trike_bones", "rex_bones", "ankylo_bones", "ptero_bones", "spino_bones", "para_bones", "mosasaur"]:
		art[n] = load("res://art/%s.png" % n)
	# Layers are drawn from low z to high z: background, dinos, front effects, then the text on top.
	world = Node2D.new()
	add_child(world)
	_layer(world, _paint_back, 0)
	_layer(world, func(c): Maps.paint_still(c, self, map), 0, func(): return map * 3 + hour)
	_layer(world, _paint_mid, 0)
	_layer(world, _paint_front, 20)
	world.add_child(Dark.new(self))
	_layer(self, _paint_hud, 50)
	# On-screen buttons for phones.
	touch = TouchPad.new()
	touch.font = font
	touch.z_index = 60
	add_child(touch)
	_build_rocks()
	_layer(self, _paint_turn, 70)
	_layer(self, badges.paint_toast, 65)
	_load_prefs()
	Sfx.music(true, Sfx.QUIET)

# Your dino and the computer's difficulty are remembered between visits.
const PREFS := "user://prefs.cfg"
var last_map := -1   # arena played last visit, -1 once it has been restored

func _load_prefs() -> void:
	var f := ConfigFile.new()
	if f.load(PREFS) != OK: return
	level = clampi(f.get_value("last", "level", 1), 0, 3)
	for i in 2:
		picks[i] = clampi(f.get_value("last", "pick%d" % i, i), 0, Tuning.DINOS.size() - 1)
	last_map = clampi(f.get_value("last", "map", -1), -1, Maps.LIST.size() - 1)

func _remember(key: String, value: int) -> void:
	var f := ConfigFile.new()
	f.load(PREFS)
	f.set_value("last", key, value)
	f.save(PREFS)

# Makes one see-through layer that is painted by the function handed to it.
func _layer(parent: Node, paint: Callable, z: int, shows := Callable()) -> void:
	var l := PaintLayer.new()
	l.shows = shows
	l.paint = paint
	l.z_index = z
	parent.add_child(l)

# ---------------------------------------------------------------- round setup

# Places the three platforms and decides when each one will collapse.
func _build_rocks() -> void:
	var times := [Tuning.ROCK_BREAKS[0], Tuning.ROCK_BREAKS[2], Tuning.ROCK_BREAKS[1]]
	# Half the time, flip which side breaks first.
	if rng.randf() < 0.5: times.reverse()
	rocks = [
		{x = 20.0, w = 170.0, tex = "slab_a", breaks = times[0] * 60, fall = 0.0, vy = 0.0},
		{x = 230.0, w = 180.0, tex = "slab_b", breaks = times[1] * 60, fall = 0.0, vy = 0.0},
		{x = 450.0, w = 170.0, tex = "slab_a", breaks = times[2] * 60, fall = 0.0, vy = 0.0},
	]
	# Remember where each platform started so swaying branches can swing around that spot.
	for i in rocks.size():
		rocks[i].home = rocks[i].x
		rocks[i].x += _sway(i, 0)

# The settings of the arena being played (see maps.gd).
func arena() -> Dictionary:
	return Maps.LIST[map]

# How far platform number i has swayed at a given moment. It is 0 on maps without swaying.
func _sway(i: int, at: int) -> float:
	return sin(at * 0.018 + i * 2.4) * float(arena().sway)

# Starts a fresh match: clear the score, pick the arena, start round one.
func start_match() -> void:
	wins = [0, 0]
	hits = [0, 0]
	best_combo = [0, 0]
	round_no = 1
	mood = _new_mood()
	if rung >= 0 and climb.is_empty(): _new_climb()
	if rung >= 0: map = climb[rung][1]
	if story.active: map = int(story.mission().map)
	if survival.active: map = survival.map
	if hunt.active: map = hunt.arena()
	if deep.active: map = 2
	if night.active: map = int(dig.kept[night.who].map)
	start_round()

# The first few fights are against a plain rival. After that every match draws a temperament.
func _new_mood() -> int:
	if online or daily.active or story.active or tutorial.active or hunt.active or night.active or deep.active or not vs_cpu or rung == RUNGS.size() - 1: return Cpu.PLAIN
	return randi() % Cpu.MOODS.size() if badges.won_total >= 3 else Cpu.PLAIN

# Every round of a match, every wave and every ladder fight moves the day along.
func _new_hour() -> int:
	if map == 5 or daily.active or tutorial.active: return 0
	return ((survival.wave if survival.active else (rung + 1 if rung >= 0 else (hunt.level if hunt.active else round_no))) - 1) % 3

# What to say under the title of a plain round: the rule, or else what the rival is like.
func _about_round() -> String:
	if vs_cpu and not demo and rules.now == 0 and mood > 0: return Cpu.MOODS[mood]
	return str(rules.LIST[rules.now].say)

# Every ladder run meets other dinos in other arenas. The boss is always the giant T. Rex on the Volcano.
func _new_climb() -> void:
	var who := range(Tuning.DINOS.size()).filter(func(d): return d != picks[0])
	var maps := range(Maps.LIST.size()).filter(func(m): return m != 1)
	who.shuffle()
	maps.shuffle()
	climb = []
	for i in RUNGS.size() - 1: climb.append([who[i], maps[i]])
	climb.append([2, 1])

# Resets the arena and creates two new dinos for the next round.
func start_round() -> void:
	if daily.active: rng.seed = daily.seed_value     # same rocks and bone drops for everyone
	# Remove the old dinos and empty every list.
	for f in fighters: f.queue_free()
	fighters.clear()
	bones.clear()
	thrown.clear()
	meteors.clear()
	words.clear()
	bits_fx.clear()
	_build_rocks()
	# Create the dinos. i is 0 for the left one and 1 for the right one. A pack hunt has a third.
	for i in (3 if hunt.active or (deep.active and deep.pair) else 2):
		var f := Fighter.new()
		f.z_index = 10 + i
		world.add_child(f)
		# The last ladder fight is a boss: bigger, redder and starting with more bones.
		var boss := i == 1 and rung == RUNGS.size() - 1
		f.dino = hunt.who(i) if hunt.active else picks[mini(i, 1)]
		if i == 1 and rung >= 0: f.dino = climb[rung][0]
		if i == 1 and night.active: f.dino = night.who
		if party.active: f.dino = party.who[party.up[i]]
		f.giant = boss
		f.setup(self, i, 105.0 if i == 0 else 535.0)
		if i == 0 and not (online or demo or tutorial.active or party.active): f.tex = skins.sheet(f.dino)
		if boss:
			f.bones = BOSS_BONES
			f.size = 1
			f.self_modulate = Color(1.0, 0.55, 0.5)
		fighters.append(f)
		cpus[i] = Cpu.new()
		cpus[i].level = level
		if i == 1: cpus[i].mood = mood
		if rung >= 0: cpus[i].level = RUNGS[rung]
	# Tell each dino who its opponent is.
	fighters[0].foe = fighters[1]
	fighters[1].foe = fighters[0]
	# Drop the first bone and set the timers for this round.
	drop_bone(Vector2(320, 40), Vector2.ZERO, -1)
	fight_ticks = 0
	hour = _new_hour()
	monster.reset()
	next_bone = 420
	golden_at = rng.randi_range(12, 32) * 60
	event = rng.randi_range(SHOWER, QUAKE)
	event_at = rng.randi_range(18, 40) * 60
	if absi(event_at - golden_at) < 180: event_at = golden_at + 180   # one banner at a time
	next_meteor = int(arena().bombs) * 60
	hitstop = 0
	finishing = 0
	touched = [false, false, false, false]
	shake = 0.0
	winner = -1
	limit = Tuning.ROUND_SECONDS * 60
	# Let the current game mode change the rules before the round begins.
	if story.active: story.apply()
	if tutorial.active: tutorial.apply()
	if daily.active: daily.apply()
	if survival.active: survival.apply()
	if hunt.active: hunt.apply()
	if night.active: night.apply()
	if deep.active: deep.apply()
	settings.apply()
	rules.apply()
	nest.apply()
	replay.clear()
	set_mode("intro")
	Sfx.tempo(1.0)
	Sfx.music(true, Sfx.BOSS if deep.active or (survival.active and survival.giant()) else Sfx.ARENAS[map])

# Switches screen (menu, intro, fight, result and so on) and restarts that screen's clock.
func set_mode(m: String) -> void:
	mode = m
	clock = 0
	pick = 0
	if m == "result": words.clear()     # nothing may float over the result card
	if not m in ["intro", "fight", "impact", "replay", "result"]: Sfx.music(true, Sfx.QUIET)

# ---------------------------------------------------------------- the tick

# Godot calls this 60 times a second. It handles screen-wide things, then moves the match on.
func _physics_process(_d: float) -> void:
	ticks += 1
	if not online or mode in ["lobby", "select", "map"]: clock += 1
	net.poll()
	# Show touch buttons only during a fight, and pause a phone that is held upright.
	touch.visible = touch.seen and kept.is_empty() and (vs_cpu or online) and mode in ["intro", "fight"] and not leaving
	var win := DisplayServer.window_get_size()
	upright = phone and win.y > win.x
	if upright:
		touch.visible = false
		if mode in ["fight", "intro"] and not online: _pause()
	# Screen shake fades out a little every tick.
	if shake > felt + 2.0 and not demo and mode != "replay": Pad.buzz(minf(1.0, shake / 20.0) * settings.shake())
	shake = maxf(0.0, shake * 0.86 - 0.05)
	felt = shake
	var far := shake * settings.shake()
	world.position = Vector2(randf_range(-far, far), randf_range(-far, far)).round() if mode != "paused" else Vector2.ZERO
	_step_show()
	if mode in ["paused", "settings"]: return
	# Online games only move when both players' buttons have arrived (see net.gd).
	if online:
		if mode == "select":
			if chosen and net.their_pick >= 0: _start_online()
		elif mode not in ["lobby", "map"]: _online_step()
		return
	_step_mode([])

## Leave the title alone for a while and two computers fight on it, until someone presses a button.
const SHOW_AFTER := 40 * 60
var idle := 0
var felt := 0.0     # last tick's shake, to tell when a new hit lands
var kept := {}     # what the menu goes back to afterwards. Empty when no show is on.

func _step_show() -> void:
	idle = idle + 1 if mode == "menu" and not demo else 0
	if idle > SHOW_AFTER: _start_show()
	elif not kept.is_empty() and mode == "result" and clock > 200: _end_show()

func _start_show() -> void:
	kept = {picks = picks.duplicate(), rung = rung, vs_cpu = vs_cpu, choice = rules.choice, level = level}
	idle = 0
	demo = true
	vs_cpu = true
	rung = -1
	level = 2
	rules.choice = [0, 0, Rules.HAT, Rules.FUSE].pick_random()
	var who := range(Tuning.DINOS.size())
	who.shuffle()
	picks = [who[0], who[1]]
	map = randi() % Maps.LIST.size()
	start_match()

func _end_show() -> void:
	picks = kept.picks
	rung = kept.rung
	vs_cpu = kept.vs_cpu
	rules.choice = kept.choice
	level = kept.level
	kept = {}
	demo = false
	_to_menu()

## One tick of the match. given holds both players' buttons when playing online.
func _step_mode(given: Array) -> void:
	# Do a different job depending on which screen we are on.
	match mode:
		# Countdown before the fight.
		"intro":
			for f in fighters: f._animate(0)
			if clock % 40 == 1 and clock < 90: Sfx.play("tick")
			_step_bones()
			if clock >= 100: set_mode("fight")
		# The fight itself. "hitstop" freezes it for a few ticks to make hits feel heavy.
		"fight":
			if hitstop > 0: hitstop -= 1
			elif finishing > 0: _step_finish()
			else: _fight_tick(given)
		# The asteroid has landed: show the flash, then the result.
		"impact":
			if clock == 6:     # the light goes straight through everyone
				for f in fighters: f.tex = art[f.kind().art + "_bones"]
			if clock > 34: _step_fx()
			if clock == 100: _end_round()
		"replay": replay.step()
		"dig": dig.tick()
		# Results screen: let the leftover effects finish.
		"result":
			_step_fx()
			nest.cheer()
			for f in fighters:
				if f.state == "dead": f.step(0)
				else:
					if (f.id == winner and not brawl.on()) or (brawl.on() and f.id == brawl.champion) or ((hunt.active or deep.active) and f.id == 2 and winner == 0):   # the winner roars over and over
						f.state = "roar"
						f.t = 16 + clock % 15
					f._animate(0)
	if mode != "fight" or hitstop == 0: _step_words()

## The last moment of a knockout: everything moves at a third of the speed, then the result shows.
func _step_finish() -> void:
	finishing -= 1
	if finishing % 3 == 0:
		for f in fighters:
			if f.state == "dead": f.step(0)
			else: f._animate(0)
		_step_bones()
		_step_fx()
		replay.record()
	if finishing > 0: return
	if replay.wanted(): replay.start()
	else: _end_round()

# One tick of fighting: read the buttons, move everything, then check whether the round is over.
func _fight_tick(given: Array) -> void:
	fight_ticks += 1
	# Get each dino's buttons from the right place: online, computer, or keyboard and touch.
	for i in fighters.size():
		var bits: int
		if not given.is_empty(): bits = given[i]
		elif fighters[i].friend or (i == 1 and (tutorial.active or (training.on() and training.still and vs_cpu))): bits = 0
		elif hunt.active: bits = hunt.buttons(i)
		elif deep.active and deep.pair: bits = deep.buttons(i)
		elif ball.on() and (demo or (i == 1 and vs_cpu)): bits = ball.think(fighters[i])
		elif demo or (i == 1 and vs_cpu) or i > 1: bits = cpus[i].think(fighters[i], fighters[i].foe, self)
		else:
			bits = Pad.read(i)
			if i == 0 and vs_cpu: bits |= Pad.read(1) | touch.bits
		fighters[i].step(bits)
	# Random event sounds, then move platforms, bones, meteors and effects.
	if fight_ticks == event_at: Sfx.play("roar", 0.6)
	if flooded(): shake = maxf(shake, 1.5)
	_step_rocks()
	_step_thrown()
	_step_bones()
	_step_meteors()
	_step_geysers()
	twister.tick()
	monster.tick()
	_step_stampede()
	_step_wind()
	_step_quake()
	_step_current()
	nest.tick()
	# Bone rain: free bones keep dropping while the event lasts.
	if event_on(RAIN) and fight_ticks % 45 == 0:
		drop_bone(Vector2(rng.randf_range(80.0, 560.0), -8.0), Vector2.ZERO, -1)
	_step_fx()
	# Tick-tock warning for the last ten seconds.
	var left := limit - fight_ticks
	if left <= 600 and left > 0 and left % 60 == 0: Sfx.play("tick", 1.0 if left > 180 else 1.5)
	if left == 600: Sfx.tempo(1.12)     # the music hurries for the last ten seconds
	if daily.active: daily.tick()
	if survival.active: survival.tick()
	badges.watch()
	replay.record()
	# Story and tutorial have their own rules for winning, so they stop here.
	if story.active:
		story.judge()
		return
	if tutorial.active:
		tutorial.tick()
		return
	if hunt.active:
		hunt.tick()
		return
	if brawl.on():
		brawl.tick()
		return
	if ball.on():
		ball.tick()
		return
	if hat.on() and hat.tick(): return
	if fuse.on(): fuse.tick()
	if training.on():
		training.tick()
		return
	if deep.active and deep.tick(): return
	if night.active and night.tick(): return     # it is about to get up again
	# Normal rules: a dead dino loses.
	var dead := [fighters[0].state == "dead", fighters[1].state == "dead"]
	if dead[0] or dead[1]:
		winner = -1 if dead[0] and dead[1] else (1 if dead[0] else 0)
		var how: String = fighters[1 - winner].lost_by if winner >= 0 else ""
		reason = "Swallowed by the " + str(arena().pit) if how == "tar" else ("Picked clean to the last bone" if how == "bones" else "Both dinos are gone")
		finishing = FINISH_TICKS
		replay.mark()
	# Time ran out: the asteroid lands and the dino with more bones wins.
	elif left <= 0:
		var a := fighters[0].bones
		var b := fighters[1].bones
		winner = -1 if a == b else (0 if a > b else 1)
		reason = "%d bones to %d" % [maxi(a, b), mini(a, b)] if a != b else "Same weight. Both extinct."
		Sfx.music(false)
		Sfx.play("impact")
		shake = 26.0
		set_mode("impact")

# Records the winner and shows the result screen.
var buried := false     # tell a new player where the loser went
func _end_round() -> void:
	if daily.active: daily.finish(winner == 0)
	if survival.active: survival.finish(winner == 0)
	if hunt.active: hunt.finish(winner == 0)
	if night.active: night.finish(winner == 0)
	if deep.active: deep.finish(winner == 0)
	if party.active: party.finish(winner)
	badges.finish(winner == 0)
	badges.ladder(winner == 0)
	if winner >= 0 and fighters[1 - winner].state == "dead" and not (night.active and winner == 0): fossils.bury(fighters[1 - winner])
	buried = winner == 0 and vs_cpu and fighters[1].state == "dead" and not night.active and dig.kept.is_empty()
	if winner >= 0: wins[winner] += 1
	set_mode("result")

# How many round wins are needed to take the match.
## Ladder fights are a single round.
func needed() -> int:
	if story.active: return story.rounds()
	return 1 if rung >= 0 or daily.active or survival.active or hunt.active or night.active or deep.active or party.active or brawl.on() or ball.on() else (Tuning.ROUNDS_TO_WIN if online else settings.rounds)

# True once someone has that many wins.
func match_over() -> bool:
	return maxi(wins[0], wins[1]) >= needed()

# ---------------------------------------------------------------- rocks

# Which platform is under this x position? Returns -1 if it is open pit.
func rock_under(x: float) -> int:
	for i in rocks.size():
		var r: Dictionary = rocks[i]
		if r.fall == 0.0 and x >= r.x and x <= r.x + r.w: return i
	return -1

# True while the chosen random event is actually happening.
func event_on(kind: int) -> bool:
	if rules.forces(kind): return true     # some match rules keep an event going
	var t := fight_ticks - event_at - EVENT_WARN
	return event == kind and t >= 0 and t < EVENT_LEN

# True while the tide has the platforms under water.
func flooded() -> bool:
	return event_on(TIDE)

## Where the top of the pit is right now. It swells up and drains away over half a second.
func surface() -> float:
	if not flooded(): return TAR_Y
	var t := fight_ticks - event_at - EVENT_WARN
	return TAR_Y - TIDE_RISE * clampf(minf(t, EVENT_LEN - t) / 30.0, 0.0, 1.0)

# The height a thing lands on at this x position: platform or pit.
func floor_at(x: float) -> float:
	return ROCK_Y if rock_under(x) >= 0 else TAR_Y

# The closest safe spot on a platform that is not about to break. Used by the computer and flyers.
func nearest_rock(x: float) -> float:
	var best := -1.0
	for r in rocks:
		if r.fall > 0.0 or r.breaks - fight_ticks < 90: continue
		var c := clampf(x, r.x + 24, r.x + r.w - 24)
		if best < 0 or absf(c - x) < absf(best - x): best = c
	return best

# Sways, cracks and drops the platforms.
func _step_rocks() -> void:
	for i in rocks.size():
		var r: Dictionary = rocks[i]
		if r.fall == 0.0 and float(arena().sway) > 0.0: _move_rock(i)
		# Thin ice: every dino standing on it brings the break closer.
		if r.fall == 0.0 and arena().wear and fight_ticks > 600 and r.breaks > fight_ticks + 150:
			for f in fighters:
				if f.state != "dead" and f.on_ground and rock_under(f.position.x) == i: r.breaks -= 1
		# Time is up for this platform: shake, make debris and start it falling.
		if r.fall == 0.0 and fight_ticks >= r.breaks:
			r.fall = 0.1
			shake = 9.0
			Sfx.play("crack")
			for k in 16: _fx(Vector2(r.x + randf() * r.w, ROCK_Y + 4), Vector2(randf_range(-2, 2), randf_range(-5, -1)), Color("b87e60"), 4)
			splash(r.x + 20, 10)
			splash(r.x + r.w - 20, 10)
		# Already falling: fall faster each tick.
		elif r.fall > 0.0:
			r.vy += 0.06
			r.fall += r.vy

## Branches sway. Whatever is on one rides along, and anything down in the pit gets shoved aside.
func _move_rock(i: int) -> void:
	var r: Dictionary = rocks[i]
	# Work out how far it moved and who was standing or lying on it, then move them along.
	var nx: float = r.home + _sway(i, fight_ticks)
	var dx: float = nx - r.x
	var riders := fighters.filter(func(f: Fighter): return f.on_ground and f.position.y <= ROCK_Y + 1 and rock_under(f.position.x) == i)
	var lying := bones.filter(func(b): return b.v == Vector2.ZERO and b.p.y < ROCK_Y and rock_under(b.p.x) == i)
	r.x = nx
	for f in riders: f.position.x = clampf(f.position.x + dx, 24.0, 616.0)
	for b in lying: b.p.x = clampf(b.p.x + dx, 24.0, 616.0)
	for f in fighters:
		if f.position.y > ROCK_Y + 8 and rock_under(f.position.x) == i:
			f.position.x = clampf(r.x - 1.0 if f.position.x < r.x + r.w * 0.5 else r.x + r.w + 1.0, 24.0, 616.0)

# ---------------------------------------------------------------- bones

# Puts a new loose bone into the arena. "from" is the dino that lost it, or -1 for nobody.
func drop_bone(p: Vector2, v: Vector2, from: int) -> void:
	bones.append({p = p, v = v, age = 0, from = from, tar = 0.0, spin = rng.randf() * 6.0})

# Spawns new bones, moves them, and lets dinos eat them.
func _step_bones() -> void:
	# Every so often a new bone pops out of the pit, up to four at once.
	if mode == "fight":
		next_bone -= 1
		if next_bone <= 0 and bones.size() < 4:
			next_bone = story.bone_gap() if story.active else 480
			var x := rng.randf_range(70, 570)
			drop_bone(Vector2(x, TAR_Y), Vector2(rng.randf_range(-0.6, 0.6), -7.5), -1)
			splash(x, 12)
			Sfx.play("splat", 1.3)
	# The golden bone, worth three. Some modes drop it more than once.
	if mode == "fight" and fight_ticks == golden_at:
		_drop_golden()
		if story.active and story.mission().goal == "gold": golden_at += 660
		if daily.active and daily.twist == 0: golden_at += 600
	# Simple physics: fall, bounce off the side walls, settle, and slowly sink if left in the pit.
	for b in bones:
		if b.has("held"): continue     # up in the twister
		b.age += 1
		var ground := floor_at(b.p.x) - 6.0
		if b.p.y < ground or b.v.y < 0:
			b.v.y += 0.3
			b.p += b.v
			b.spin += 0.25
			if b.p.x < 24 or b.p.x > 616: b.v.x *= -1
			b.p.x = clampf(b.p.x, 24, 616)
			if b.v.y > 0 and b.p.y >= ground:
				b.p.y = ground
				b.v = Vector2(b.v.x * 0.5, -b.v.y * 0.4) if b.v.y > 2.0 and ground < 290 else Vector2.ZERO
		else:
			b.p.y = ground
			b.v = Vector2.ZERO
			if ground > 290: b.tar += 1.0 / 540.0
	if mode != "fight": return
	# Pickups: a dino touching a bone eats it. If both touch it, the closer one gets it.
	for b in bones:
		if b.has("held"): continue
		var takers := fighters.filter(func(d: Fighter): return not ((tutorial.active or hunt.active or deep.active) and d.id == 1) and not rules.full(d) and d.state != "dead" and b.age > (44 if b.from == d.id else 18) and d.hurtbox().grow(5.0 + float(d.kind().get("grab", 0.0))).has_point(b.p) and d.state != "stun")
		if takers.is_empty(): continue
		var f: Fighter = takers[0]
		if takers.size() > 1 and absf(takers[1].position.x - b.p.x) < absf(f.position.x - b.p.x): f = takers[1]
		b.tar = 9.0
		if b.has("gold") and f.id == 0: badges.earn("gold")
		if story.active:
			if b.has("gold"): story.golden_taken(f)
			if f.id == 0: story.grabbed += 1
		for i in 6: _fx(b.p, Vector2(randf_range(-2, 2), randf_range(-3, 0)), CREAM, 2)
		for k in (GOLDEN_WORTH if b.has("gold") else 1): f.gain_bone()
	# Remove eaten and sunken bones.
	bones = bones.filter(func(b): return b.tar < 1.0)

## Falls from the sky onto a platform that's still standing.
func _drop_golden() -> void:
	var up := rocks.filter(func(r): return r.fall == 0.0)
	var x := rng.randf_range(90, 550)
	if not up.is_empty():
		var r: Dictionary = up[rng.randi() % up.size()]
		x = r.x + rng.randf_range(30.0, r.w - 30.0)
	drop_bone(Vector2(x, 40), Vector2.ZERO, -1)
	bones.back().gold = true
	bones.back().v.y = 0.1
	Sfx.play("grow", 1.4)

# Adds a thrown bone to the air. Its strength is set by who threw it.
func throw_bone(p: Vector2, v: Vector2, who: Fighter) -> void:
	thrown.append({p = p, v = v, who = who, power = who.power(), spin = 0})

## Thrown bones fly until they hit the other dino or land. Either way they become loose bones anyone can grab.
func _step_thrown() -> void:
	var flying := []
	# Move each one, leaving a small trail.
	for b in thrown:
		b.v.y += Tuning.THROW.drop
		b.p += b.v
		b.spin += 1
		if b.spin % 3 == 0: _fx(b.p, Vector2.ZERO, CREAM, 2)
		var foe: Fighter = b.who.foe
		if brawl.on():     # it hits the first dino it meets
			for o: Fighter in fighters:
				if o != b.who and o.state != "dead" and o.safe == 0 and o.hurtbox().grow(6).has_point(b.p): foe = o
		var dir := 1 if b.v.x > 0 else -1
		# It hit the other dino: knock that dino back and leave a loose bone.
		if foe.safe == 0 and foe.state != "dead" and foe.hurtbox().grow(6).has_point(b.p):
			drop_bone(b.p, Vector2(-dir * 1.2, -4.0), foe.id)
			foe.take_hit(Tuning.THROW, dir, b.power)
			if story.active and b.who.id == 0: story.hits += 1
			if b.who.id == 0: badges.threw()
			if b.who.id == 0 and b.has("sent_back"): badges.earn("sender")
			if tutorial.active and b.who.id == 0: tutorial.threw()
		# It hit a wall or the ground: it becomes a loose bone.
		elif b.p.x < 24 or b.p.x > 616 or b.p.y >= floor_at(b.p.x) - 6:
			b.p = Vector2(clampf(b.p.x, 24, 616), minf(b.p.y, floor_at(b.p.x) - 7))
			drop_bone(b.p, Vector2(0, -2.5), b.who.id)
		else: flying.append(b)
	thrown = flying

# True when the other dino's thrown bone is getting close. The computer uses this to dodge.
func throw_incoming(f: Fighter) -> bool:
	return thrown.any(func(b): return b.who != f and absf(b.p.x - f.position.x) < 120)

# A honk sends the other side's thrown bones back the way they came.
func blow_back(f: Fighter) -> void:
	for b in thrown:
		if b.who != f and b.v.x * f.face < 0 and absf(b.p.x - f.wave_x) < 20.0:
			b.who = f
			b.sent_back = true
			b.v = Vector2(-b.v.x, minf(b.v.y, -1.0))
			b.power = f.power()
			say(f, "Return to sender!")

# The roar: drags nearby bones toward a dino.
func pull_bones(f: Fighter, radius: float) -> void:
	for b in bones:
		var d: float = f.position.x - b.p.x
		if absf(d) < radius:
			if b.has("held"): twister.let_go(b, Vector2(signf(d) * 3.0, -2.0))     # a roar pulls it out of the twister
			b.p.x += signf(d) * minf(absf(d), 5.0)
			b.tar = maxf(0.0, b.tar - 0.01)

# Where the best bone to chase is. The golden one comes first.
func nearest_bone(x: float) -> float:
	var best := -1.0
	for b in bones:
		if b.has("gold") and b.tar < 0.8 and not b.has("held"): return b.p.x     # worth crossing the arena for
	for b in bones:
		if b.tar < 0.8 and not b.has("held") and (best < 0 or absf(b.p.x - x) < absf(best - x)): best = b.p.x
	return best

# ---------------------------------------------------------------- meteors

# Decides when meteors fall, warns where, and hurts whoever is under them.
func _step_meteors() -> void:
	next_meteor -= 1
	if event_on(SHOWER): next_meteor = mini(next_meteor, 26)
	if next_meteor <= 0 and fight_ticks < limit - 90:
		# They fall more often late in the round.
		var late := float(fight_ticks) / limit
		next_meteor = int(lerpf(230, 90, clampf((late - 0.45) * 2.0, 0, 1)) * float(arena().often))
		var x := rng.randf_range(50, 590)
		# About half are aimed near one of the dinos.
		if rng.randf() < 0.55: x = clampf(fighters[rng.randi() % 2].position.x + rng.randf_range(-40, 40), 50, 590)
		meteors.append({x = x, y = -30.0, wait = 62})
	# Each waits (showing a warning mark), then drops until it hits something.
	for m in meteors:
		if m.wait > 0:
			m.wait -= 1
			continue
		m.y += 11.0
		_fx(Vector2(m.x + (TAR_Y - m.y) * 0.25, m.y), Vector2(1, -1), HOT, 3)
		if m.y >= floor_at(m.x) - 8:
			m.wait = -1
			shake = 9.0
			Sfx.play("heavy", 0.7)
			for i in 18: _fx(Vector2(m.x, m.y), Vector2(randf_range(-4, 4), randf_range(-6, 0)), [HOT, Color("e8602c"), CREAM][i % 3], 4)
			for f in fighters:
				if f.safe == 0 and f.state != "dead" and f.hurtbox().grow(12).has_point(Vector2(m.x, minf(m.y, f.position.y - 4))):
					f.take_hit({crack = 100, push = 5.0, stun = 24, sky = true}, 1 if f.position.x > m.x else -1, 1.0)
	meteors = meteors.filter(func(m): return m.wait >= 0)

# True if a meteor is about to land near x.
func meteor_near(x: float, r: float) -> bool:
	return meteors.any(func(m): return absf(m.x - x) < r)

# ---------------------------------------------------------------- gale

## Which way the gale blows this round. Both online games work out the same answer.
func wind_dir() -> float:
	return 1.0 if int(event_at / 60.0) % 2 == 0 else -1.0

## Shoves every dino that is not stuck in the pit.
func _step_wind() -> void:
	if not event_on(WIND): return
	for f in fighters:
		if f.state != "dead" and not f.in_tar():
			f.position.x = clampf(f.position.x + 0.9 * wind_dir(), 24.0, 616.0)

# On the river, the water carries off everything in it that is not held back by a raft.
func _step_current() -> void:
	var pull: float = arena().get("current", 0.0) * wind_dir()
	if pull == 0.0: return
	for f in fighters:
		var x := clampf(f.position.x + pull, 24.0, 616.0)
		if f.in_tar() and rock_under(x) < 0: f.position.x = x
	for b in bones:
		var x := clampf(b.p.x + pull, 24.0, 616.0)
		if b.v == Vector2.ZERO and rock_under(b.p.x) < 0 and rock_under(x) < 0: b.p.x = x

# Every so often the ground heaves and tosses anyone standing idle.
func _step_quake() -> void:
	if not event_on(QUAKE): return
	shake = maxf(shake, 2.0)
	if fight_ticks % 3 == 0: _fx(Vector2(randf_range(20.0, 620.0), randf_range(0.0, 70.0)), Vector2(0, 2.0), Color("a8826a"), 4)   # falling grit
	if fight_ticks % 80 != 0: return
	shake = 10.0
	Sfx.play("impact", 0.6)
	for f in fighters:
		if f.state == "free" and f.on_ground and not f.in_tar():
			f.vel.y = -4.5
			f.on_ground = false

# Pale streaks racing the way the wind blows.
func _paint_wind(c: CanvasItem) -> void:
	for i in 26:
		var x := fposmod(i * 83.0 + fight_ticks * 9.0 * wind_dir(), 720.0) - 40.0
		var y := 40.0 + (i * 47) % 250
		c.draw_line(Vector2(x, y), Vector2(x + 30.0, y), Color(1.0, 0.95, 0.85, 0.4), 1.0)

# ---------------------------------------------------------------- stampede

## Where runner k of the herd is. They cross left to right, one behind another.
func herd_x(k: int) -> float:
	return float(fight_ticks - event_at - EVENT_WARN) * 3.2 - 40.0 - k * 90.0

# Anyone standing in the way gets trampled into the air. Jumping or flying over is safe.
func _step_stampede() -> void:
	if not event_on(STAMPEDE): return
	if fight_ticks % 12 == 0: shake = maxf(shake, 1.2)
	for k in 5:
		var x := herd_x(k)
		for f in fighters:
			if f.state == "dead" or f.safe > 0 or absf(f.position.x - x) > 18.0: continue
			if f.position.y < ROCK_Y - 14 or f.position.y > ROCK_Y + 30: continue
			f.go("stun")
			f.stun_for = 24
			f.vel = Vector2(4.0, -6.0)
			f.on_ground = false
			f.safe = 45
			say(f, "Trampled!")
			Sfx.play("heavy")

# The herd is a row of small bone-colored raptors.
func _paint_stampede(c: CanvasItem) -> void:
	if not skins.cache.has(3): skins.cache[3] = skins._paint(art[Tuning.DINOS[0].art + "1"], 3)
	for k in 5:
		var x := herd_x(k)
		if x > -60.0 and x < 700.0: _dino(c, skins.cache[3], int(ticks / 4.0 + k) % 6 + 2, Vector2(x, ROCK_Y), 0.7, 1)

# ---------------------------------------------------------------- geysers

const GEYSERS := [210.0, 430.0]   # the two gaps between the platforms
const GEYSER_EVERY := 300         # ticks between blasts from one geyser
const GEYSER_WARN := 210          # when it starts bubbling
const GEYSER_BLOW := 270          # when it erupts, until the cycle ends

## Where geyser k is in its cycle. The two take turns, and it only depends on the clock,
## so both players in an online game see the same blasts.
func geyser_phase(k: int) -> int:
	return (fight_ticks + k * 150) % GEYSER_EVERY

# Erupting geysers throw dinos and loose bones into the air. A blast also washes off the pit.
func _step_geysers() -> void:
	if not arena().get("geysers", false): return
	for k in GEYSERS.size():
		var x: float = GEYSERS[k]
		var p := geyser_phase(k)
		if p == GEYSER_WARN: Sfx.play("splat", 0.6)
		if p < GEYSER_BLOW: continue
		if p == GEYSER_BLOW:
			shake = 5.0
			splash(x, 24)
			Sfx.play("splat", 0.8)
		for f in fighters:
			if f.state != "dead" and absf(f.position.x - x) < 36.0 and f.position.y > ROCK_Y - 50:
				f.vel.y = -10.0
				f.on_ground = false
				f.sink = 0.0
		for b in bones:
			if absf(b.p.x - x) < 30.0 and b.p.y > ROCK_Y - 30 and b.v.y >= 0:
				b.v = Vector2(rng.randf_range(-2.0, 2.0), -8.0)
				b.p.y = minf(b.p.y, ROCK_Y - 12)
				b.tar = 0.0

# ---------------------------------------------------------------- effects

# Makes one little square particle.
func _fx(p: Vector2, v: Vector2, c: Color, s: int) -> void:
	bits_fx.append({p = p, v = v, life = randi_range(16, 34), c = c, s = s})

# A spray of particles when a hit connects.
func burst(p: Vector2, dir: int, n: int) -> void:
	for i in n: _fx(p, Vector2(dir * randf_range(0.5, 5), randf_range(-4, 2)), [CREAM, HOT, Color("ae2334")][i % 3], 4 if i % 2 else 2)

## Pale puffs to either side when a dino comes down hard. Bigger dinos raise more.
func dust(p: Vector2, big: int) -> void:
	for i in 8 + big * 5:
		var side := 1 if i % 2 else -1
		_fx(p + Vector2(side * randf_range(6, 20), -2), Vector2(side * randf_range(0.5, 2.6), randf_range(-1.8, -0.4)), Color("d9b99a"), 4 if i % 3 else 2)

# A spray of tar, lava, water or mud from the pit.
func splash(x: float, n: int) -> void:
	for i in n: _fx(Vector2(x + randf_range(-22, 22), surface()), Vector2(randf_range(-2, 2), randf_range(-5, -1.5)), Maps.SPLASH[map][0 if i % 3 else 1], 4)

# Floats a short word above a dino, such as "Apex!".
func say(f: Fighter, text: String) -> void:
	if mode != "result": words.append({who = f, text = text, age = 0})

# Moves particles and removes the old ones.
func _step_fx() -> void:
	for b in bits_fx:
		b.p += b.v
		b.v.y += 0.25
		b.life -= 1
	bits_fx = bits_fx.filter(func(b): return b.life > 0 and b.p.y < 330)

# Ages the floating words and removes them after a second.
func _step_words() -> void:
	for w in words: w.age += 1
	words = words.filter(func(w): return w.age < 60 and is_instance_valid(w.who))

# ---------------------------------------------------------------- painting

# How close the end is, from 0 to 1. It drives the red sky and the size of the asteroid.
func doom() -> float:
	if mode in ["menu", "play", "help", "select", "map", "lobby", "daily", "badges", "dig"] or (mode in ["paused", "settings"] and fighters.is_empty()): return 0.42
	if mode in StoryMode.SCREENS: return 0.15 + story.m / 60.0
	if story.active:     # the sky gets worse as the story goes on
		if story.mission().goal != "sink": return clampf(story.m / 50.0 + 0.2 * fight_ticks / limit, 0, 1)
	return clampf(float(fight_ticks) / limit, 0, 1)

# Draws everything behind the dinos: sky, asteroid, scenery, platforms and meteor warnings.
func _paint_back(c: CanvasItem) -> void:
	var d := doom()
	Maps.paint_back(c, self, map, d)
	# The asteroid only ever gets closer.
	var k := pow(d, 2.2)
	var s := lerpf(0.55, 5.2, k)
	var at := Vector2(lerpf(470, 330, d), lerpf(66, 116, k))
	if mode == "impact":
		s = lerpf(5.2, 16.0, minf(1.0, clock / 22.0))
		at.y += clock * 5
	if mode in ["menu", "play", "help", "select", "map", "lobby", "daily", "badges"] or (mode == "settings" and fighters.is_empty()) or mode in ["story_pick", "story_list", "museum"]:
		s = 2.2
		at = Vector2(548, 84)
	for i in 5:
		var tail := at + Vector2(1, -0.9) * s * (10 + i * 11)
		Maps.dot(c, tail, s * (24 - i * 4), Color(1, 0.55, 0.25, 0.13))
	Maps.dot(c, at, s * 36, Color(1, 0.6, 0.25, 0.16))
	c.draw_texture_rect(art.asteroid, Rect2((at - Vector2(32, 32) * s).round(), (Vector2(64, 64) * s).round()), false)
	Maps.paint_far(c, self, map)

# Draws what moves in front of the still background: smoke, snow and the platforms.
func _paint_mid(c: CanvasItem) -> void:
	Maps.paint_scenery(c, self, map)
	c.draw_rect(Rect2(-40, 298, 720, 100), Color("22183e"))
	# Platforms shake shortly before they break.
	for r in rocks:
		if r.fall > 70: continue
		var shiver := 0.0
		var left: int = r.breaks - fight_ticks
		if mode == "fight" and r.fall == 0.0 and (left < 150 or deep.shaking(r)): shiver = 2.0 if int(ticks / 3.0) % 2 else 0.0
		Maps.paint_rock(c, self, map, r, r.x + shiver, ROCK_Y - 2 + r.fall + deep.lift(r), left)
	Maps.finish_rocks(c)
	for m in meteors:
		if int(ticks / 5.0) % 2 or m.wait < 20:
			var y := floor_at(m.x)
			c.draw_rect(Rect2(m.x - 18, y - 2, 36, 4), Color("ff5a36"))
			c.draw_rect(Rect2(m.x - 2, y - 22, 4, 12), Color("ff5a36"))
			c.draw_rect(Rect2(m.x - 2, y - 8, 4, 4), Color("ff5a36"))

# Draws everything in front of the dinos: bones, meteors, the pit, particles and warnings.
func _paint_front(c: CanvasItem) -> void:
	twister.paint(c)
	# Loose bones bob, glow, and blink when nearly swallowed.
	var seen := []
	for b in bones:
		var bob := roundf(sin(ticks * 0.12 + b.spin) * 2) if b.v == Vector2.ZERO else 0.0
		var p := Vector2(b.p.x, b.p.y + bob + b.tar * 16).round()
		if b.tar > 0.65 and int(ticks / 4.0) % 2: continue
		if flooded() and b.tar == 0.0: p.y = minf(p.y, surface() - 8)     # bones float
		seen.append([b, p])
	for one in seen:     # all the glows first, so they go to the graphics chip together
		var gold: bool = one[0].has("gold")
		Maps.dot(c, one[1], 26 if gold else 17, Color(1, 0.8, 0.2, 0.35) if gold else Color(1, 0.95, 0.75, 0.16))
	for one in seen:
		var b: Dictionary = one[0]
		var gold: bool = b.has("gold")
		var big := 1.4 if gold else 1.0
		var flat: bool = b.v == Vector2.ZERO or int(b.spin) % 2 == 0
		c.draw_set_transform(one[1], 0.0 if flat else PI / 2)
		c.draw_texture_rect(art.bone, Rect2(Vector2(-15, -9) * big, Vector2(30, 18) * big), false, Color(1.5, 1.1, 0.15) if gold else Color.WHITE)
		c.draw_set_transform(Vector2.ZERO)
		if gold:
			for k in 4:
				var a := ticks * 0.07 + k * PI / 2
				c.draw_rect(Rect2((one[1] + Vector2(cos(a), sin(a)) * 27).round(), Vector2(3, 3)), CREAM)
	nest.paint(c)
	if ball.on(): ball.paint(c)
	if hat.on() and mode != "result": hat.paint(c)
	if fuse.on() and mode != "result": fuse.paint(c)
	for b in thrown:
		c.draw_set_transform(b.p.round(), int(b.spin / 3.0) % 4 * PI / 2)
		c.draw_texture_rect(art.bone, Rect2(-20, -12, 40, 24), false)
		c.draw_set_transform(Vector2.ZERO)
	for m in meteors:
		if m.wait == 0:
			c.draw_texture_rect(art.meteor, Rect2(m.x + (TAR_Y - m.y) * 0.25 - 14, m.y - 14, 28, 28), false)
	# The pit covers anything that has sunk below the surface.
	monster.paint(c)
	Maps.paint_pit(c, self, map, surface())
	monster.paint_over(c)
	deep.paint(c)
	fossils.paint(c)
	if arena().get("geysers", false): Maps.paint_geysers(c, self, surface())
	if event_on(STAMPEDE): _paint_stampede(c)
	if event_on(WIND): _paint_wind(c)
	if flooded():     # show where the drowned platforms are
		for r in rocks:
			if r.fall == 0.0: c.draw_rect(Rect2(r.x + 2, ROCK_Y, r.w - 4, 2), Color(1, 0.95, 0.75, 0.45))
	# Rock faces poke up in front of the tar line.
	for r in rocks:
		if r.fall == 0.0: c.draw_rect(Rect2(r.x + 4, TAR_Y + 6, r.w - 8, 2), Maps.PIT[map][1])
	for b in bits_fx:
		c.draw_rect(Rect2(b.p.round(), Vector2(b.s, b.s)), b.c)
	# "Mash jump" and "Jump!" warnings for a dino that is sinking.
	for f in fighters:
		if f.stuck() and mode == "fight":
			var pips: String = "O".repeat(f.mash) + "-".repeat(f.mash_needed() - f.mash)
			_text(c, "MASH JUMP!", Vector2(f.position.x, 316), 16, HOT, 1)
			_text(c, pips, Vector2(f.position.x, 334), 16, CREAM, 1)
		elif f.state != "dead" and f.in_tar() and f.sink > 0.45 and int(ticks / 6.0) % 2 and mode == "fight":
			_text(c, "Jump!", Vector2(f.position.x, 334), 16, HOT, 1)
	for i in words.size():
		var w: Dictionary = words[i]
		var up: float = w.age * 0.3
		for k in range(i + 1, words.size()):     # an older shout makes room for the newer ones below it
			if words[k].who == w.who: up = maxf(up, words[k].age * 0.3 + 18.0 * (words.size() - i - 1))
		_text(c, w.text, Vector2(w.who.position.x, w.who.position.y - 27 * w.who.px() - 16 - up), 16, HOT, 1)

## Covers everything on a phone held upright, where the game is too small to play.
func _paint_turn(c: CanvasItem) -> void:
	if not upright: return
	c.draw_rect(Rect2(0, 0, 640, 360), DARK)
	_text(c, "Turn your phone", Vector2(320, 165), 48, CREAM, 1)
	_text(c, "sideways to play", Vector2(320, 220), 32, HOT, 1)

# Draws outlined text. Every word in the game goes through here.
## align: 0 left, 1 center, 2 right
func _text(c: CanvasItem, s: String, p: Vector2, fs: int, col := CREAM, align := 0, f: Font = null) -> void:
	if f == null: f = bold
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if align == 1: p.x -= w / 2
	elif align == 2: p.x -= w
	p = p.round()
	if align == 1: p.x = clampf(p.x, 4, 636 - w)
	if holding:
		held.append([f, fs, p, s, col, true])
		return
	c.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4 if fs <= 16 else 8, DARK)
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

## A line of plain text, as big as fits. Small letters are hard to read in a small window, so
## size 8 is only for lines that are too long for the room they have.
func _line(c: CanvasItem, s: String, p: Vector2, col := CREAM, align := 1, room := 620.0) -> void:
	_text(c, s, p, 16 if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= room else 8, col, align, font)

# While the top layer is painted, its words are held back and then drawn together, sorted by font
# and size. Each font and size is one picture for the graphics chip, so sorting saves it a lot of
# swapping back and forth.
var holding := false
var held := []      # font, size, place, words, color, outlined?, and for a paragraph its width and align

func _flush(c: CanvasItem) -> void:
	holding = false
	var piles := {}
	for t in held: piles.get_or_add([t[0], t[1]], []).append(t)
	held.clear()
	for pile in piles.values():
		for t in pile:
			if t.size() > 6: c.draw_multiline_string_outline(t[0], t[2], t[3], t[7], t[6], t[1], -1, 4, DARK)
			elif t[5]: c.draw_string_outline(t[0], t[2], t[3], HORIZONTAL_ALIGNMENT_LEFT, -1, t[1], 4 if t[1] <= 16 else 8, DARK)
	for pile in piles.values():
		for t in pile:
			if t.size() > 6: c.draw_multiline_string(t[0], t[2], t[3], t[7], t[6], t[1], -1, t[4])
			else: c.draw_string(t[0], t[2], t[3], HORIZONTAL_ALIGNMENT_LEFT, -1, t[1], t[4])

# Draws the top layer.
func _paint_hud(c: CanvasItem) -> void:
	holding = mode != "dig"
	_paint_top(c)
	_flush(c)
	if shout.open(): shout.paint(c)

# What is on the top layer: menus, or the in-fight score, timer and messages.
func _paint_top(c: CanvasItem) -> void:
	skins.buttons.clear()
	if mode == "dig":
		dig.paint(c)
		return
	if mode in StoryMode.SCREENS:
		story.paint(c)
		return
	# On a menu screen there is nothing else to show.
	if mode in ["menu", "play", "help", "select", "map", "lobby", "daily", "badges", "settings"] or fighters.is_empty():
		_paint_menu(c)
		return
	if mode == "replay":
		replay.paint(c)
		return
	# A big shout over the slow-motion ending.
	if finishing > 0: _text(c, "Goal!" if ball.on() else ("Party!" if hat.on() and hat.worn.max() >= Hat.GOAL else "K.O.!"), Vector2(320, 140), 48, CREAM, 1)
	# Each player's name, bones, crack bar, size and round wins.
	if brawl.on(): brawl.paint_hud(c)
	var bone_at := []      # drawn after the bars, so all of them go in one batch
	for i in (0 if brawl.on() else fighters.size()):
		if i == 2 and mode == "result": continue     # the result panel sits there
		var f := fighters[i]
		var right := i == 1
		var dy := 74 if i == 2 else 0     # a hunting partner goes under player 1
		var team: Color = TEAM[i] if i < 2 else Color("b9a2ff")
		var label: String = ("Computer" if demo else "Player 1") if i == 0 else ("Boss" if rung == RUNGS.size() - 1 else ("Computer" if vs_cpu else "Player 2"))
		if online: label = "You" if i == net.side else "Rival"
		if not kept.is_empty(): label = card_name(f.dino)
		if story.active: label = story.Data.NAMES[f.dino]
		if tutorial.active: label = "You" if i == 0 else "Practice"
		if deep.active: label = "Mosasaur" if right else ("Player 2" if i == 2 else label)
		if night.active and right: label = StoryMode.Data.NAMES[night.who]
		if party.active: label = "Player %d" % (party.fought[i] + 1)
		if hunt.active: label = hunt.giant_name() if right else ("Player 2" if hunt.partner_is_person and i == 2 else ("Partner" if i == 2 else "Player 1"))
		var x := 628.0 if right else 12.0
		_text(c, label, Vector2(x, 20 + dy), 16, team, 2 if right else 0)
		if (hunt.active or (deep.active and deep.pair)) and not right and f.state == "dead" and mode in ["fight", "paused"] and finishing == 0:
			hunt.paint_down(c, i, Vector2(12, 42 + dy))
			continue
		# Two rows of bones is all that fits, so a huge pile gets a number too.
		if f.bones > 20: _text(c, "x%d" % f.bones, Vector2(236 if not right else 404, 46 + dy), 16, HOT, 2 if right else 0)
		for b in mini(f.bones, 20):
			var at := Vector2(10 + (b % 10) * 22, 26 + dy + int(b / 10.0) * 14)
			if right: at.x = 640 - at.x - 20
			bone_at.append(at)
		# Crack bar: when it fills, a bone pops off.
		var bar := Rect2(12, (42 if f.bones <= 10 else 56) + dy, 120, 6)
		if right: bar.position.x = 640 - 132
		c.draw_rect(bar.grow(2), DARK)
		var fill := bar
		fill.size.x = roundf(bar.size.x * minf(1.0, f.crack / 100.0) / 2) * 2
		if right: fill.position.x = bar.end.x - fill.size.x
		c.draw_rect(fill, Color("ff5a36") if f.crack > 60 else HOT)
		if mode != "result" and not (deep.active and right): _line(c, Tuning.SIZE_NAME[f.size], Vector2(x, bar.end.y + 17), CREAM, 2 if right else 0)
		# Down to the last bone: flash a warning.
		if f.bones == 1 and mode == "fight" and int(ticks / 10.0) % 2 == 0: _text(c, "Last bone!", Vector2(x, bar.end.y + 35), 16, Color("ff5a36"), 2 if right else 0)
		for w in (0 if tutorial.active or hunt.active or deep.active or training.on() else (Ball.GOALS if ball.on() else needed())):
			var px := 278 - w * 16 if not right else 354 + w * 16
			c.draw_rect(Rect2(px - 2, 10, 12, 12), DARK)
			c.draw_rect(Rect2(px, 12, 8, 8), TEAM[i] if (ball.goals[i] if ball.on() else wins[i]) > w else Color("5b4a6e"))
	for at in bone_at: c.draw_texture(art.bone, at)
	# The countdown clock.
	var left := maxi(0, ceili((limit - fight_ticks) / 60.0))
	if hat.on() and mode in ["fight", "paused"]: hat.paint_score(c)
	if training.on(): training.paint(c)
	elif not tutorial.active: _text(c, str(left), Vector2(320, 34), 32, HOT if left > 10 or int(ticks / 8.0) % 2 else Color("ff5a36"), 1)
	if story.active and mode in ["intro", "fight"]:
		_line(c, story.progress(), Vector2(320, 54 if not touch.seen else 78), CREAM, 1, 380.0)
	_flush(c)     # what follows may cover the words so far
	holding = true
	# Messages that depend on the moment: round title, event banners, result card, pause menu.
	match mode:
		"intro":
			var head := "Round %d" % round_no if not (brawl.on() or ball.on()) else str(rules.LIST[rules.now].name) + "!"
			if round_no > 1 and mini(wins[0], wins[1]) == needed() - 1: head = "Final round!"
			if rung >= 0: head = "Boss fight!" if rung == RUNGS.size() - 1 else "Fight %d of %d" % [rung + 1, RUNGS.size()]
			if story.active: head = story.mission().name
			if tutorial.active: head = "Tutorial"
			if daily.active: head = "Daily #%d" % daily.day
			if survival.active: head = "Wave %d" % survival.wave
			if hunt.active: head = "Hunt %d" % hunt.level
			if night.active: head = "After hours"
			if deep.active: head = "The deep"
			if training.on(): head = "Training"
			if party.active: head = "%d vs %d" % [party.up[0] + 1, party.up[1] + 1]
			c.draw_rect(Rect2(0, 106, 640, 106) if fighters.size() != 3 else Rect2(140, 106, 360, 106), Color(0.11, 0.06, 0.15, 0.55))     # so the words stand out from a big dino
			_text(c, head, Vector2(320, 150), 32 if story.active else 48, CREAM, 1)
			_text(c, story.goal_text(story.m) if story.active else ("Learn every move" if tutorial.active else (str(daily.TWISTS[daily.twist].say) if daily.active else (hunt.giant_name() + (". Fight together!") if hunt.active else ("%s climbs down" % StoryMode.Data.NAMES[night.who] if night.active else ("First to %d. Winner stays on" % Party.GOAL if party.active else ("Bite it when it comes up" if deep.active else (survival.say() if survival.active and survival.giant() else _about_round()))))))), Vector2(320, 180), 16, HOT, 1)
			if online and round_no == 1: shout.paint_hint(c)
			if not (story.active or tutorial.active): _text(c, Maps.LIST[map].name, Vector2(320, 204), 16, CREAM, 1)
		"fight":
			if tutorial.active: tutorial.paint(c)
			elif fight_ticks < 40: _text(c, "Fight!", Vector2(320, 150), 48, HOT, 1)
			elif fight_ticks >= golden_at and fight_ticks < golden_at + 100: _text(c, "Golden bone!", Vector2(320, 90), 32, HOT, 1)
			elif nest.at >= 0 and fight_ticks >= nest.at and fight_ticks < nest.at + 110: _text(c, nest.news(), Vector2(320, 90), 32, HOT, 1)
			elif fight_ticks >= event_at and fight_ticks < event_at + 110:
				var news := "Meteor shower!" if event == SHOWER else "The %s is rising!" % str(arena().pit)
				if event == MOON: news = "Low gravity!"
				if event == RAIN: news = "Bone rain!"
				if event == STAMPEDE: news = "Stampede! Jump!"
				if event == WIND: news = "Gale! Hold on!"
				if event == QUAKE: news = "Earthquake!"
				_text(c, news, Vector2(320, 90), 32, Color("ff5a36"), 1)
			elif left <= 10 and left > 7 and (not story.active or story.mission().goal == "sink"): _text(c, "Impact!" if left == 0 else "Brace!", Vector2(320, 90), 32, Color("ff5a36"), 1)
		"impact":
			var a := clampf((clock - 8) / 14.0, 0, 1) if clock < 60 else clampf(1.0 - (clock - 60) / 40.0, 0, 1)
			c.draw_rect(Rect2(0, 0, 640, 360), Color(1, 0.97, 0.88, a))
		"result":
			if tutorial.active:
				c.draw_rect(Rect2(0, 100, 640, 128), Color(0.11, 0.06, 0.15, 0.85))
				_text(c, "You're ready!", Vector2(320, 142), 32, TEAM[0], 1)
				_text(c, "Eat bones. Get huge. Don't sink.", Vector2(320, 166), 16, HOT, 1)
				_buttons(c, ["Story mode", "Training", "Menu"], 200, true)
				return
			if story.active:
				c.draw_rect(Rect2(0, 92, 640, 152), Color(0.11, 0.06, 0.15, 0.85))
				_text(c, ("Round won" if story.won else "Round lost") if story.series_on() else ("Mission complete" if story.won else "Not this time"), Vector2(320, 130), 32, TEAM[0] if story.won else HOT, 1)
				_text(c, reason, Vector2(320, 156), 16, CREAM, 1, bold if bold.get_string_size(reason, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x < 620.0 else font)
				if story.series_on(): _line(c, "Rounds %d - %d" % [story.tally[0], story.tally[1]], Vector2(320, 180), HOT)
				elif story.won: _line(c, ("New color unlocked!" if story.unlocked else "Stamp earned!") if story.stamped else "No stamp: " + story.stamp_text(story.m), Vector2(320, 180), HOT)
				_buttons(c, story.result_items(), 214, true)
				return
			var who := "Nobody" if winner < 0 else (("Player 1" if not demo else "Green") if winner == 0 else ("Computer" if vs_cpu else "Player 2"))
			var head := "%s wins the %s" % [who, "fight" if rung >= 0 else ("match" if match_over() else "round")]
			if online and winner >= 0:
				head = "%s the %s" % ["You win" if winner == net.side else "Rival wins", "match" if match_over() else "round"]
			var again := "Rematch"
			if rung >= 0 and match_over():
				if winner != 0: again = "Try again"
				elif rung == RUNGS.size() - 1:
					head = "You beat the ladder!"
					again = "Play again"
				else: again = "Next fight"
			if survival.active:
				survival.paint_result(c)
				return
			if brawl.on():
				brawl.paint_result(c)
				return
			if winner == 0 and (hunt.active or deep.active or daily.active): _paint_bone_rain(c)
			if hunt.active:
				hunt.paint_result(c)
				return
			if night.active:
				night.paint_result(c)
				return
			if deep.active:
				deep.paint_result(c)
				return
			if party.active:
				party.paint_result(c)
				return
			if daily.active:
				var won := winner == 0
				c.draw_rect(Rect2(0, 92, 640, 152), Color(0.11, 0.06, 0.15, 0.85))
				_text(c, "Daily #%d beaten!" % daily.day if won else "Not this time", Vector2(320, 130), 32, TEAM[0] if won else HOT, 1)
				_text(c, reason, Vector2(320, 154), 16, CREAM, 1)
				if won:
					var note := "Won in %ds. %s" % [daily.seconds(), "New best today!" if daily.fresh else "Best today: %ds" % daily.best]
					_line(c, "Copied! Paste it to a friend." if daily.copied else note, Vector2(320, 178), HOT)
				_buttons(c, ["Copy result", "Try again", "Menu"] if won else ["Try again", "Menu"], 214, true)
				return
			if not kept.is_empty():
				c.draw_rect(Rect2(0, 100, 640, 86), Color(0.11, 0.06, 0.15, 0.82))
				_text(c, "Nobody wins" if winner < 0 else card_name(picks[winner]) + " wins!", Vector2(320, 142), 32, CREAM if winner < 0 else TEAM[winner], 1)
				_text(c, reason, Vector2(320, 166), 16, HOT, 1)
				return
			# Whoever wins the whole match gets a shower of bones.
			if match_over() and winner >= 0 and not (vs_cpu and winner == 1):
				_paint_bone_rain(c)
			c.draw_rect(Rect2(0, 100, 640, 128), Color(0.11, 0.06, 0.15, 0.82))
			_text(c, head, Vector2(320, 142), 32, CREAM if winner < 0 else TEAM[winner], 1)
			_text(c, reason, Vector2(320, 166), 16, HOT, 1)
			if winner >= 0 and not touched[winner] and not (vs_cpu and winner == 1): _text(c, "Flawless!", Vector2(320, 117), 16, HOT, 1)
			elif winner >= 0 and fighters[winner].bones <= 1: _text(c, "Close one!", Vector2(320, 117), 16, HOT, 1)
			if buried and not demo: _line(c, "Buried here. Dig it up in the Museum.", Vector2(320, 222), CREAM)
			elif winner == 0 and badges.counting() and badges.streak >= 3:
				_line(c, "%d rounds won in a row" % badges.streak, Vector2(320, 222), CREAM)
			if winner == 1 and vs_cpu and not online:
				_line(c, "Tip: " + _tip(), Vector2(320, 222), CREAM)
			# Once the match is over, a short tally of how it went.
			if match_over():
				c.draw_rect(Rect2(0, 232, 640, 26), Color(0.11, 0.06, 0.15, 0.82))
				_text(c, "Hits %d - %d     Best combo %d - %d" % [hits[0], hits[1], best_combo[0], best_combo[1]], Vector2(320, 250), 16, CREAM, 1)
				if rung == RUNGS.size() - 1 and winner == 0:
					c.draw_rect(Rect2(0, 262, 640, 26), Color(0.11, 0.06, 0.15, 0.82))
					_text(c, "Ladder run %ds     Best %ds" % [int(badges.ladder_ticks / 60.0), int(badges.ladder_best / 60.0)], Vector2(320, 280), 16, HOT, 1)
			if online:
				if not leaving: _buttons(c, ["Waiting..." if want_next else (again if match_over() else "Next round"), "Leave"], 200, true)
			else: _buttons(c, _after(again) if match_over() else ["Next round"], 200, true)
			if rung >= 0 and rung < RUNGS.size() - 1 and match_over(): _paint_climb(c)
		"paused":
			c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.7))
			_text(c, "Paused", Vector2(320, 120), 48, CREAM, 1)
			_buttons(c, ["Resume", "Settings", "Missions" if story.active else ("Museum" if night.active else "Menu")], 170, false)
			# A reminder of the keys, so nobody has to leave the fight to look them up.
			if not touch.seen:
				_line(c, "Move %s    Jump %s    Dodge %s" % [Pad.labels(0, [Pad.LEFT, Pad.RIGHT]), Pad.label(0, Pad.JUMP), Pad.label(0, Pad.DODGE)], Vector2(320, 292))
				_line(c, "Bite %s  Heavy %s  Leap %s  Roar %s  Throw %s" % ATTACKS.map(func(m): return Pad.label(0, m)), Vector2(320, 312))
				if not vs_cpu and not (hunt.active and not hunt.partner_is_person):
					_line(c, "Player 2: %s   %s" % [Pad.labels(1, [Pad.LEFT, Pad.RIGHT, Pad.JUMP, Pad.DODGE]), Pad.labels(1, ATTACKS)], Vector2(320, 338), HOT)
	if not kept.is_empty() and int(ticks / 30.0) % 3 > 0:
		_text(c, "Tap to play" if phone else "Press any key to play", Vector2(320, 352), 16, CREAM, 1)
	if mode == "fight" and touch.seen and kept.is_empty():
		_text(c, "II", Vector2(320, 58), 16, CREAM, 1)
	if online and stalled > 30 and mode != "result":
		_text(c, "Waiting for rival...", Vector2(320, 108), 16, HOT, 1)
	if leaving:
		_flush(c)
		holding = true
		c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.7))
		_text(c, "Leave the match?", Vector2(320, 140), 32, CREAM, 1)
		_buttons(c, ["Keep playing", "Leave"], 190, true)

# A shower of bones for a big win.
func _paint_bone_rain(c: CanvasItem) -> void:
	for i in 28:
		var at := Vector2((i * 97) % 640, fposmod(i * 53.0 + ticks * (1.4 + (i % 3) * 0.5), 390.0) - 24.0)
		c.draw_texture(art.bone, at, Color(1.0, 0.95, 0.8, 0.9))

# The buttons once a match is over. On the ladder you can only swap dinos after a loss.
func _after(again: String) -> Array:
	if rung == RUNGS.size() - 1 and winner == 0: return [again, "The deep", "Menu"]
	return [again, "Menu"] if rung >= 0 and winner == 0 else [again, "Change dino", "Menu"]

# The ladder so far and who is waiting further up.
func _paint_climb(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 262, 640, 74), Color(0.11, 0.06, 0.15, 0.85))
	var next := rung + (1 if winner == 0 else 0)
	for i in climb.size():
		var r := Rect2(24 + i * 120, 266, 112, 66)
		if i == next: c.draw_rect(r, HOT, false, 2.0)
		_dino(c, art[Tuning.DINOS[climb[i][0]].art + "2"], 2 + int(ticks / 6.0) % 6 if i == next else 0, Vector2(r.get_center().x, 312), 0.75, -1)
		if i < next: c.draw_rect(r, Color(0.11, 0.06, 0.15, 0.7))
		_text(c, "Beaten" if i < next else ("Boss" if i == climb.size() - 1 else card_name(climb[i][0])), Vector2(r.get_center().x, 328), 16, HOT if i == next else CREAM, 1)

# The five attacks, in the order the pause screen names them.
const ATTACKS := [Pad.LIGHT, Pad.HEAVY, Pad.POUNCE, Pad.ROAR, Pad.THROW]

# Draws a row or column of menu buttons, with the chosen one highlighted.
func _buttons(c: CanvasItem, items: Array, y: float, row: bool) -> void:
	menu_rects.clear()
	for i in items.size():
		var r := Rect2(320 + (i - items.size() / 2.0) * 170 + 5, y - 20, 160, 28) if row else Rect2(230, y - 20 + i * 34, 180, 28)
		_button(c, r, items[i], i == pick)

# Draws one button and remembers where it is so clicks can find it.
func _button(c: CanvasItem, r: Rect2, label: String, on: bool, fs := 16) -> void:
	menu_rects.append(r)
	c.draw_rect(r, HOT if on else Color("3a2a52"))
	var w := bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := (r.get_center() + Vector2(-w / 2, fs * 0.4)).round()
	if holding: held.append([bold, fs, p, label, DARK if on else CREAM, false])
	else: c.draw_string(bold, p, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DARK if on else CREAM)

# Bold words with no outline, for the wide rows on the settings screen.
func _plain(c: CanvasItem, s: String, p: Vector2, col: Color) -> void:
	if holding: held.append([bold, 16, p.round(), s, col, false])
	else: c.draw_string(bold, p.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)

# The choices on the main menu, or on the Play screen. The first few are big buttons
# and the rest are the small ones along the bottom.
func menu_items() -> Array:
	if mode == "play":
		var fights := ["Fight the computer", "Arcade ladder", "Survival", "Pack hunt", "Two players", "Play online", "Computer: " + ["easy", "normal", "hard", "brutal"][level], "Back", "Badges", "Museum"]
		if phone: fights.erase("Two players")   # two players share one keyboard
		return fights
	return ["Play", "Story mode", "Daily challenge", "Tutorial", "How to play", "Settings"]

## On the last day of the year and the first, the menu throws a party.
var new_year := _is_new_year()

static func _is_new_year() -> bool:
	var day := Time.get_date_dict_from_system()
	return (day.month == 12 and day.day == 31) or (day.month == 1 and day.day == 1)

# Three rockets at a time, each somewhere new when it goes off again.
func _paint_fireworks(c: CanvasItem) -> void:
	for k in 3:
		var t := ticks + k * 47
		var turn := int(t / 140.0)
		var q := (t % 140) / 140.0
		var at := Vector2(300.0 + float((turn * 137 + k * 211) % 320), 50.0 + float((turn * 61 + k * 83) % 90))
		if q < 0.3:     # on the way up
			c.draw_rect(Rect2(at.x - 1, lerpf(290.0, at.y, q / 0.3), 2, 8), Color(1.0, 0.9, 0.6, 0.8))
			continue
		var out := (q - 0.3) / 0.7
		for i in 36:
			var a := i * TAU / 18.0
			var far := (46.0 if i < 18 else 26.0) * (1.0 - pow(1.0 - out, 3.0))
			var bit := at + Vector2.from_angle(a) * far + Vector2(0, 26.0 * out * out)
			c.draw_rect(Rect2(bit.round(), Vector2(3, 3)), Color(Hat.PAPER[(turn + k + (1 if i < 18 else 0)) % 3], 1.0 - out))

# Draws whichever menu screen we are on. With none of the special ones, it draws the main menu.
func _paint_menu(c: CanvasItem) -> void:
	menu_rects.clear()
	if mode == "select":
		_paint_select(c)
		return
	if mode == "lobby":
		_paint_lobby(c)
		return
	if mode == "map":
		_paint_maps(c)
		return
	if mode == "badges":
		badges.paint(c)
		return
	if mode == "settings":
		settings.paint(c)
		return
	if mode == "daily":
		daily.paint(c)
		return
	if mode == "help":
		c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.88))
		_text(c, "How to play", Vector2(24, 40), 32)
		var tips := ["Hits knock bones loose. Grab them to grow.", "Bigger dinos hit harder but sink faster.", "Sunk deep in tar? Mash jump. It costs a bone.", "The deeper you are, the harder you hit.", "Heaviest dino when the asteroid lands wins."]
		for i in tips.size(): _text(c, tips[i], Vector2(24, 66 + i * 18), 16, HOT if i == 4 else CREAM, 0, font)
		var rows := [["", "Player 1", "Player 2", "What it does"], ["Move", "", "", "Hold to run"]]
		for p in 2: rows[1][p + 1] = Pad.labels(p, [Pad.LEFT, Pad.RIGHT])
		for q in [[Pad.JUMP, "Jump", "Any attack in the air dives"], [Pad.DODGE, "Dodge", "Hop back, can't be hit"], [Pad.LIGHT, "Bite", "Fast"], [Pad.HEAVY, "Heavy", "Slow, knocks a bone off"], [Pad.POUNCE, "Leap", "Each dino's own move"], [Pad.ROAR, "Roar", "Pulls bones to you"], [Pad.THROW, "Throw", "Costs you a bone"]]:
			rows.append([q[1], Pad.label(0, q[0]), Pad.label(1, q[0]), q[2]])
		for i in rows.size():
			for k in 4: _text(c, rows[i][k], Vector2([24, 104, 224, 344][k], 165 + i * 17), 16, HOT if i == 0 or k == 0 else CREAM, 0, font)
		_button(c, Rect2(24, 318, 120, 28), "Back", true)
		_text(c, "Gamepads work too, and rumble. Esc pauses.", Vector2(164, 338), 16, CREAM, 0, font)
		_text(c, "Banners mean trouble. Jump the herd!", Vector2(164, 321), 16, HOT, 0, font)
		return
	# Main menu: the two dinos posing, the title and the buttons.
	var one: int = picks[0]
	var two: int = picks[1]
	var small := 2.0 if one > 0 or two > 0 else 3.0
	if one == 3 or two == 3: small = 1.5     # the long one needs the room
	var frame_one: int = 14 + [4, 5, 5, 5, 6, 0][int(ticks / 26.0) % 6]
	var frame_two: int = 24 + [0, 1, 2, 3, 4, 5][int(ticks / 12.0) % 6]
	if new_year: _paint_fireworks(c)
	_dino(c, art[Tuning.DINOS[one].art + "1"], frame_one, Vector2(392, 283), small, 1)
	_dino(c, art[Tuning.DINOS[two].art + "2"], frame_two, Vector2(560, 283), small, -1)
	if new_year:
		for k in 2:
			var d := one if k == 0 else two
			var top := hat.spot(art[Tuning.DINOS[d].art + "1"], d, frame_one if k == 0 else frame_two)
			Hat.draw(c, Vector2(392 if k == 0 else 560, 283) + Vector2((top.x - 62.0) * (1 if k == 0 else -1), top.y - 65.0) * small, small * 0.6, 0.14 if k == 0 else -0.14)
		_text(c, "Happy New Year!", Vector2(28, 28), 16, CREAM)
	_text(c, "Bad Dinos", Vector2(24, 72), 48)
	_text(c, "Eat bones. Get huge. Don't sink.", Vector2(26, 96), 16, HOT, 0, font)
	var items := menu_items()
	if mode == "play":
		# Four ways to fight, then the difficulty setting and Back, set a little apart.
		var fights := items.size() - 4
		for i in fights: _button(c, Rect2(26, 112 + i * 29, 236, 25), items[i], i == pick)
		if badges.ladder_best > 0: _text(c, "best %ds" % int(badges.ladder_best / 60.0), Vector2(268, 159), 16, HOT, 0, font)
		if survival.best > 0: _text(c, "best %d" % survival.best, Vector2(268, 188), 16, HOT, 0, font)
		if hunt.best > 0: _text(c, "best %d" % hunt.best, Vector2(268, 217), 16, HOT, 0, font)
		_button(c, Rect2(26, 116 + fights * 29, 236, 22), items[fights], pick == fights)
		_button(c, Rect2(26, 318, 100, 24), items[fights + 1], pick == fights + 1)
		for k in 2: _button(c, Rect2(134 + k * 108, 318, 100, 24), items[fights + 2 + k], pick == fights + 2 + k)
	else:
		if badges.won_total + badges.lost_total == 0 and badges.got.is_empty(): _text(c, "New here? Try the tutorial", Vector2(26, 266), 16, HOT, 0, font)
		for i in 3: _button(c, Rect2(26, 120 + i * 44, 236, 34), items[i], i == pick)
		for i in 3: _button(c, Rect2([26, 146, 308][i], 318, [112, 154, 138][i], 24), items[3 + i], i + 3 == pick)
		# Your progress, beside Story mode and the Daily challenge.
		var stamps := 0
		for d in 7: stamps += story.stamp_count(d)
		if stamps > 0: _text(c, story.stamps_said(stamps), Vector2(268, 187), 16, HOT, 0, font)
		var today := Daily.number(Time.get_date_string_from_system())
		if daily.streak > 0 and daily.won_day >= today - 1:
			_text(c, "%d day streak" % daily.streak, Vector2(268, 231), 16, HOT, 0, font)
	_text(c, "Raptor art", Vector2(628, 332), 16, CREAM, 2, font)
	_text(c, "by Pixramen", Vector2(628, 350), 16, CREAM, 2, font)

# Two lines about each dino, then what its leap does. Every line has to fit on a card at size 16.
const ABOUT := [["Quick,", "nimble", "Pounce"], ["Tough,", "slow", "Charge"], ["Strong,", "sinks", "Stomp"], ["Slow,", "armored", "Tail hit"], ["Flies", "if light", "Swoop"], ["Swims", "in tar", "Wave"], ["Loud,", "pushy", "Honk"]]

# A dino's name, short enough for a card.
func card_name(d: int) -> String:
	return {"trike": "Trike", "para": "Para"}.get(Tuning.DINOS[d].art, str(Tuning.DINOS[d].name))

# The "pick your dino" cards.
## One card per dino. You pick first, then the other side.
func _paint_select(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.8))
	var title := "Pick your dino" if sel == 0 else "Pick your rival"
	if not vs_cpu: title = party.title() if party.on() else "Player %d, pick" % (sel + 1)
	if hunt.picking: title = "Pick your dino" if sel == 0 else "Pick your partner"
	if deep.picking: title = "Player %d, pick" % (sel + 1)
	if online: title = "Waiting for rival..." if chosen else "Pick your dino"
	_text(c, title, Vector2(320, 44), 32, TEAM[sel], 1)
	for i in Tuning.DINOS.size():
		var r := Rect2(6 + i * 90, 60, 88, 240)
		var on := i == pick
		menu_rects.append(r)
		c.draw_rect(r.grow(3), HOT if on else Color("3a2a52"))
		c.draw_rect(r, Color("2a1c40"))
	for i in Tuning.DINOS.size():
		var r: Rect2 = menu_rects[i]
		var on := i == pick
		var cx := r.get_center().x
		var fr: int = 2 + int(ticks / 6.0) % 6 if on else int(ticks / 24.0) % 2
		var mine: bool = sel == 0 and not online and not party.on()     # earned colors are for your own dino
		_dino(c, skins.sheet(i) if mine else art[Tuning.DINOS[i].art + str(sel + 1)], fr, Vector2(cx, 156), [1.15, 0.9, 0.85, 0.72, 1.0, 0.76, 0.85][i], 1)
		if mine: skins.paint_button(c, i, r)
		_text(c, card_name(i), Vector2(cx, 177), 16, HOT if on else CREAM, 1)
		for k in 2: _text(c, ABOUT[i][k], Vector2(cx, 196 + k * 16), 16, CREAM, 1, font)
		_text(c, "Leap:", Vector2(cx, 234), 16, Color("b9a9cc"), 1, font)
		_text(c, ABOUT[i][2], Vector2(cx, 250), 16, CREAM, 1, font)
		if party.on():
			var by := range(party.who.size()).filter(func(k): return party.who[k] == i)
			if not by.is_empty(): _text(c, ("Player " if by.size() == 1 else "P ") + (" " if by.size() < 4 else "").join(by.map(func(k): return str(k + 1))), Vector2(cx, 292), 16, TEAM[0], 1, font)
		elif sel == 0 and badges.dino_wins.has(i): _text(c, "won %d" % badges.dino_wins[i], Vector2(cx, 272), 16, HOT, 1, font)
		if sel == 1 and picks[0] == i and not online and not party.on():
			_text(c, "You" if (vs_cpu or hunt.picking) and not deep.picking else "Player 1", Vector2(cx, 292), 16, TEAM[0], 1, font)
	_button(c, Rect2(20, 318, 120, 28), "Leave" if online else "Back", pick == Tuning.DINOS.size())
	_button(c, Rect2(146, 318, 160, 28), "Surprise me", pick == Tuning.DINOS.size() + 1)
	if hunt.picking and not phone: _button(c, Rect2(312, 318, 308, 28), "Partner: " + ("player 2" if hunt.partner_is_person else "computer"), pick == Tuning.DINOS.size() + 2)
	elif not (vs_cpu or online): _button(c, Rect2(312, 318, 308, 28), "Players: %d" % party.size, pick == Tuning.DINOS.size() + 2)
	else: _text(c, "C changes the color" if skins.buttons.has(pick) and not touch.seen else ("Click or press Enter" if not touch.seen else "Tap a dino"), Vector2(620, 338), 16, CREAM, 2, font)

# The arena picker.
## The arena behind the cards changes to whichever one is highlighted.
func _paint_maps(c: CanvasItem) -> void:
	_text(c, "Pick the arena", Vector2(320, 44), 32, CREAM, 1)
	var x := 5.0
	for i in Maps.LIST.size():     # each card is as wide as its name
		var r := Rect2(x, 60, font.get_string_size(Maps.LIST[i].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 10, 28)
		x = r.end.x + 2
		var on := i == pick
		menu_rects.append(r)
		c.draw_rect(r.grow(3), HOT if on else Color("3a2a52"))
		c.draw_rect(r, Color("2a1c40"))
		_text(c, Maps.LIST[i].name, Vector2(r.get_center().x, 80), 16, HOT if on else CREAM, 1, font)
	if pick < Maps.LIST.size():
		c.draw_rect(Rect2(0, 95, 640, 21), Color(0.11, 0.06, 0.15, 0.85))
		_text(c, Maps.LIST[pick].blurb, Vector2(320, 110), 16, HOT, 1)
	_button(c, Rect2(20, 318, 120, 28), "Back", pick == Maps.LIST.size())
	_button(c, Rect2(460, 318, 160, 28), "Surprise me", pick == Maps.LIST.size() + 1)
	c.draw_rect(Rect2(0, 291, 640, 21), Color(0.11, 0.06, 0.15, 0.85))
	_text(c, rules.LIST[rules.choice].say, Vector2(320, 306), 16, HOT, 1)
	_button(c, Rect2(150, 318, 300, 28), "Rules: " + str(rules.LIST[rules.choice].name), pick == Maps.LIST.size() + 2)

# Highlighting an arena shows it behind the cards.
func _show_map(i: int) -> void:
	if i >= Maps.LIST.size() or i == map: return
	map = i
	_build_still()

## Platforms for a preview. It leaves rng alone so two online games stay in step.
func _build_still() -> void:
	for i in rocks.size():
		var r: Dictionary = rocks[i]
		r.fall = 0.0
		r.vy = 0.0
		r.x = r.home + _sway(i, 0)

# Opens the arena picker on the arena used last.
func _open_maps() -> void:
	if online: rules.choice = Rules.checked(rules.choice)
	set_mode("map")
	menu_rects.clear()
	if last_map >= 0: _show_map(last_map)   # start on the arena you played last visit
	last_map = -1
	pick = map
	_build_still()

const KEYPAD := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Erase", "0", "Back"]

# The online screens: create or join, waiting with a room code, and the number pad.
func _paint_lobby(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.85))
	_text(c, "Play online", Vector2(320, 44), 32, CREAM, 1)
	if notice != "": _text(c, notice, Vector2(320, 76), 16, HOT, 1)
	match lobby:
		"choose": _buttons(c, ["Create a room", "Join a room", "Back"], 140, false)
		"wait":
			_text(c, "Room code", Vector2(320, 120), 16, CREAM, 1)
			_text(c, net.code, Vector2(320, 180), 48, HOT, 1)
			_text(c, "Tell your rival. Waiting for them...", Vector2(320, 214), 16, CREAM, 1)
			_button(c, Rect2(260, 260, 120, 28), "Back", true)
		"join":
			if notice == "": _text(c, "Type the room code", Vector2(320, 76), 16, CREAM, 1)
			_text(c, " ".join((typed + "----").left(4).split("")), Vector2(320, 118), 32, HOT, 1)
			for i in KEYPAD.size():
				_button(c, Rect2(170 + (i % 3) * 104, 136 + int(i / 3.0) * 42, 92, 34), KEYPAD[i], i == pick)

# Draws one frame of a dino sprite sheet at a spot, size and facing direction (1 right, -1 left).
func _dino(c: CanvasItem, tex: Texture2D, fr: int, at: Vector2, s: float, face: int) -> void:
	c.draw_set_transform(at, 0, Vector2(face, 1))
	c.draw_texture_rect_region(tex, Rect2(-62 * s, -65 * s, 128 * s, 66 * s), Rect2((fr % 8) * 128, int(fr / 8.0) * 66, 128, 66))
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- menus

# Pushing the left stick counts as one press of the arrow buttons, until it comes back to the middle.
var tilt := {}

func _stick(e: InputEventJoypadMotion) -> InputEvent:
	if e.axis not in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]: return null
	var spot := e.device * 2 + int(e.axis == JOY_AXIS_LEFT_Y)
	var before: int = tilt.get(spot, 0)
	var now := before
	if absf(e.axis_value) > 0.6: now = int(signf(e.axis_value))
	elif absf(e.axis_value) < 0.3: now = 0
	tilt[spot] = now
	if now == 0 or now == before or not (_in_menu() or not kept.is_empty()): return null
	var press := InputEventJoypadButton.new()
	press.device = e.device
	press.pressed = true
	if e.axis == JOY_AXIS_LEFT_X: press.button_index = JOY_BUTTON_DPAD_RIGHT if now > 0 else JOY_BUTTON_DPAD_LEFT
	else: press.button_index = JOY_BUTTON_DPAD_DOWN if now > 0 else JOY_BUTTON_DPAD_UP
	return press

# A gamepad that runs flat or falls out shouldn't cost anyone a fight.
func _pad_changed(_id: int, there: bool) -> void:
	if there: return
	Pad.on_pad = [false, false]
	if mode == "fight" and not demo and not online: _pause()

# Godot calls this for every click, key press or gamepad button.
func _input(e: InputEvent) -> void:
	if e is InputEventJoypadMotion:
		e = _stick(e)
		if e == null: return
	if upright: return
	Pad.notice(e)
	idle = 0
	if not kept.is_empty():
		if e.is_pressed() and not e.is_echo(): _end_show()
		return
	if mode == "dig":
		dig.input(e)
		return
	if mode == "replay":
		if clock > 25 and e.is_pressed() and not e.is_echo(): replay.stop()     # the wait ignores leftover button mashing
		return
	# Mouse click or tap.
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if mode == "fight" and touch.seen and not leaving and Rect2(290, 38, 60, 34).has_point(e.position):
			if online: _ask_leave()
			else: _pause()
			return
		if shout.tap(e.position): return
		if mode == "fight" and tutorial.active and Tutorial.SKIP.grow(8).has_point(e.position):
			tutorial.skip()
			return
		if mode == "fight" and training.on() and training.tap(e.position): return
		if not _in_menu(): return
		if skins.tap(e.position): return
		for i in menu_rects.size():
			if menu_rects[i].grow(3).has_point(e.position):
				pick = i
				_choose()
				return
	# Mouse moving over a button highlights it.
	elif e is InputEventMouseMotion and _in_menu():
		for i in menu_rects.size():
			if menu_rects[i].has_point(e.position):
				pick = i
				if mode == "map": _show_map(i)
	# Keyboard or gamepad: Esc goes back or pauses, M mutes, arrows move, Enter chooses.
	elif (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventJoypadButton and e.pressed):
		var code: int = e.physical_keycode if e is InputEventKey else -1
		var joy: int = e.button_index if e is InputEventJoypadButton else -1
		if mode == "lobby" and lobby == "join" and _type(code): return
		if mode == "settings" and settings.key(code, joy): return
		if shout.key(code): return
		# B goes back, except where someone may still be hammering it from the fight.
		var b := joy == JOY_BUTTON_B and (leaving or (_in_menu() and mode not in ["result", "talk"]))
		if code == KEY_ESCAPE or joy == JOY_BUTTON_START or b:
			if mode in StoryMode.SCREENS: story.back()
			elif mode == "lobby": _lobby_back()
			elif mode == "map": _back()
			elif online and mode != "select":
				if leaving: leaving = false
				else: _ask_leave()
			elif online: _to_menu()
			elif mode == "paused": mode = paused_from
			elif mode == "settings": settings.back()
			elif mode in ["fight", "intro"]: _pause()
			elif mode in ["play", "help", "select", "daily", "badges"]: _back()
		elif code == KEY_M: Sfx.set_muted(not Sfx.muted)
		elif mode == "fight" and tutorial.active and code in [KEY_ENTER, KEY_KP_ENTER]: tutorial.skip()
		elif mode == "fight" and training.on() and training.key(code): pass
		elif not _in_menu(): return
		elif (code == KEY_C or joy == JOY_BUTTON_Y) and skins.buttons.has(pick): skins.cycle(pick)
		elif code in [KEY_UP, KEY_LEFT, KEY_W, KEY_A] or joy in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT]: _nudge(-1)
		elif code in [KEY_DOWN, KEY_RIGHT, KEY_S, KEY_D] or joy in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT]: _nudge(1)
		elif code in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER] or joy == JOY_BUTTON_A or (mode in ["select", "talk"] and code in [KEY_F, KEY_J]): _choose()

# Pause by itself if the player switches to another window.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "fight" and not demo and not online: _pause()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "dig":
		dig.away = true
		dig.holding = false

## One step back: from the rival pick to your pick, otherwise to the main page.
func _back() -> void:
	if mode == "map":
		set_mode("select")
		if not online: sel = 1
		pick = picks[net.side if online else 1]
	elif mode == "select" and party.undo(): return
	elif mode == "select" and sel == 1:
		sel = 0
		pick = picks[0]
	elif mode == "select" and night.picking: night.home()
	elif mode == "select" and deep.picking: deep.home()
	elif mode == "select": set_mode("play")
	elif mode == "badges": set_mode("play")
	else: set_mode("menu")

# Are we somewhere with buttons to move between?
func _in_menu() -> bool:
	return leaving or mode in ["menu", "play", "help", "select", "map", "paused", "lobby", "daily", "badges", "settings"] or mode in StoryMode.SCREENS or (mode == "result" and clock > 30)

# Moves the highlight to the next or previous button.
func _nudge(by: int) -> void:
	if menu_rects.is_empty(): return
	pick = posmod(pick + by, menu_rects.size())
	if mode == "map": _show_map(pick)
	Sfx.play("select")

# Pauses, remembering what to go back to.
func _pause() -> void:
	paused_from = mode
	mode = "paused"
	pick = 0

# Leaves whatever is going on and returns to a clean main menu.
func _to_menu() -> void:
	online = false
	leaving = false
	chosen = false
	story.active = false
	tutorial.leave()
	daily.leave()
	survival.leave()
	hunt.leave()
	night.leave()
	deep.leave()
	party.leave()
	if net.their_rule > 0: rules.choice = 0     # that was a rival's idea
	net.close()
	Sfx.music(false)
	replay.clear()
	for f in fighters: f.queue_free()
	fighters.clear()
	bones.clear()
	thrown.clear()
	meteors.clear()
	words.clear()
	bits_fx.clear()
	nest.egg = {}
	nest.babies.clear()
	monster.reset()
	if rules.choice == Rules.TRAIN: rules.choice = 0
	rules.now = 0     # so nothing from the last fight shows behind the menus
	fight_ticks = 0
	hour = 0
	map = 0
	_build_rocks()
	set_mode("menu")

# Runs when a button is chosen. What it does depends on the screen.
func _choose() -> void:
	Sfx.play("select", 1.4)
	if leaving:
		if pick == 1: _to_menu()
		else:
			leaving = false
			pick = 0
		return
	if mode in StoryMode.SCREENS:
		story.choose(pick)
		return
	# One block per screen.
	match mode:
		"menu", "play":
			var item: String = menu_items()[pick]
			match item:
				"Play": set_mode("play")
				"Back": set_mode("menu")
				"Badges":
					badges.page = 0
					badges.catch_up()
					set_mode("badges")
				"Museum":
					dig.from_play = true
					dig.open_hall(picks[0])
				"Tutorial": tutorial.begin()
				"Story mode": story.open_pick()
				"Daily challenge": daily.open()
				"Arcade ladder", "Fight the computer", "Two players", "Survival", "Pack hunt":
					vs_cpu = item != "Two players"
					rung = 0 if item == "Arcade ladder" else -1
					climb = []
					survival.picking = item == "Survival"
					hunt.picking = item == "Pack hunt"
					night.picking = false
					deep.picking = false
					party.who.clear()
					sel = 0
					set_mode("select")
					pick = picks[0]
				"Play online":
					notice = ""
					_lobby("choose")
				"How to play": set_mode("help")
				"Settings": settings.open("menu")
				_:
					level = (level + 1) % 4     # Computer: easy, normal, hard or brutal
					_remember("level", level)
		"lobby": _choose_lobby()
		"select":
			if hunt.picking and pick == Tuning.DINOS.size() + 2:
				hunt.partner_is_person = not hunt.partner_is_person
				return
			if not (vs_cpu or online or hunt.picking) and pick == Tuning.DINOS.size() + 2:
				party.cycle()
				return
			if pick > Tuning.DINOS.size(): pick = randi() % Tuning.DINOS.size()   # Surprise me
			if pick >= Tuning.DINOS.size():
				if online: _to_menu()
				else: _back()
			elif survival.picking and not online:
				picks[0] = pick
				_remember("pick0", pick)
				survival.begin()
			elif night.picking and not online:
				picks[0] = pick
				_remember("pick0", pick)
				night.begin()
			elif party.on(): party.choose(pick)
			elif online:
				if not chosen:
					picks[net.side] = pick
					if net.side == 0: _open_maps()     # whoever made the room picks the arena
					else:
						chosen = true
						net.send({t = "pick", d = pick, v = Net.VERSION})
			else:
				picks[sel] = pick
				_remember("pick%d" % sel, pick)
				if sel == 0 and rung < 0:
					sel = 1
					pick = picks[1]
				elif hunt.picking: hunt.begin()
				elif deep.picking: deep.begin(true)
				elif rung >= 0: start_match()
				else: _open_maps()
		"map":
			if pick == Maps.LIST.size(): _back()
			elif pick == Maps.LIST.size() + 2: rules.cycle()
			else:
				if pick > Maps.LIST.size(): pick = randi() % Maps.LIST.size()   # Surprise me
				_show_map(pick)
				_remember("map", map)
				if online:
					chosen = true
					set_mode("select")
					pick = picks[0]
					net.send({t = "pick", d = picks[0], m = map, r = rules.choice, v = Net.VERSION})
				else: start_match()
		"help": set_mode("menu")
		"badges": badges.choose(pick)
		"settings": settings.choose(pick)
		"daily":
			if pick == 0: daily.start()
			else: set_mode("menu")
		"paused":
			if pick == 0: mode = paused_from
			elif pick == 1: settings.open("paused")
			elif story.active: story.open_list(story.dino)
			elif night.active: night.home()
			else: _to_menu()
		"result":
			if tutorial.active:
				var to := pick
				_to_menu()
				if to == 0: story.open_pick()
				elif to == 1: training.begin()
			elif story.active:
				story.result_choose(pick)
			elif survival.active:
				survival.result_choose(pick)
			elif hunt.active:
				hunt.result_choose(pick)
			elif deep.active:
				deep.result_choose(pick)
			elif night.active:
				night.result_choose(pick)
			elif party.active:
				party.result_choose(pick)
			elif online:
				if pick == 1: _to_menu()
				else: want_next = true
			elif daily.active:
				var item := pick if winner == 0 else pick + 1     # no copy button after a loss
				if item == 0: daily.copy()
				elif item == 1: daily.start()
				else: _to_menu()
			elif not match_over():
				round_no += 1
				start_round()
			elif pick == 0:
				if rung >= 0 and winner == 0: rung = (rung + 1) % RUNGS.size()
				if rung == 0 and winner == 0: climb = []     # from the bottom again, against new rivals
				start_match()
			elif pick == 1 and _after("")[1] == "The deep": deep.begin()
			elif pick == 1 and _after("").size() == 3: _change_dino()
			else: _to_menu()

# Back to the dino cards for another match of the same kind.
func _change_dino() -> void:
	var here := map
	_to_menu()
	last_map = here
	sel = 0
	set_mode("select")
	pick = picks[0]

# ---------------------------------------------------------------- online

# Opens one of the online screens.
func _lobby(screen: String) -> void:
	set_mode("lobby")
	lobby = screen
	typed = ""

# The back button on the online screens.
func _lobby_back() -> void:
	net.close()
	notice = ""
	if lobby == "choose": set_mode("play")
	else: _lobby("choose")

# What the online screens' buttons do.
func _choose_lobby() -> void:
	match lobby:
		"choose":
			notice = ""
			if pick == 0:
				_lobby("wait")
				net.open(str(randi_range(1000, 9999)), true)
			elif pick == 1: _lobby("join")
			else: _lobby_back()
		"wait": _lobby_back()
		"join":
			var key: String = KEYPAD[pick]
			if key == "Back": _lobby_back()
			elif key == "Erase": typed = typed.left(-1)
			else: _digit(key)

## Keyboard typing on the join screen. True when the key was used.
func _type(code: int) -> bool:
	if code >= KEY_0 and code <= KEY_9: _digit(str(code - KEY_0))
	elif code >= KEY_KP_0 and code <= KEY_KP_9: _digit(str(code - KEY_KP_0))
	elif code == KEY_BACKSPACE: typed = typed.left(-1)
	else: return false
	return true

# Adds one digit to the room code and joins once there are four.
func _digit(d: String) -> void:
	if typed.length() >= 4: return
	notice = ""
	typed += d
	if typed.length() == 4: net.open(typed, false)

# Both players are in the room. They share a random seed so their games match.
func _room_ready(seed_value: int) -> void:
	online = true
	hunt.picking = false
	survival.picking = false
	night.picking = false
	deep.picking = false
	chosen = false
	vs_cpu = false
	rung = -1
	map = 0
	rng.seed = seed_value
	notice = ""
	sel = 0
	set_mode("select")
	pick = picks[net.side]

# Something went wrong online: go back and say why.
func _online_failed(why: String) -> void:
	_to_menu()
	notice = why
	_lobby("choose")

# Both have picked dinos, so begin the match.
func _start_online() -> void:
	picks[1 - net.side] = net.their_pick
	if net.side == 1:
		map = net.their_map
		rules.choice = net.their_rule
	net.begin()
	shout.clear()
	want_next = false
	stalled = 0
	ready_next = [false, false]
	start_match()

# Opens the "leave the match?" box.
func _ask_leave() -> void:
	leaving = true
	pick = 0

# Sends my buttons, then plays every tick for which both players' buttons have arrived.
## Runs as many ticks as both players' buttons allow, a few at once to catch up after a hiccup.
func _online_step() -> void:
	var bits := 0 if leaving or upright else Pad.read(0) | Pad.read(1) | touch.bits
	if want_next: bits |= Net.NEXT
	net.sample(bits)
	stalled += 1
	for n in 3:
		if not net.ready_to_run(): break
		_online_tick()
		stalled = 0
		if not online: return
		if not net.behind(): break
	if net.silent(): _online_failed("Lost the connection")

# Plays one online tick and handles "ready for the next round".
func _online_tick() -> void:
	var given := [0, 0]
	given[net.side] = net.mine[net.tick]
	given[1 - net.side] = net.theirs[net.tick]
	clock += 1
	_step_mode(given)
	if mode == "result":
		for i in 2:
			if given[i] & Net.NEXT and clock > 30: ready_next[i] = true
		if ready_next[0] and ready_next[1]:
			ready_next = [false, false]
			want_next = false
			leaving = false
			if match_over(): start_match()
			else:
				round_no += 1
				start_round()
	net.tick += 1
	if not net.check(_state_hash()): _online_failed("The two games got out of step")

# A short fingerprint of the game. If two players' fingerprints differ, something went wrong.
func _state_hash() -> int:
	var seen := [mode, map, fight_ticks, hitstop, wins, rng.state]
	for f in fighters: seen.append_array([f.position, f.bones, f.sink, f.crack, f.state])
	for r in rocks: seen.append_array([r.fall, r.x, r.breaks])
	seen.append_array(nest.state())
	seen.append_array([monster.t, monster.x, monster.belly, rules.now])
	if hat.on(): seen.append_array([hat.who, hat.p, hat.worn])
	if fuse.on(): seen.append_array([fuse.who, fuse.left])
	if ball.on(): seen.append_array([ball.p, ball.goals])
	return str(seen).hash()
