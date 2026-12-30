extends RefCounted
## After hours: at night the skeletons in the museum climb down and fight you, back in the arena
## you dug them out of. The more of one you saved, the harder it fights. One that is at least half
## there also puts itself back together once. Beat it and your dino can wear its bones (skins.gd).
## game is main.gd.

const Data := preload("res://scripts/story_data.gd")
const SAVE := "user://night.cfg"
const DARK := Color(0.56, 0.6, 0.9)      # what moonlight does to the arena. The dinos stay bright
const WHOLE := 50                         # percent needed to get up again
const FINE := 85                          # percent that earns it an extra bone to start with
const DOWN := 100                         # ticks it lies there first
const RISE := 45                          # the last ticks of those, when it gets up
const LIGHT := {sink = 0.55, armor = 1.2, speed = 1.06}     # no meat on it: hard to sink, easy to knock apart

var game
var picking := false          # on the dino picker, about to start
var active := false
var who := 0                  # which exhibit is out
var beat := {}                # exhibits beaten so far: dino number -> true
var fresh := false            # this win was the first against this one
var risen := false            # it already got up once
var down := 0                 # ticks since it fell apart

# Runs when the game opens: which ones have been beaten.
func _init(g) -> void:
	game = g
	var f := ConfigFile.new()
	if f.load(SAVE) == OK: beat = f.get_value("night", "beat", {})

func pct() -> int:
	return int(game.dig.kept[who].pct) if game.dig.kept.has(who) else 0

# From the museum: choose who you bring.
func open(d: int) -> void:
	if not game.dig.kept.has(d): return
	who = d
	game.vs_cpu = true
	game.rung = -1
	game.survival.picking = false
	game.hunt.picking = false
	picking = true
	game.sel = 0
	game.set_mode("select")
	game.pick = game.picks[0]

func begin() -> void:
	picking = false
	active = true
	fresh = false
	game.start_match()

# A poor specimen is always easy. The rest follow your own difficulty setting, and only a nearly
# complete one ever plays on hard.
func level() -> int:
	return 0 if pct() < 40 else mini(game.level, 2 if pct() >= FINE else 1)

## Runs at the start of the round, after the fighters exist.
func apply() -> void:
	risen = false
	down = 0
	game.world.modulate = DARK
	for f in game.fighters: f.self_modulate = Color(1.0 / DARK.r, 1.0 / DARK.g, 1.0 / DARK.b)
	var it: Fighter = game.fighters[1]
	it.tex = game.art[Tuning.DINOS[who].art + "_bones"]
	if game.fighters[0].tex == it.tex: game.fighters[0].tex = game.art[Tuning.DINOS[who].art + "1"]     # two sets of bones would be a mess
	for stat in LIGHT: it.tweak(stat, LIGHT[stat])
	if pct() >= FINE: it.bones += 1
	game.cpus[1].level = level()

## Called every tick of a fight. True while the skeleton is on the ground but not beaten yet.
func tick() -> bool:
	var it: Fighter = game.fighters[1]
	if it.state != "dead" or it.lost_by != "bones" or risen or pct() < WHOLE or game.fighters[0].state == "dead": return false
	down += 1
	if down == DOWN - RISE: Sfx.play("crack", 0.8)
	if down > DOWN - RISE: it.t = DOWN - down          # the falling-over animation, backwards
	if down < DOWN: return true
	risen = true
	it.bones = 2
	it.size = 0
	it.sink = 0.0
	it.vel = Vector2.ZERO
	it.safe = 80
	it.go("free")
	game.shake = 8.0
	game.say(it, "Again!")
	Sfx.play("roar", 1.5)
	return false

## Called once when the fight is decided.
func finish(won: bool) -> void:
	fresh = won and not beat.has(who)
	if not fresh: return
	beat[who] = true
	var f := ConfigFile.new()
	f.set_value("night", "beat", beat)
	f.save(SAVE)

func leave() -> void:
	picking = false
	active = false
	game.world.modulate = Color.WHITE

# Back to the museum, looking at the same exhibit.
func home() -> void:
	leave()
	game.dig.open_hall(who)

func result_choose(i: int) -> void:
	if game.winner == 0 or i == 1: home()
	else: begin()

func paint_result(c: CanvasItem) -> void:
	var won: bool = game.winner == 0
	var name: String = Data.NAMES[who]
	c.draw_rect(Rect2(0, 92, 640, 152), Color(0.11, 0.06, 0.15, 0.85))
	game._text(c, "Back on the plinth" if won else ("Nobody won" if game.winner < 0 else "%s stays up late" % name), Vector2(320, 130), 32, game.TEAM[0] if won else game.HOT, 1)
	game._text(c, game.reason, Vector2(320, 154), 16, game.CREAM, 1)
	var note := "%s is standing very still now." % name
	if fresh: note = "Your %s can wear these bones. Press the color button on its card." % Tuning.DINOS[who].name
	if not won: note = "It is hard to sink and easy to knock apart." + (" It gets up once." if pct() >= WHOLE else "")
	game._line(c, note, Vector2(320, 178), game.HOT)
	game._buttons(c, ["Museum"] if won else ["Try again", "Museum"], 214, true)
