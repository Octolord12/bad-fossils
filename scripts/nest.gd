extends RefCounted
## Dino eggs: once a round an egg drops in. Bite it open and the baby fights on your side for a
## while, nipping at your rival. A bite sends a rival's baby packing. game is main.gd.

const TOUGH := 3              # bites to crack an egg. Heavy attacks count double
const LIFE := 720             # ticks a baby stays
const NIP := 13.0             # crack damage from one nip
const REST := 45              # ticks between nips
const SCALE := 0.75
const SPEED := 1.9
const SHELL := Color("fff0cf")
const GOLD := Color("ffc93c")
const GOLD_ODDS := 0.2       # how often the egg is golden, with twins inside

var game
var at := -1                  # when the egg drops, -1 for no egg this round
var egg := {}                 # {p, vy, cracks, wobble, gold}, empty when there is none
var babies := []              # {p, v, face, who, life, rest, tex}

func _init(g) -> void:
	game = g

# Story, the tutorial and the daily challenge have scripts of their own, so no eggs there.
func allowed() -> bool:
	return not (game.story.active or game.tutorial.active or game.daily.active or game.ball.on() or game.training.on() or game.deep.active)

## Clears the nest for a new round and picks when the egg drops, away from the other banners.
func apply() -> void:
	egg = {}
	babies.clear()
	at = -1
	if not allowed(): return
	at = game.rng.randi_range(8, 26) * 60
	for i in 6:
		if absi(at - game.golden_at) < 120 or absi(at - game.event_at) < 120: at += 120

## Every tick of a fight.
func tick() -> void:
	if at >= 0 and game.fight_ticks == at: _drop()
	if not egg.is_empty(): _step_egg()
	for b in babies: _step_baby(b)
	babies = babies.filter(func(b): return b.p.x > -30.0 and b.p.x < 670.0)

# The egg falls onto a platform that is not about to break.
func _drop() -> void:
	var safe: Array = game.rocks.filter(func(r): return r.fall == 0.0 and r.breaks - game.fight_ticks > 300)
	if safe.is_empty(): return
	var rock: Dictionary = safe[game.rng.randi() % safe.size()]
	var x: float = rock.x + rock.w * game.rng.randf_range(0.35, 0.65)
	egg = {p = Vector2(x, -12.0), vy = 0.0, cracks = 0, wobble = 0, gold = game.rng.randf() < GOLD_ODDS}
	Sfx.play("grow", 1.7)

func _step_egg() -> void:
	egg.wobble = maxi(0, egg.wobble - 1)
	var ground: float = game.floor_at(egg.p.x)
	if egg.p.y < game.ROCK_Y and egg.vy >= 0.0:
		egg.vy = minf(egg.vy + 0.2, 5.0)
		egg.p.y += egg.vy
		if egg.p.y >= game.ROCK_Y and ground == game.ROCK_Y:
			egg.p.y = game.ROCK_Y
			egg.vy = 0.0
			game.dust(egg.p, 0)
	elif ground > game.ROCK_Y:     # its platform is gone, so the pit takes it
		egg.p.y += 0.5
		if egg.p.y > game.TAR_Y + 24.0: egg = {}

## Fighter f attacked the space in box. True if there was an egg or a rival's baby in it.
func bite(f: Fighter, box: Rect2, crack: int) -> bool:
	for b in babies:
		if b.who == f or b.life <= 0 or not box.intersects(Rect2(b.p + Vector2(-14, -26), Vector2(28, 26))): continue
		b.life = 0
		b.v = Vector2(f.face * 5.0, -6.0)
		game.say(f, "Shoo!")
		game.burst(b.p + Vector2(0, -12), f.face, 6)
		Sfx.play("pop", 1.5)
		return true
	# Dinos always face their rival, so an egg behind one still counts.
	var both := box.merge(Rect2(f.position.x * 2.0 - box.end.x, box.position.y, box.size.x, box.size.y))
	if egg.is_empty() or not both.intersects(Rect2(egg.p + Vector2(-11, -26), Vector2(22, 26))): return false
	egg.cracks += 2 if crack >= 60 else 1
	egg.wobble = 14
	game.hitstop = 3
	for i in 5: game._fx(egg.p + Vector2(0, -14), Vector2(randf_range(-2, 2), randf_range(-3, -1)), SHELL, 2)
	Sfx.play("crack", 1.6)
	if egg.cracks >= TOUGH: _hatch(f)
	return true

func _hatch(f: Fighter) -> void:
	for i in 14: game._fx(egg.p + Vector2(0, -14), Vector2(randf_range(-3.5, 3.5), randf_range(-5, -1)), SHELL, 4 if i % 2 else 2)
	# Twins leap out to either side, and take turns to nip.
	for i in (2 if egg.gold else 1):
		var out := (3.0 if i else -3.0) if egg.gold else 0.0
		babies.append({p = egg.p, v = Vector2(out, -5.0), face = f.face, who = f, life = LIFE, rest = 40 + i * 20, tex = f.tex})
	if egg.gold and f.id == 0: game.badges.earn("twins")
	game.say(f, "Twins!" if egg.gold else "It's a baby!")
	egg = {}
	Sfx.play("roar", 1.9)

