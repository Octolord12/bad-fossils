extends RefCounted
## The training room: a match rule with no clock, no meteors and no way to lose. The rival can
## stand still or fight back, and the last hit shows as a number. game is main.gd.

const FOREVER := 1000000000
const SWITCH := Rect2(476, 82, 152, 28)
const SIZES := [Rect2(12, 82, 120, 28), Rect2(508, 136, 120, 28)]     # tap to change either dino's size

var game
var still := true         # the rival just stands there
var power := 0            # how hard the last hit was. 100 knocks a bone off
var best := 0             # longest combo this session

func _init(g) -> void:
	game = g

func on() -> bool:
	return game.rules.now == game.rules.TRAIN

## Straight here from the end of the tutorial.
func begin() -> void:
	game.vs_cpu = true
	game.rung = -1
	game.map = 0
	game.rules.choice = game.rules.TRAIN
	game.start_match()

## Runs after the normal round setup: switch off everything on a timer.
func setup() -> void:
	power = 0
	best = 0
	game.limit = FOREVER
	game.golden_at = FOREVER
	game.event_at = FOREVER
	game.next_meteor = FOREVER
	for r in game.rocks: r.breaks = FOREVER

func hit(amount: float) -> void:
	power = roundi(amount)

func flip() -> void:
	still = not still
	Sfx.play("select", 1.4)

## The next size up for one dino, then back to the smallest, to try the moves at every size.
func grow(who: int) -> void:
	var f = game.fighters[who]
	if f.state == "stun": return
	f.bones = maxi(3, Tuning.SIZE_AT[(f.size + 1) % 3])
	var said: int = game.words.size()
	f._resize()
	game.words.resize(said)     # its name is already in the corner, so no pop-up
	Sfx.play("select", 1.0 + 0.2 * f.size)

## A key or a tap that belongs to the training room. True if it was one.
func key(code: int) -> bool:
	if code in [KEY_1, KEY_2]: grow(code - KEY_1)
	elif game.vs_cpu and code in [KEY_ENTER, KEY_KP_ENTER]: flip()
	else: return false
	return true

func tap(at: Vector2) -> bool:
	for i in 2:
		if _size_box(i).grow(6).has_point(at): return key(KEY_1 + i)
	return SWITCH.grow(6).has_point(at) and key(KEY_ENTER)

## With two players there is no rival switch, so the second button moves up into its place.
func _size_box(i: int) -> Rect2:
	return SIZES[i] if game.vs_cpu else Rect2(SIZES[i].position.x, 82, 120, 28)

## Every tick, after both dinos have moved. Nobody can run out of bones or go under.
func tick() -> void:
	for f in game.fighters:
		f.sink = minf(f.sink, 0.9)
		if f.bones < 3 and f.state != "stun":
			while f.bones < 3: f.gain_bone()
	best = maxi(best, maxi(game.best_combo[0], game.best_combo[1]))
	# A rival standing still can't climb out of the pit by itself.
	var them = game.fighters[1]
	if game.vs_cpu and still and them.in_tar() and them.state == "free":
		them.sink = 0.0
		them.vel = Vector2.ZERO
		var x: float = game.nearest_rock(them.position.x)
		if x >= 0: them.position = Vector2(x, game.floor_at(x))

func paint(c: CanvasItem) -> void:
	var y := 54 if not game.touch.seen else 82
	game._text(c, "Training", Vector2(320, 30), 16, game.HOT, 1)
	game._text(c, "Hit %d   Best combo %d" % [power, best], Vector2(320, y), 16, game.CREAM, 1, game.font)
	var keys: bool = not game.touch.seen
	game.menu_rects.clear()
	for i in 2:
		var box := _size_box(i)
		game._button(c, box, ("Your size" if i == 0 else "Its size") if game.vs_cpu else "Size", false)
		if keys: game._text(c, str(i + 1), Vector2(box.get_center().x, box.end.y + 16), 16, game.CREAM, 1, game.font)
	if not game.vs_cpu: return
	game._button(c, SWITCH, "Rival still" if still else "Rival fights", false)
	if keys: game._text(c, "Enter", Vector2(SWITCH.get_center().x, 126), 16, game.CREAM, 1, game.font)
