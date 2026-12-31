extends RefCounted
## The deep: the hidden fight after the arcade ladder, against the Mosasaur itself (monster.gd).
## It lunges out of the gaps, and that is when you can bite it. In between it rams the ice you stand
## on, so be in the air when it hits. Every bite costs it a bone. Beat it and all your dinos can wear
## its color (skins.gd). A friend can join on the same keyboard: then it takes more bites, and whoever
## goes down climbs back in after a while, as in a pack hunt (hunt.gd). game is main.gd.

const SAVE := "user://deep.cfg"
const LIFE := 9               # bites it takes
const LIFE_PAIR := 12         # and against two dinos
const TIME := 90              # seconds before it gives up on you
const REST := 34              # ticks between one attack and the next
const RUMBLE := 70            # ticks the ice shakes before it is hit

var game
var picking := false          # two players are choosing their dinos
var pair := false             # a friend is fighting alongside, as fighters[2]
var active := false
var beaten := false           # ever
var fresh := false            # this win was the first
var wait := 0                 # ticks until the next attack
var ram := -1                 # ticks into ramming a platform, -1 when it isn't
var ice := {}                 # the platform it is after
var turn := 0                 # attacks so far

func _init(g) -> void:
	game = g
	var f := ConfigFile.new()
	if f.load(SAVE) == OK: beaten = f.get_value("deep", "beaten", false)

## Only someone who has beaten the ladder can get here.
func open() -> bool:
	return beaten or game.badges.got.has("boss")

func begin(together := false) -> void:
	game.vs_cpu = true
	game.rung = -1
	pair = together
	picking = false
	active = true
	fresh = false
	game.start_match()

func leave() -> void:
	active = false
	picking = false

## Both dinos get picked first. home() is the way back from there.
func pick_pair() -> void:
	game.vs_cpu = true
	game.rung = -1
	game.survival.picking = false
	game.hunt.picking = false
	game.night.picking = false
	picking = true
	game.sel = 0
	game.set_mode("select")
	game.pick = game.picks[0]

func home() -> void:
	picking = false
	game.badges.page = -1
	game.set_mode("badges")
	game.pick = 1

func life() -> int:
	return LIFE_PAIR if pair else LIFE

# The dinos still in the fight.
func up() -> Array:
	return ([game.fighters[0], game.fighters[2]] if pair else [game.fighters[0]]).filter(func(f: Fighter): return f.state != "dead")

## The buttons for fighter i when two play.
func buttons(i: int) -> int:
	if game.demo: return game.cpus[i].think(game.fighters[i], game.fighters[i].foe, game)
	return Pad.read(1) if i == 2 else Pad.read(0) | game.touch.bits

## Runs at the start of the round, after the fighters exist. The second one is an unseen stand-in
## that follows the monster about: it carries its bones, and it's what your dino turns to face.
func apply() -> void:
	var it: Fighter = game.fighters[1]
	it.friend = true
	it.visible = false
	it.bones = life()
	if pair:
		game.hunt.down = [0, 0, 0]
		game.fighters[2].foe = it
		game.hunt.dress(game.fighters[2])
	game.limit = TIME * 60
	game.event_at = 999999
	game.next_meteor = 999999
	for r in game.rocks: r.breaks = 999999
	wait = 90
	ram = -1
	ice = {}
	turn = 0
	_follow()

func _follow() -> void:
	var it: Fighter = game.fighters[1]
	it.position = Vector2(game.monster.x, game.ROCK_Y)
	it.vel = Vector2.ZERO
	it.sink = 0.0
	it.on_ground = false          # so nobody bumps into thin air
	it.safe = 99

## Called every tick of a fight. True when the usual rules have no say, because time is up or two are playing.
func tick() -> bool:
	_follow()
	if game.fight_ticks >= game.limit:
		game.winner = 1
		game.reason = "It got bored and swam away"
		game.finishing = game.FINISH_TICKS
		return true
	if pair and _both_down(): return true
	if ram >= 0: _ram()
	elif game.monster.t < 0:
		wait -= 1
		if wait <= 0: _attack()
	return pair

# One down is out for a while. Two down is the end of it.
func _both_down() -> bool:
	if up().is_empty():
		game.winner = 1
		game.reason = "It got the both of you"
		game.finishing = game.FINISH_TICKS
		return true
	for i in [0, 2]:
		if game.fighters[i].state != "dead": continue
		game.hunt.down[i] += 1
		if game.hunt.down[i] >= game.hunt.DOWN_TICKS: game.hunt._return(i)
	return false

# How much faster it is by now, from 0 to 1.
func _angry() -> float:
	return 1.0 - game.fighters[1].bones / float(life())

