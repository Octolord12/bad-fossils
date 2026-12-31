extends RefCounted
## Party hat: the match rule where one paper hat drops in and any hit knocks it off again.
## Wear it for fifteen seconds in all and you win. A knockout still wins too. game is main.gd.

const GOAL := 900             # ticks to wear it
const HEAVY := 0.86           # it slips over your eyes, so you run a little slower
const PAPER := [Color("e2483d"), Color("ffc93c"), Color("3fb08f")]

var game
var p := Vector2.ZERO
var v := Vector2.ZERO
var who := -1                 # the dino wearing it, -1 while it is loose
var worn := [0, 0]            # ticks each side has had it on
var rest := 0                 # ticks until someone can pick it up again
var turn := 0.0
var heads := {}               # where the top of the head is, for each frame of each sprite sheet

func _init(g) -> void:
	game = g

func on() -> bool:
	return game.rules.now == game.rules.HAT

func setup() -> void:
	p = Vector2(320, -30)
	v = Vector2.ZERO
	who = -1
	worn = [0, 0]
	rest = 0

## Where the hat is lying, or -1 when someone has it on. The computer goes after it.
func loose_x() -> float:
	return p.x if on() and who < 0 else -1.0

## Every tick of a fight. True when that settled it.
func tick() -> bool:
	if who >= 0:
		var f: Fighter = game.fighters[who]
		if f.state in ["stun", "dead"]: _drop(f)
		else:
			worn[who] += 1
			p = f.position + head(f)
			if worn[who] % 60 == 0: Sfx.play("select", 0.8 + worn[who] / float(GOAL))
			if worn[who] >= GOAL:
				_win(who)
				return true
	else: _fall()
	# Out of time: whoever wore it longest.
	if game.fight_ticks < game.limit or worn[0] == worn[1]: return false
	game.winner = 0 if worn[0] > worn[1] else 1
	game.reason = "%d seconds in the hat to %d" % [int(worn.max() / 60.0), int(worn.min() / 60.0)]
	Sfx.music(false)
	Sfx.play("impact")
	game.shake = 26.0
	game.set_mode("impact")
	return true

func _win(side: int) -> void:
	game.winner = side
	game.reason = "Fifteen seconds in the party hat"
	for i in 60: game._fx(p, Vector2(randf_range(-5, 5), randf_range(-7, 0)), PAPER[i % 3], 4 if i % 2 else 2)
	Sfx.play("grow", 1.3)
	game.finishing = game.FINISH_TICKS
	game.replay.mark()

# Loose, it flutters down. The pit is too thick to swallow paper, so it skims back to a platform.
func _fall() -> void:
	rest = maxi(0, rest - 1)
	v.y = minf(v.y + 0.16, 3.0)
	v.x *= 0.985
	p += v
	turn += v.x * 0.08
	if p.x < 24.0 or p.x > 616.0: v.x = -v.x
	p.x = clampf(p.x, 24.0, 616.0)
	var ground: float = game.floor_at(p.x)
	if p.y >= ground and v.y > 0.0:
		p.y = ground
		turn = 0.0
		if ground > game.ROCK_Y:
			var dry: float = game.nearest_rock(p.x)
			v = Vector2(signf((dry if dry >= 0.0 else 320.0) - p.x) * 2.2, -4.0)
			game.splash(p.x, 4)
		else: v = Vector2.ZERO
	if rest > 0: return
	var near: Fighter = null
	for f: Fighter in game.fighters:
		if f.state in ["stun", "dead"] or not f.hurtbox().grow(8.0).has_point(p - Vector2(0, 8)): continue
		if near == null or absf(f.position.x - p.x) < absf(near.position.x - p.x): near = f
	if near == null: return
	who = near.id
	near.tweak("speed", HEAVY)
	game.say(near, "My hat!")
	Sfx.play("pickup", 1.3)

func _drop(f: Fighter) -> void:
	who = -1
	rest = 30
	f.tweak("speed", 1.0 / HEAVY)
	v = Vector2(signf(f.vel.x if f.vel.x != 0.0 else 1.0) * game.rng.randf_range(1.5, 3.5), -5.0)
	Sfx.play("pop", 1.4)

## From a dino's feet to the top of its head, in the frame it is showing.
func head(f: Fighter) -> Vector2:
	var at := spot(game.art[f.kind().art + "1"], f.dino, f.frame)
	return Vector2((at.x - 62.0) * f.px() * f.face, (at.y - 65.0) * f.px() + roundf(f.sink * 26.0 * f.px()))

# The highest pixel near the front of the picture. Looked up once per frame and kept.
func spot(tex: Texture2D, d: int, fr: int) -> Vector2:
	var key := d * 100 + fr
	if heads.has(key): return heads[key]
	var img: Image = tex.get_image().get_region(Rect2i((fr % 8) * 128, int(fr / 8.0) * 66, 128, 66))
	if img.is_compressed(): img.decompress()
	var box := img.get_used_rect()
	var best := Vector2(box.end.x - 10, box.position.y + 4)
	for y in range(box.position.y, box.end.y):
		for x in range(maxi(0, box.end.x - 20), box.end.x - 4):
			if img.get_pixel(x, y).a < 0.5: continue
			heads[key] = Vector2(x + 1, y + 2)
			return heads[key]
	heads[key] = best
	return best

func paint(c: CanvasItem) -> void:
	var at := p
	var s := 1.0
	var lean := turn
	if who >= 0:
		var f: Fighter = game.fighters[who]
		at = f.position + head(f)
		s = 1.0 + f.size * 0.5
		lean = 0.14 * f.face + sin(game.ticks * 0.2) * 0.05
	draw(c, at, s, lean)

## A striped paper cone with a bobble on top. at is the middle of its brim.
static func draw(c: CanvasItem, at: Vector2, s: float, lean: float) -> void:
	c.draw_set_transform(at.round(), lean, Vector2(s, s))
	Maps.shape(c, PackedVector2Array([Vector2(-11, 2), Vector2(0, -27), Vector2(11, 2)]), Color("1c1026"))
	for k in 6:
		var y := -k * 4.0
		var w := 9.0 - k * 1.5
		Maps.shape(c, PackedVector2Array([Vector2(-w, y), Vector2(-w + 1.5, y - 4), Vector2(w - 1.5, y - 4), Vector2(w, y)]), PAPER[k % 3])
	Maps.dot(c, Vector2(0, -26), 5, Color("1c1026"))
	Maps.dot(c, Vector2(0, -26), 3.5, Color("fff0cf"))
	c.draw_set_transform(Vector2.ZERO)

# Seconds worn so far, under the clock.
func paint_score(c: CanvasItem) -> void:
	var y := 80.0 if game.touch.seen else 56.0
	for i in 2:
		game._text(c, str(int(worn[i] / 60.0)), Vector2(308 if i == 0 else 332, y), 16, game.HOT if who == i and int(game.ticks / 10.0) % 2 else game.TEAM[i], 2 if i == 0 else 0)
	game._text(c, "-", Vector2(320, y), 16, game.CREAM, 1)
