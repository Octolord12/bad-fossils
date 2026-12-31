extends RefCounted
## The Mosasaur under the Ice Lake and the River. A fin circles in one of the gaps, then up it comes,
## snapping. It swallows loose bones and tosses any dino in reach. Hit it while it is out of the water
## and it spits up everything it ate, and two bones more. game is main.gd.

const FIRST := 540            # ticks before the first visit
const EVERY := 780            # from one visit to the next
const WARN := 95              # ticks the fin circles
const LEAP := 84              # ticks out of the water
const HIGH := 138.0           # how far out it comes
const GAPS := [210.0, 430.0]  # the middle of the water between platforms
const EXTRA := 2              # bones it brings up from the deep

var game
var x := 210.0
var t := -1                   # ticks into this visit, -1 while it is away
var belly := 0                # bones swallowed this visit
var shut := false             # the jaws have snapped
var hurt := false             # someone hit it, so it's on its way down

func _init(g) -> void:
	game = g

# Stories and the daily were balanced without it, and everyone has to get the same daily.
func on() -> bool:
	return game.arena().get("monster", false) and not (game.story.active or game.daily.active or game.tutorial.active)

# Both sides of an online fight have to start out exactly the same, so nothing may be left over.
func reset() -> void:
	t = -1
	x = GAPS[0]
	belly = 0
	shut = false
	hurt = false

## Starts a visit. A head start makes the warning shorter.
func come(where: float, ahead := 0) -> void:
	t = ahead
	x = where
	belly = 0
	shut = false
	hurt = false

## Circling, or already out: keep away from x.
func near() -> bool:
	return t >= 25

# How much of it is above the water.
func _out() -> float:
	return sin(clampf((t - WARN) / float(LEAP), 0.0, 1.0) * PI) * HIGH if t >= WARN else 0.0

func _body() -> Rect2:
	var h := _out()
	return Rect2(x - 26.0, game.surface() - h, 52.0, h)

## Every tick of a fight.
func tick() -> void:
	if not on(): return
	if t < 0:
		if game.deep.active: return     # it decides for itself there
		var now: int = game.fight_ticks - FIRST
		if now < 0 or now % EVERY != 0 or game.limit - game.fight_ticks < WARN + LEAP: return
		come(GAPS[game.rng.randi() % GAPS.size()])
		return
	t += 1
	if t == WARN:
		Sfx.play("roar", 0.7)
		game.splash(x, 22)
		game.shake = maxf(game.shake, 4.0)
	if t >= WARN + LEAP:
		game.splash(x, 16)
		Sfx.play("splat", 0.6)
		t = -1
		return
	if t < WARN + 6 or hurt: return
	var up := (t - WARN) / float(LEAP)
	if up > 0.34 and not shut:
		shut = true
		Sfx.play("bite", 0.6)
	if up < 0.6: _eat()
	for b in game.thrown.filter(func(b): return _body().has_point(b.p)):
		game.thrown.erase(b)
		belly += 1
		_spit(b.who)
		return

# Anything in the jaws goes down, except dinos. Those are too big, so they get thrown.
func _eat() -> void:
	var jaws := Rect2(x - 34.0, game.surface() - _out() - 4.0, 68.0, 84.0)
	for b in game.bones.filter(func(b): return not b.has("held") and b.age > 12 and jaws.has_point(b.p)):
		game.bones.erase(b)
		belly += 3 if b.has("gold") else 1
		Sfx.play("pickup", 0.6)
	if game.ball.on() and game.ball.wait == 0 and jaws.has_point(game.ball.p) and game.ball.v.y > -4.0:
		game.ball.v = Vector2(3.0 if game.ball.p.x > x else -3.0, -8.0)
	for f: Fighter in game.fighters:
		if f.state == "dead" or f.safe > 0 or f.friend or not jaws.intersects(f.hurtbox()): continue
		var away := 1.0 if f.position.x > x else -1.0
		var giant: bool = game.hunt.active and f.id == 1
		f.go("stun")
		f.stun_for = 24
		f.vel = Vector2(away * 4.6, -6.5) * (0.5 if giant else 1.0)
		f.sink = 0.0
		f.on_ground = false
		f.safe = 70
		f.flash = 5
		game.touched[f.id] = true
		if game.deep.active: game.deep.hurt(f)
		elif f.bones > 1 and not giant:
			f.bones -= 1
			f._resize()
			belly += 1
		game.say(f, "Chomp!")
		game.burst(f.position + Vector2(0, -20), int(away), 9)
		game.shake = maxf(game.shake, 6.0)
		Sfx.play("heavy", 0.8)
		shut = true

