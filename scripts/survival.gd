extends RefCounted
## Survival: one dino after another, for as long as you keep winning. Your bones carry over,
## and after every win you pick a mutation that lasts for the rest of the run.
## game is main.gd.

const SAVE := "user://survival.cfg"
const MAX_BONES := 12         # the most you can carry into the next fight
const MOST := 3               # how many times one mutation can be taken in a run

## Ones with a "stat" multiply that number in the dino's stat sheet (see tuning.gd).
## The last three have their own code below.
const MUTATIONS := [
	{name = "Long legs", how = "Run faster", stat = "speed", times = 1.12},
	{name = "Springy", how = "Jump higher", stat = "jump", times = 1.1},
	{name = "Iron jaw", how = "Hit harder", stat = "power", times = 1.15},
	{name = "Thick hide", how = "Bones stay on longer", stat = "armor", times = 0.85},
	{name = "Web feet", how = "Sink slower", stat = "sink", times = 0.72},
	{name = "Magnet", how = "Bones drift to you"},
	{name = "Appetite", how = "2 more bones right now"},
	{name = "Feared", how = "Rivals start a bone short"},
]
const MAGNET := 5
const APPETITE := 6
const FEARED := 7

var game
var picking := false          # on the dino picker, about to start a run
var active := false
var wave := 1                 # which fight of the run you are on
var carried := 3              # your bones going into this fight
var best := 0                 # most dinos ever beaten in one run
var fresh := false            # this run beat your best
var rival := 1
var map := 0
var old_level := 1
var owned := {}               # mutation number -> how many times you took it this run
var offer := []               # the mutations to choose from after a win

# Runs when the game opens: load the best run.
func _init(g) -> void:
	game = g
	var f := ConfigFile.new()
	if f.load(SAVE) == OK: best = int(f.get_value("survival", "best", 0))

# Starts a new run with the dino you picked.
func begin() -> void:
	if not active: old_level = game.level
	picking = false
	active = true
	fresh = false
	wave = 1
	carried = Tuning.START_BONES
	owned.clear()
	offer.clear()
	_next_fight()

# Picks a rival and an arena, then starts the fight.
func _next_fight() -> void:
	rival = randi() % Tuning.DINOS.size()
	map = randi() % Maps.LIST.size()
	game.picks[1] = rival
	game.start_match()

# Dinos beaten so far in this run.
func beaten() -> int:
	return wave - 1

## Rivals get smarter and heavier the further you go.
func level() -> int:
	return 0 if wave <= 2 else (1 if wave <= 5 else 2)

func rival_bones() -> int:
	return clampi(Tuning.START_BONES + int((wave - 1) / 3.0) - int(owned.get(FEARED, 0)), 1, 8)

## Runs at the start of the round, after the fighters exist.
func apply() -> void:
	game.cpus[1].level = level()
	_load_up(game.fighters[0], carried)
	_load_up(game.fighters[1], rival_bones())
	for i in owned:
		if MUTATIONS[i].has("stat"): game.fighters[0].tweak(MUTATIONS[i].stat, pow(MUTATIONS[i].times, owned[i]))
	# From wave 6 the rivals mutate too, a little more each time.
	if wave > 5:
		var extra := mini(wave - 5, 10)
		game.fighters[1].tweak("power", 1.0 + 0.05 * extra)
		game.fighters[1].tweak("armor", 1.0 - 0.04 * extra)

## Called every tick of a fight. The magnet slides loose bones your way.
func tick() -> void:
	var pull := int(owned.get(MAGNET, 0))
	var me: Fighter = game.fighters[0]
	if pull == 0 or me.state == "dead": return
	for b in game.bones:
		var d: float = me.position.x - b.p.x
		if absf(d) < 60.0 + 50.0 * pull: b.p.x += signf(d) * minf(absf(d), 0.5 + 0.4 * pull)

# Gives a dino this many bones and the size that goes with them.
func _load_up(f: Fighter, count: int) -> void:
	f.bones = count
	f.size = 0
	for i in range(1, Tuning.SIZE_AT.size()):
		if count >= Tuning.SIZE_AT[i]: f.size = i