# It goes for the closest gap. Stay away from the edge and it comes up under you instead.
func _attack() -> void:
	var here := up()
	var me: Fighter = here[game.rng.randi() % here.size()]
	turn += 1
	wait = int(REST * (1.0 - 0.5 * _angry()))
	var near: float = game.monster.GAPS[0]
	for g in game.monster.GAPS:
		if absf(g - me.position.x) < absf(near - me.position.x): near = g
	var under: int = game.rock_under(me.position.x)
	if under >= 0 and turn % 3 == 0 or (absf(near - me.position.x) > 95.0 and turn % 2 == 0 and under >= 0):
		ice = game.rocks[under]
		ram = 0
		game.monster.x = ice.x + ice.w * 0.5
		return
	if game.rng.randf() < 0.2: near = game.monster.GAPS[game.rng.randi() % 2]
	game.monster.come(near, int(35 * _angry()))

func _ram() -> void:
	ram += 1
	if ram % 14 == 1 and ram < RUMBLE: Sfx.play("crack", 0.6)
	if ram == RUMBLE:
		game.shake = 10.0
		Sfx.play("heavy", 0.5)
		for x in [ice.x, ice.x + ice.w]: game.splash(x, 10)
		for me: Fighter in up():
			if me.safe > 0 or not me.on_ground or me.in_tar() or me.position.x < ice.x or me.position.x > ice.x + ice.w: continue
			me.go("stun")
			me.stun_for = 26
			me.vel = Vector2(3.0 if me.position.x < ice.x + ice.w * 0.5 else -3.0, -7.0)
			me.on_ground = false
			hurt(me)
			me.safe = 60
	if ram >= RUMBLE + 24: ram = -1

## A dino pays one bone for getting caught, and the last one costs it the fight.
func hurt(f: Fighter) -> void:
	game.touched[f.id] = true
	f.flash = 5
	f.bones -= 1
	if f.bones <= 0:
		f.bones = 0
		f.die("bones")
		return
	f._resize()
	game.drop_bone(f.position + Vector2(0, -20), Vector2(game.rng.randf_range(-2.5, 2.5), -5.0), f.id)

## Someone bit it.
func wound() -> void:
	var it: Fighter = game.fighters[1]
	it.bones -= 1
	if it.bones > 0: return
	it.bones = 0
	game.winner = 0
	game.reason = "It sank back into the deep"
	for i in 50: game._fx(Vector2(game.monster.x, game.ROCK_Y - 50.0), Vector2(randf_range(-6, 6), randf_range(-8, 0)), [game.CREAM, Color("63b3b8"), Color("e9f7ff")][i % 3], 4)
	Sfx.play("roar", 0.5)
	game.shake = 14.0
	game.finishing = game.FINISH_TICKS

## Is this the platform it is about to hit, or just hit?
func shaking(r: Dictionary) -> bool:
	return active and ram >= 0 and ram < RUMBLE and is_same(r, ice)

func lift(r: Dictionary) -> float:
	return roundf(-12.0 * sin(clampf((ram - RUMBLE) / 24.0, 0.0, 1.0) * PI)) if active and ram >= RUMBLE and is_same(r, ice) else 0.0

## The shadow under the ice, over the water.
func paint(c: CanvasItem) -> void:
	if not active or ram < 0 or ram > RUMBLE + 6: return
	var x: float = ice.x + ice.w * 0.5
	var y: float = game.surface() + 14.0 + 26.0 * (1.0 - clampf(ram / float(RUMBLE), 0.0, 1.0))
	for k in 5: c.draw_rect(Rect2(roundf(x - 62 + k * 9), roundf(y + absf(k - 2) * 2.0), 124 - k * 18, 7), Color(0.03, 0.05, 0.12, 0.35))
	if int(ram / 7.0) % 2: game._text(c, "Jump!", Vector2(x, game.surface() + 40.0), 16, Color("ff5a36"), 1)

## Called once when the fight is decided.
func finish(won: bool) -> void:
	fresh = won and not beaten
	if not fresh: return
	beaten = true
	var f := ConfigFile.new()
	f.set_value("deep", "beaten", true)
	f.save(SAVE)

func result_choose(i: int) -> void:
	if game.winner == 0 or i == 1: game._to_menu()
	else: begin(pair)

func paint_result(c: CanvasItem) -> void:
	var won: bool = game.winner == 0
	c.draw_rect(Rect2(0, 92, 640, 152), Color(0.11, 0.06, 0.15, 0.85))
	game._text(c, "The water goes quiet" if won else "Still hungry", Vector2(320, 130), 32, game.TEAM[0] if won else game.HOT, 1)
	game._text(c, game.reason, Vector2(320, 154), 16, game.CREAM, 1)
	var note := "Beaten in %d seconds" % int(game.fight_ticks / 60.0)
	if fresh: note = "New color for every dino: Deep"
	if not won: note = "Bite when its jaws snap shut. Jump when the ice shakes."
	game._line(c, note, Vector2(320, 178), game.HOT)
	game._buttons(c, ["Menu"] if won else ["Try again", "Menu"], 214, true)
