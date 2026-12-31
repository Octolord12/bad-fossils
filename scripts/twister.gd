extends RefCounted
## The twister in the Badlands. It crosses the arena four times a round, scooping up loose bones and
## tossing any dino it meets, then falls apart on the far side and drops the lot in a heap.
## It only depends on the fight clock, so both players in an online game see the same one.
## game is main.gd.

const FIRST := 480            # ticks before the first one stirs
const EVERY := 840            # from one twister to the next
const WARN := 100             # ticks it gathers dust at the edge
const CROSS := 330            # ticks to get to the other side
const FROM := 14.0
const TO := 560.0
const SAND := [Color("c98f5c"), Color("e8bd85"), Color("a86f4a")]
const LIFT := -9.0

var game
var gap := {}                 # dino number -> how far to its right the twister was last tick

func _init(g) -> void:
	game = g

func on() -> bool:
	return game.arena().get("twister", false)

## Ticks into this twister's life, or -1 between twisters.
func age() -> int:
	var t: int = game.fight_ticks - FIRST
	if not on() or t < 0 or t % EVERY >= WARN + CROSS: return -1
	return t % EVERY

## Is it moving yet?
func loose() -> bool:
	return age() >= WARN

## 1 when it goes left to right. It turns back every time.
func dir() -> float:
	return game.wind_dir() * (1.0 if int((game.fight_ticks - FIRST) / float(EVERY)) % 2 == 0 else -1.0)

func where() -> float:
	var x := lerpf(FROM, TO, clampf((age() - WARN) / float(CROSS), 0.0, 1.0))
	return x if dir() > 0 else 640.0 - x

## Every tick of a fight.
func tick() -> void:
	if not on(): return
	var now := age()
	if now == 0: Sfx.play("roar", 0.5)
	if now < WARN:
		gap.clear()
		return
	if now % 30 == 0: Sfx.play("swing", 0.5)
	var x := where()
	for b in game.bones:
		if not b.has("held") and b.age > 12 and absf(b.p.x - x) < 14.0: _hold(b)
	# Bones thrown into it stay in it.
	for b in game.thrown.filter(func(b): return absf(b.p.x - x) < 9.0):
		game.thrown.erase(b)
		game.drop_bone(b.p, Vector2.ZERO, b.who.id)
		_hold(game.bones.back())
	for f: Fighter in game.fighters:
		var side := signf(x - f.position.x)
		if gap.get(f.id, side) != side and f.state != "dead" and f.safe == 0 and not f.friend: _toss(f)
		gap[f.id] = side
	if game.ball.on() and game.ball.wait == 0 and absf(game.ball.p.x - x) < 14.0 and game.ball.v.y > -4.0:
		game.ball.v = Vector2(game.ball.v.x + dir() * 2.0, -7.5)
	var i := 0
	for b in game.bones:
		if not b.has("held"): continue
		b.held += 0.16
		b.spin += 0.25
		b.tar = 0.0
		b.p = Vector2(clampf(x + cos(b.held + i * 1.9) * (16.0 + (i % 5) * 7.0), 24.0, 616.0), game.ROCK_Y - 34.0 - (i % 5) * 26.0 + sin(b.held + i * 1.9) * 5.0)
		i += 1
	if now == WARN + CROSS - 1: _collapse()

func _hold(b: Dictionary) -> void:
	b.held = game.bones.size() * 1.3
	b.v = Vector2(0, 0.01)     # so it is drawn tumbling
	Sfx.play("pickup", 0.6)

## A bone in the twister gets free, by a roar or because it blew itself out.
func let_go(b: Dictionary, v: Vector2) -> void:
	b.erase("held")
	b.age = 0
	b.v = v

# Up you go. It costs a bone if you can spare one, but it does pull you out of the pit.
func _toss(f: Fighter) -> void:
	var giant: bool = game.hunt.active and f.id == 1
	if f.id == 0: game.badges.rode = true
	f.go("stun")
	f.stun_for = 20
	f.vel = Vector2(dir() * 3.0, LIFT * (0.5 if giant else 1.0))
	f.sink = 0.0
	f.on_ground = false
	f.safe = 70
	if f.bones > 1 and not giant:
		f.bones -= 1
		f._resize()
		game.drop_bone(f.position + Vector2(0, -20), Vector2.ZERO, f.id)
		_hold(game.bones.back())
	game.say(f, "Whoosh!")
	Sfx.play("jump", 0.5)

func _collapse() -> void:
	for b in game.bones:
		if b.has("held"): let_go(b, Vector2(game.rng.randf_range(-1.6, 1.6), game.rng.randf_range(-3.5, -1.0)))
	for i in 40: game._fx(Vector2(where() + randf_range(-40, 40), game.ROCK_Y - randf_range(0, 150)), Vector2(randf_range(-3, 3), randf_range(-2, 1)), SAND[i % 3], 4 if i % 2 else 2)
	Sfx.play("splat", 0.5)

## Drawn behind the bones and in front of the dinos.
func paint(c: CanvasItem) -> void:
	var now := age()
	if now < 0: return
	var x := where()
	var t: int = game.ticks
	var base: float = game.surface() if game.rock_under(x) < 0 else game.ROCK_Y
	# It grows out of the ground while it gathers, and thins out as it dies.
	var grown := clampf(now / float(WARN), 0.0, 1.0) * clampf((WARN + CROSS - now) / 20.0, 0.0, 1.0)
	var tall := int(24 * grown)
	for k in tall:
		var w := roundf((10.0 + k * 3.0) * (0.5 + 0.5 * grown))
		var cx := x + sin(t * 0.16 + k * 0.42) * (2.0 + k * 0.4)
		c.draw_rect(Rect2(roundf(cx - w * 0.5), base - 8 - k * 9, w, 9), Color(SAND[k % 3], 0.8 - k * 0.012))
	for k in tall:     # one side lit, the other in shade, so it stands out from the rocks behind
		var w := roundf((10.0 + k * 3.0) * (0.5 + 0.5 * grown))
		var cx := x + sin(t * 0.16 + k * 0.42) * (2.0 + k * 0.4)
		c.draw_rect(Rect2(roundf(cx - w * 0.5) - 2, base - 8 - k * 9, 4, 9), Color(1.0, 0.93, 0.78, 0.9 - k * 0.012))
		c.draw_rect(Rect2(roundf(cx + w * 0.5) - w * 0.25, base - 8 - k * 9, w * 0.25 + 2, 9), Color(0.36, 0.17, 0.2, 0.6 - k * 0.008))
	for k in tall:     # streaks racing round it
		if k % 2: continue
		var w := 10.0 + k * 3.0
		var turn := fposmod(t * 0.07 + k * 0.31, 1.0)
		c.draw_rect(Rect2(roundf(x + sin(t * 0.16 + k * 0.42) * (2.0 + k * 0.4) + (turn - 0.5) * (w - 8.0) - 5.0), base - 5 - k * 9, 10, 2), Color(1.0, 0.92, 0.76, 0.75))
	for i in 7:        # dust kicked up at its foot
		var q := fposmod(t * 0.03 + i * 0.143, 1.0)
		Maps.dot(c, Vector2(x + sin(i * 2.4) * (8 + q * 34), base - q * 12), 3 + q * 7, Color(0.91, 0.74, 0.52, 0.45 * (1.0 - q) * grown))
	if now < WARN and int(t / 6.0) % 2: game._text(c, "Twister!", Vector2(58 if dir() > 0 else 582, 200), 16, game.HOT, 1)