## Called once when a fight is decided. A win adds a bone for the road.
func finish(won: bool) -> void:
	offer.clear()
	if won:
		carried = clampi(game.fighters[0].bones + (1 if game.touched[0] else 2), Tuning.START_BONES, MAX_BONES)   # no hits taken: two bones
		wave += 1
		_roll()
	if beaten() <= best: return
	best = beaten()
	fresh = true
	var f := ConfigFile.new()
	f.set_value("survival", "best", best)
	f.save(SAVE)

# Draws three different mutations you can still use.
func _roll() -> void:
	for i in MUTATIONS.size():
		if owned.get(i, 0) >= MOST: continue
		if i == APPETITE and carried >= MAX_BONES: continue
		offer.append(i)
	offer.shuffle()
	offer = offer.slice(0, 3)

# Adds the chosen mutation to the run.
func _take(i: int) -> void:
	owned[i] = owned.get(i, 0) + 1
	if i == APPETITE: carried = mini(MAX_BONES, carried + 2)
	Sfx.play("grow", 1.2)

# Leaving survival: give the player their own difficulty setting back.
func leave() -> void:
	picking = false
	if not active: return
	active = false
	game.level = old_level

# The buttons on the result screen. After a win they are the mutation cards, then Menu.
func result_choose(pick: int) -> void:
	var won: bool = game.winner == 0
	if pick == (maxi(1, offer.size()) if won else 1):
		game._to_menu()
	elif won:
		if pick < offer.size(): _take(offer[pick])
		_next_fight()
	else:
		begin()

# The card shown after each fight.
func paint_result(c: CanvasItem) -> void:
	if game.winner == 0 and not offer.is_empty():
		_paint_offer(c)
		return
	var won: bool = game.winner == 0
	c.draw_rect(Rect2(0, 92, 640, 152), Color(0.11, 0.06, 0.15, 0.85))
	game._text(c, "Wave %d cleared!" % beaten() if won else "Run over", Vector2(320, 130), 32, game.TEAM[0] if won else game.HOT, 1)
	game._text(c, game.reason, Vector2(320, 154), 16, game.CREAM, 1)
	var note := "You carry %d bones into the next fight" % carried
	if not won: note = "Dinos beaten: %d. %s" % [beaten(), "A new best!" if fresh else "Your best: %d" % best]
	game._line(c, note, Vector2(320, 178), game.HOT)
	game._buttons(c, ["Next fight" if won else "Try again", "Menu"], 214, true)

# Three mutations side by side. Choosing one starts the next fight.
func _paint_offer(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 70, 640, 226), Color(0.11, 0.06, 0.15, 0.92))
	game._text(c, "Wave %d cleared!" % beaten(), Vector2(320, 102), 32, game.TEAM[0], 1)
	game._text(c, "Pick a mutation for the next fight", Vector2(320, 123), 16, game.HOT, 1)
	game.menu_rects.clear()
	var left := 320.0 - offer.size() * 103.0 + 5.0
	for i in offer.size():
		var m: Dictionary = MUTATIONS[offer[i]]
		var r := Rect2(left + i * 206, 132, 196, 98)
		var on: bool = i == game.pick
		game.menu_rects.append(r)
		c.draw_rect(r, Color("4a3568") if on else Color("2a1c40"))
		c.draw_rect(r, game.HOT if on else Color("5b4a6e"), false, 2.0)
		var x := r.get_center().x
		game._text(c, m.name, Vector2(x, 154), 16, game.HOT if on else game.CREAM, 1)
		# What it does, over two lines if it needs them.
		game.story._wrap(c, m.how, Vector2(r.position.x + 6, 177), r.size.x - 12, 16, game.CREAM, 1)
		var have := int(owned.get(offer[i], 0))
		if have > 0: game._line(c, "You have %d" % have, Vector2(x, 222), game.TEAM[0])
	game._button(c, Rect2(260, 238, 120, 26), "Menu", game.pick == offer.size())
	var note := "You carry %d bones" % carried + ("" if game.touched[0] else ". Flawless bonus!")
	game._line(c, note, Vector2(320, 286))