# A baby runs at the closest rival, hops over gaps and skips across the pit.
func _step_baby(b: Dictionary) -> void:
	b.life -= 1
	b.rest = maxi(0, b.rest - 1)
	var prey: Fighter = null
	if b.life > 0 and b.who.state != "dead":
		for r: Fighter in b.who.rivals():
			if r.state != "dead" and (prey == null or absf(r.position.x - b.p.x) < absf(prey.position.x - b.p.x)): prey = r
	var grounded: bool = b.v.y == 0.0
	if prey:
		var gap: float = prey.position.x - b.p.x
		if absf(gap) > 6.0: b.face = 1 if gap > 0 else -1
		b.v.x = move_toward(b.v.x, b.face * SPEED if absf(gap) > 14.0 else 0.0, 0.25)
		# Jump at anything out of reach.
		var near := prey.hurtbox().grow(6.0).intersects(Rect2(b.p + Vector2(-12, -24), Vector2(24, 24)))
		if grounded and not near and absf(gap) < 40.0: b.v.y = -6.0
		if near and b.rest == 0 and prey.safe == 0: _nip(b, prey)
	elif b.life < 0:     # time to go home: off the closest side, or whichever way it was knocked
		if grounded: b.face = 1 if (b.v.x > 0.0 if absf(b.v.x) > 2.5 else b.p.x > 320.0) else -1
		if grounded: b.v.x = b.face * 3.0
	else: b.v.x = move_toward(b.v.x, 0.0, 0.3)
	if grounded and (game.rock_under(b.p.x) < 0 or (b.v.x != 0.0 and game.rock_under(b.p.x + b.face * 14.0) < 0)):
		b.v.y = -6.5     # too light to sink
	b.p.x += b.v.x
	b.v.y += 0.35
	b.p.y += b.v.y
	var ground: float = game.floor_at(b.p.x)
	if b.v.y > 0.0 and b.p.y >= ground:
		b.p.y = ground
		b.v.y = 0.0

func _nip(b: Dictionary, prey: Fighter) -> void:
	b.rest = REST
	b.v = Vector2(-b.face * 1.5, -3.0)
	if prey.friend: return
	prey.crack += NIP * float(prey.kind().armor)
	prey.flash = 4
	game.touched[prey.id] = true
	game.burst(b.p + Vector2(b.face * 10, -14), b.face, 3)
	Sfx.play("bite", 1.7)
	if prey.crack >= 100.0:
		prey.crack = 0.0
		prey.lose_bone(b.face, 1)

## On the result screen the babies hop for joy.
func cheer() -> void:
	for b in babies:
		b.v.y += 0.35
		b.p.y += b.v.y
		if b.v.y > 0.0 and b.p.y >= game.floor_at(b.p.x):
			b.p.y = game.floor_at(b.p.x)
			b.v.y = -3.0 if b.who.state != "dead" else 0.0

## The banner when an egg drops.
func news() -> String:
	return "Golden egg! Twins!" if egg.get("gold", false) else "An egg! Crack it!"

## Where the egg is, for the computer. -1 when there is nothing to bite.
func where() -> float:
	return egg.p.x if not egg.is_empty() and egg.p.y == game.ROCK_Y else -1.0

## Everything that must match between two online games.
func state() -> Array:
	var seen := [at, egg.get("p"), egg.get("cracks")]
	for b in babies: seen.append_array([b.p, b.life, b.rest])
	return seen

func paint(c: CanvasItem) -> void:
	for b in babies:
		if b.life > 0 and b.life < 120 and int(game.ticks / 5.0) % 2: continue     # nearly time to go
		var fr: int = 30 if b.v.y != 0.0 else (8 + int(game.ticks / 3.0) % 6 if absf(b.v.x) > 0.3 else int(game.ticks / 14.0) % 2)
		if b.rest > REST - 10: fr = 17
		game._dino(c, b.tex, fr, b.p.round(), SCALE, b.face)
	if egg.is_empty(): return
	var tilt := sin(egg.wobble * 1.3) * 0.25 if egg.wobble > 0 else (sin(game.ticks * 0.5) * 0.08 if game.ticks % 90 < 24 else 0.0)
	Maps.dot(c, egg.p + Vector2(0, -13), 22, Color(1, 0.95, 0.75, 0.16))
	c.draw_set_transform(egg.p.round(), tilt)
	var shell: Color = GOLD if egg.gold else SHELL
	# Rows of a pixel egg: [height above the ground, half its width].
	for row in [[26, 4], [24, 6], [22, 8], [20, 8], [18, 10], [16, 10], [14, 10], [12, 10], [10, 10], [8, 10], [6, 8], [4, 8], [2, 6]]:
		c.draw_rect(Rect2(-row[1] - 2, -row[0], row[1] * 2 + 4, 2), game.DARK)
		c.draw_rect(Rect2(-row[1], -row[0], row[1] * 2, 2), shell)
		c.draw_rect(Rect2(row[1] - 4, -row[0], 4, 2), Color("d98a1f") if egg.gold else Color("e0b98a"))
	c.draw_rect(Rect2(-4, -28, 8, 2), game.DARK)
	for s in [[-6, -20, 4], [2, -14, 4], [-4, -8, 4], [0, -22, 2]]: c.draw_rect(Rect2(s[0], s[1], s[2], s[2]), SHELL if egg.gold else Color("3fb08f"))
	for i in egg.cracks:
		for k in 5: c.draw_rect(Rect2(-8 + i * 7 + (k % 2) * 3, -24 + k * 3 + i * 4, 2, 3), game.DARK)
	c.draw_set_transform(Vector2.ZERO)
