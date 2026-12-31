extends RefCounted
## Pack hunt: you and a partner against one giant. The partner is the computer or a second
## player on the same keyboard. A hunter who goes down comes back after a while, so you only
## lose when both are down at once, or when the time runs out. game is main.gd.
## The giant is always fighters[1]. The hunters are fighters[0] and fighters[2].

const SAVE := "user://hunt.cfg"
const GIANTS := [2, 1, 5, 3, 0]     # which dino is the giant in each hunt, then around again
const SECONDS := 90
const DOWN_TICKS := 480             # how long a hunter stays down
const BACK_BONES := 2

var game
var picking := false          # on the dino picker, about to start
var active := false
var partner_is_person := false
var level := 1                # which hunt this is
var best := 0                 # most giants beaten in a row
var fresh := false
var down := [0, 0, 0]         # ticks since each hunter went down
var picks := [0, 1]           # the two hunters

# Runs when the game opens: load the best run.
func _init(g) -> void:
	game = g
	var f := ConfigFile.new()
	if f.load(SAVE) == OK: best = int(f.get_value("hunt", "best", 0))

# Starts from the first giant with the two dinos you picked.
func begin() -> void:
	picking = false
	active = true
	level = 1
	fresh = false
	game.vs_cpu = not partner_is_person
	picks = game.picks.duplicate()
	game.start_match()

func leave() -> void:
	picking = false
	active = false

# Which dino stands in spot i.
func who(i: int) -> int:
	return giant_dino() if i == 1 else picks[mini(i, 1)]

func giant_dino() -> int:
	return GIANTS[(level - 1) % GIANTS.size()]

func arena() -> int:
	return (level - 1) % Maps.LIST.size()

func giant_name() -> String:
	return "Giant " + str(Tuning.DINOS[giant_dino()].name)

## Everyone the giant can hit.
func hunters() -> Array:
	return [game.fighters[0], game.fighters[2]].filter(func(f: Fighter): return f.state != "dead")

## Runs at the start of the round, after the fighters exist.
func apply() -> void:
	down = [0, 0, 0]
	game.limit = SECONDS * 60
	for r in game.rocks: r.breaks = int(r.breaks * SECONDS / 60.0)
	var g: Fighter = game.fighters[1]
	g.giant = true
	g.bones = mini(9 + level, 20)
	g.size = 2
	g.self_modulate = Color(1.0, 0.55, 0.5)
	g.tweak("sink", 0.5)
	g.tweak("armor", maxf(0.4, 0.66 - 0.02 * level) / float(Tuning.DINOS[g.dino].armor))
	g.tweak("power", 1.0 + 0.12 * level)
	game.cpus[1].level = clampi(level - 1, 0, 2)
	# The partner wears another color, so two of the same dino can be told apart.
	var p: Fighter = game.fighters[2]
	game.cpus[2].level = 1
	p.foe = g
	p.position = Vector2(180.0, game.floor_at(180.0))
	p.face = 1
	dress(p)

## Puts a second dino on your side in another color than yours.
func dress(p: Fighter) -> void:
	var skin := 0 if game.skins.current(p.dino) == 1 else 1
	var sheet: Texture2D = game.art[Tuning.DINOS[p.dino].art + "1"]
	if skin == 1:
		var key: int = p.dino * 10 + 1
		if not game.skins.cache.has(key): game.skins.cache[key] = game.skins._paint(sheet, 1)
		sheet = game.skins.cache[key]
	p.tex = sheet

# The buttons for fighter i this tick.
func buttons(i: int) -> int:
	var f: Fighter = game.fighters[i]
	if i == 1 or game.demo or (i == 2 and not partner_is_person): return game.cpus[i].think(f, f.foe, game)
	if i == 2: return Pad.read(1)
	return Pad.read(0) | game.touch.bits | (0 if partner_is_person else Pad.read(1))

## Called every tick of a fight: pick the giant's target, bring hunters back, and see who won.
func tick() -> void:
	var g: Fighter = game.fighters[1]
	var up := hunters()
	# The giant goes for whoever is closest, but does not change its mind in the middle of a move.
	if not up.is_empty() and (g.foe.state == "dead" or (g.state == "free" and game.fight_ticks % 45 == 0)):
		g.foe = up[0]
		if up.size() > 1 and absf(up[1].position.x - g.position.x) < absf(up[0].position.x - g.position.x): g.foe = up[1]
	if g.state == "dead":
		_over(0, "%s is finished" % giant_name())
		return
	if up.is_empty():
		_over(1, "Both hunters are down")
		return
	for i in [0, 2]:
		if game.fighters[i].state != "dead": continue
		down[i] += 1
		if down[i] >= DOWN_TICKS: _return(i)
	if game.fight_ticks >= game.limit:
		game.winner = 1
		game.reason = "The giant outlasted you"
		Sfx.music(false)
		Sfx.play("impact")
		game.shake = 26.0
		game.set_mode("impact")

# A knockout, for one side or the other.
func _over(side: int, why: String) -> void:
	game.winner = side
	game.reason = why
	game.finishing = game.FINISH_TICKS
	game.replay.mark()

# A hunter climbs back in, on the side away from the giant.
func _return(i: int) -> void:
	var f: Fighter = game.fighters[i]
	var x := 60.0 if game.fighters[1].position.x > 320.0 else 580.0
	down[i] = 0
	f.lost_by = ""
	f.bones = BACK_BONES
	f.size = 0
	f.sink = 0.0
	f.crack = 0.0
	f.vel = Vector2.ZERO
	f.position = Vector2(x, 60.0)
	f.on_ground = false
	f.safe = 120
	f.go("free")
	game.say(f, "Back in!")
	Sfx.play("grow", 1.2)

## Called once when the hunt is decided.
func finish(won: bool) -> void:
	if not won: return
	if level > best:
		best = level
		fresh = true
		var f := ConfigFile.new()
		f.set_value("hunt", "best", best)
		f.save(SAVE)
	game.badges.earn("slay")
	if level >= 5: game.badges.earn("big")

# The buttons on the result screen: go on or try the same giant again, then Menu.
func result_choose(pick: int) -> void:
	if pick != 0:
		game._to_menu()
		return
	if game.winner == 0: level += 1
	fresh = false
	game.start_match()

# How long until a hunter who is down comes back, painted where the name is.
func paint_down(c: CanvasItem, i: int, at: Vector2) -> void:
	game._text(c, "Back in %d" % ceili((DOWN_TICKS - down[i]) / 60.0), at, 16, Color("ff5a36"))

func paint_result(c: CanvasItem) -> void:
	var won: bool = game.winner == 0
	c.draw_rect(Rect2(0, 92, 640, 152), Color(0.11, 0.06, 0.15, 0.85))
	game._text(c, "Hunt %d won!" % level if won else "The giant wins", Vector2(320, 130), 32, game.TEAM[0] if won else game.HOT, 1)
	game._text(c, game.reason, Vector2(320, 154), 16, game.CREAM, 1)
	var note := "Your best hunt: %d" % best
	if won:
		level += 1     # look ahead at the next giant's name
		note = ("A new best! " if fresh else "") + "Next: " + giant_name()
		level -= 1
	game._line(c, note, Vector2(320, 178), game.HOT)
	game._buttons(c, ["Next giant" if won else "Try again", "Menu"], 214, true)
