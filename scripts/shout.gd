extends RefCounted
## Shouts for online games: four set phrases, on keys 1 to 4 or by tapping your own name. Only the
## number of the phrase is sent, so nobody can type anything at anybody. They change nothing in the
## fight, so they don't wait for the other game like the buttons do. game is main.gd.

const LIST := ["Nice!", "Oops!", "Rawr!", "Again?"]
const SHOWN := 130            # ticks a shout stays up
const REST := 40              # ticks before you can shout again

var game
var said := [-1, -1]          # which phrase each side said last
var at := [-999, -999]        # and when
var next := 0                 # what the next tap says

func _init(g) -> void:
	game = g

func clear() -> void:
	at = [-999, -999]
	next = 0

func open() -> bool:
	return game.online and not game.leaving and game.mode in ["intro", "fight", "impact", "result"]

## A key was pressed. True when it was a shout.
func key(code: int) -> bool:
	if not open() or code < KEY_1 or code > KEY_4 or Pad.keys[0].has(code) or Pad.keys[1].has(code): return false
	_send(code - KEY_1)
	return true

## A tap at p. True when it was on your own name.
func tap(p: Vector2) -> bool:
	if not open() or not Rect2(0 if game.net.side == 0 else 500, 0, 140, 62).has_point(p): return false
	_send(next)
	next = (next + 1) % LIST.size()
	return true

func _send(n: int) -> void:
	if game.ticks - at[game.net.side] < REST: return
	game.net.send({t = "say", n = n})
	_show(game.net.side, n)

## The other player said something. Whatever came in, only a phrase from the list is shown.
func heard(n: int) -> void:
	if n >= 0 and n < LIST.size() and game.online: _show(1 - game.net.side, n)

func _show(side: int, n: int) -> void:
	said[side] = n
	at[side] = game.ticks
	Sfx.play("roar" if n == 2 else "pop", 1.5 if side == 0 else 1.3)

# A speech bubble under each name.
func paint(c: CanvasItem) -> void:
	for i in 2:
		var age: int = game.ticks - at[i]
		if age > SHOWN: continue
		var words: String = LIST[said[i]]
		var wide: float = game.bold.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 18.0
		var r := Rect2(12.0 if i == 0 else 628.0 - wide, 78.0 - maxf(0.0, 5.0 - age), wide, 22)
		var tip := r.position.x + (14.0 if i == 0 else wide - 22.0)
		c.draw_rect(r.grow(2), game.DARK)
		c.draw_rect(Rect2(tip, r.position.y - 6, 8, 6), game.TEAM[i])
		c.draw_rect(r, game.TEAM[i])
		game._plain(c, words, r.position + Vector2(9, 16), game.DARK)

# What to press, shown before the first round.
func paint_hint(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 332, 640, 28), Color(0.11, 0.06, 0.15, 0.85))
	game._line(c, "Tap your name to shout" if game.touch.seen else "Keys 1 to 4: %s" % "  ".join(LIST), Vector2(320, 351), game.CREAM)
