extends RefCounted
## Survival: one dino after another, for as long as you keep winning. Your bones carry over.
## game is main.gd.

const SAVE := "user://survival.cfg"
const MAX_BONES := 12         # the most you can carry into the next fight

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
	return mini(8, Tuning.START_BONES + int((wave - 1) / 3.0))

## Runs at the start of the round, after the fighters exist.
func apply() -> void:
	game.cpus[1].level = level()
	_load_up(game.fighters[0], carried)
	_load_up(game.fighters[1], rival_bones())

# Gives a dino this many bones and the size that goes with them.
func _load_up(f: Fighter, count: int) -> void:
	f.bones = count
	f.size = 0
	for i in range(1, Tuning.SIZE_AT.size()):
		if count >= Tuning.SIZE_AT[i]: f.size = i

## Called once when a fight is decided. A win adds a bone for the road.
func finish(won: bool) -> void:
	if won:
		carried = clampi(game.fighters[0].bones + (1 if game.touched[0] else 2), Tuning.START_BONES, MAX_BONES)   # no hits taken: two bones
		wave += 1
	if beaten() <= best: return
	best = beaten()
	fresh = true
	var f := ConfigFile.new()
	f.set_value("survival", "best", best)
	f.save(SAVE)

# Leaving survival: give the player their own difficulty setting back.
func leave() -> void:
	picking = false
	if not active: return
	active = false
	game.level = old_level

# The buttons on the result screen.
func result_choose(pick: int) -> void:
	if pick == 1:
		game._to_menu()
	elif game.winner == 0:
		_next_fight()
	else:
		begin()

# The card shown after each fight.
func paint_result(c: CanvasItem) -> void:
	var won: bool = game.winner == 0
	c.draw_rect(Rect2(0, 92, 640, 152), Color(0.11, 0.06, 0.15, 0.85))
	game._text(c, "Wave %d cleared!" % beaten() if won else "Run over", Vector2(320, 130), 32, game.TEAM[0] if won else game.HOT, 1)
	game._text(c, game.reason, Vector2(320, 154), 16, game.CREAM, 1)
	var note := "You carry %d bones into the next fight" % carried + ("" if game.touched[0] else ". Flawless bonus!")
	if not won: note = "Dinos beaten: %d. %s" % [beaten(), "A new best!" if fresh else "Your best: %d" % best]
	game._text(c, note, Vector2(320, 178), 8, game.HOT, 1, game.font)
	game._buttons(c, ["Next fight" if won else "Try again", "Menu"], 214, true)