## Could f bite it right now, with a bite that lands this far in front?
func open_to(f: Fighter, reach: float) -> bool:
	var d := (x - f.position.x) * f.face
	return t >= WARN + 10 and not hurt and _out() > 30.0 and d > 0.0 and d < reach + 20.0

## Fighter f attacked the space in box. True if the monster was in it.
func bite(f: Fighter, box: Rect2) -> bool:
	if t < WARN + 6 or hurt or not box.intersects(_body()): return false
	_spit(f)
	return true

func _spit(f: Fighter) -> void:
	hurt = true
	var up := (t - WARN) / float(LEAP)
	if up < 0.5: t = WARN + int(LEAP * (1.0 - up))     # just as high, but going down now
	for i in mini(belly + (1 if game.deep.active else EXTRA), 9):
		game.drop_bone(Vector2(x, game.surface() - _out() + 12.0), Vector2(game.rng.randf_range(-3.8, 3.8), game.rng.randf_range(-6.0, -4.0)), -1)
	belly = 0
	if game.deep.active: game.deep.wound()
	game.say(f, "Spit it out!")
	game.hitstop = 5
	game.burst(Vector2(x, game.surface() - _out() + 20.0), f.face, 9)
	Sfx.play("roar", 1.3)

## Drawn before the water, which hides whatever is still below it.
func paint(c: CanvasItem) -> void:
	if t < WARN: return
	var at := Vector2(x - 56.0, game.surface() - _out()).round()
	c.draw_texture_rect_region(game.art.mosasaur, Rect2(at, Vector2(112, 168)), Rect2(112 if shut else 0, 0, 112, 168), Color(1.6, 1.3, 1.3) if hurt and int(t / 3.0) % 2 else Color.WHITE)

## Drawn over the water: the fin and the bubbles before it jumps, and the foam around it.
func paint_over(c: CanvasItem) -> void:
	if t < 0: return
	var y: float = game.surface()
	if t >= WARN:
		for i in 11: Maps.dot(c, Vector2(x + (i - 5) * 7.0, y + 1.0 + sin(t * 0.4 + i * 1.7) * 2.0), 4.0 + (i % 3), Color(0.92, 0.97, 1.0, 0.85))
		return
	var turn := t * 0.09
	var fx := roundf(x + cos(turn) * 12.0)
	var show := clampf(t / 20.0, 0.0, 1.0)
	c.draw_rect(Rect2(x - 26, y + 12, 52, 8), Color(0.04, 0.06, 0.14, 0.4 * show))
	c.draw_rect(Rect2(x - 18, y + 8, 36, 16), Color(0.04, 0.06, 0.14, 0.4 * show))
	var way := -1.0 if sin(turn) > 0 else 1.0
	for k in 7:     # the fin, a stack of steps leaning back
		var tall := roundf(14.0 * show) - k * 2.0
		if tall > 0: c.draw_rect(Rect2(fx - way * k * 2.0 - 1.0, y - tall, 2, tall + 2), Color("1d465f") if k < 5 else Color("2f6f86"))
	for i in 5:
		var q := fposmod(t * 0.03 + i * 0.2, 1.0)
		Maps.dot(c, Vector2(x + sin(i * 2.4) * 16.0, y + 8.0 - q * 8.0), 1.5 + q * 3.0, Color(0.92, 0.97, 1.0, 0.7 * (1.0 - q)))
	if int(t / 8.0) % 2: game._text(c, "!", Vector2(x, y - 26.0), 32, Color("ff5a36"), 1)
