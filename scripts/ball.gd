extends RefCounted
## Egg ball: the match rule where a giant egg is the ball. Knock it past your rival and off their
## side of the arena. First to five goals, or most goals when the asteroid lands. For the last
## twenty seconds the egg is golden and goals count double. game is main.gd.

const GOALS := 5
const R := 18.0                # size of the ball
const MOUTH := 68.0            # how tall a goal is
const PAUSE := 80              # ticks between a goal and the next kick-off
const BACK := 120              # ticks a beaten dino sits out
const RUSH := 1200             # ticks before the asteroid lands when the egg turns gold
const HOME := [105.0, 535.0]
const RETHINK := [22, 13, 7, 4] # ticks between computer decisions: easy, normal, hard, brutal
const AIM := [0.35, 0.65, 0.92, 0.98] # how often the computer takes a good shot

var game
var goals := [0, 0]
var p := Vector2.ZERO
var v := Vector2.ZERO
var turn := 0.0                # how far the egg has rolled
var wait := 0                  # ticks until the next kick-off, 0 while the ball is in play
var down := [0, 0]             # ticks each dino has been out
var flash := 0
var minds := [{}, {}]          # what each computer player is doing: {clock, hold, tap}

func _init(g) -> void:
	game = g

func on() -> bool:
	return game.rules.now == game.rules.BALL

# Is the egg golden yet?
func golden() -> bool:
	return game.fight_ticks >= game.limit - RUSH

## Runs at the start of the round, after the fighters exist.
func setup() -> void:
	goals = [0, 0]
	down = [0, 0]
	flash = 0
	minds = [{clock = 0, hold = 0, tap = 0}, {clock = 0, hold = 0, tap = 0}]
	for r in game.rocks: r.breaks = 999999     # the pitch stays in one piece
	_serve()

# A fresh egg drops in the middle.
func _serve() -> void:
	p = Vector2(320, 30)
	v = Vector2(game.rng.randf_range(-0.8, 0.8), 0.0)
	wait = 0

## Called every tick of a fight.
func tick() -> void:
	for f: Fighter in game.fighters:
		if f.state != "dead": continue
		down[f.id] += 1
		if down[f.id] >= BACK: _return(f)
	flash = maxi(0, flash - 1)
	if game.fight_ticks == game.limit - RUSH: Sfx.play("grow", 1.7)
	if wait > 0:
		wait -= 1
		if wait == 0:
			for f: Fighter in game.fighters: if f.state != "dead": _place(f, game.floor_at(HOME[f.id]))
			_serve()
	else: _roll()
	if game.fight_ticks >= game.limit and game.finishing == 0: _landed()

func _roll() -> void:
	v.y = minf(v.y + 0.25, 8.0)
	# Dinos push the ball along as they walk into it.
	var pushing := 0
	for f: Fighter in game.fighters:
		if f.state == "dead" or not f.hurtbox().grow(R * 0.6).has_point(p): continue
		var dir := signf(p.x - f.position.x) if p.x != f.position.x else float(f.face)
		v.x = move_toward(v.x, dir * maxf(1.8, absf(f.vel.x) + 0.8), 0.7)
		pushing += 1
	if pushing > 1 and v.y > -2.0: v.y = -7.0     # squeezed between two dinos, it pops out
	p += v
	turn += v.x / R
	var ground: float = game.floor_at(p.x)
	if p.y > ground - R and v.y > 0.0:
		p.y = ground - R
		if ground > game.ROCK_Y:     # the pit spits it back toward the middle
			v.y = -7.5
			v.x += 0.8 * signf(320.0 - p.x)
			game.splash(p.x, 8)
			Sfx.play("splat", 1.3)
		else:
			if v.y > 2.5: Sfx.play("jump", 0.6)
			v.y = -v.y * 0.62 if v.y > 1.5 else 0.0
			v.x *= 0.985
	if p.y < R + 8.0 and v.y < 0.0: v.y = absf(v.y) * 0.5
	v.x = clampf(v.x, -10.0, 10.0)
	# The two ends: in the goal, or off the wall above it.
	if p.x > R and p.x < 640.0 - R: return
	if p.y > game.ROCK_Y - MOUTH: _goal(0 if p.x > 320.0 else 1)
	else:
		p.x = clampf(p.x, R, 640.0 - R)
		v.x = -v.x * 0.7
		Sfx.play("jump", 0.5)

func _goal(side: int) -> void:
	goals[side] = mini(goals[side] + (2 if golden() else 1), GOALS)
	wait = PAUSE
	flash = PAUSE
	game.shake = 12.0
	game.say(game.fighters[side], "Double goal!" if golden() else "Goal!")
	for i in 30: game._fx(p, Vector2(randf_range(0.5, 6.0) * (1.0 if side else -1.0), randf_range(-6.0, 1.0)), [game.TEAM[side], game.CREAM, game.HOT][i % 3], 4)
	Sfx.play("grow", 1.2)
	if goals[side] < GOALS: return
	game.winner = side
	game.reason = "%d goals to %d" % [goals[side], goals[1 - side]]
	game.finishing = game.FINISH_TICKS
	game.replay.mark()

# Time is up: most goals wins. Level on goals, the heavier dino takes it.
func _landed() -> void:
	var a: int = goals[0]
	var b: int = goals[1]
	game.reason = "%d goals to %d" % [maxi(a, b), mini(a, b)]
	if a == b:
		a = game.fighters[0].bones
		b = game.fighters[1].bones
		game.reason = "Level on goals. Heavier dino wins" if a != b else "Level on everything"
	game.winner = -1 if a == b else (0 if a > b else 1)
	Sfx.music(false)
	Sfx.play("impact")
	game.shake = 26.0
	game.set_mode("impact")

func _place(f: Fighter, y: float) -> void:
	f.vel = Vector2.ZERO
	f.sink = 0.0
	f.position = Vector2(HOME[f.id], y)
	f.go("free")

# A beaten dino drops back in at its own end.
func _return(f: Fighter) -> void:
	down[f.id] = 0
	f.lost_by = ""
	f.bones = Tuning.START_BONES
	f.size = 0
	f.crack = 0.0
	_place(f, 60.0)
	f.on_ground = false
	f.safe = 90
	game.say(f, "Back in!")

## Fighter f attacked the space in box. True if that was a kick.
func bite(f: Fighter, box: Rect2, crack: int) -> bool:
	if not on() or wait > 0: return false
	# Dinos always face their rival, so a ball behind one still counts.
	var both := box.merge(Rect2(f.position.x * 2.0 - box.end.x, box.position.y, box.size.x, box.size.y))
	if not both.grow(R * 0.7).has_point(p): return false
	var dir := signf(p.x - f.position.x) if absf(p.x - f.position.x) > 4.0 else (1.0 if f.id == 0 else -1.0)
	var hard := crack >= 60
	v = Vector2(dir * (6.6 if hard else 4.4), -6.0 if hard else -4.2) * (1.0 + 0.08 * f.size)
	game.hitstop = 5 if hard else 2
	game.burst(p, int(dir), 8 if hard else 4)
	Sfx.play("heavy" if hard else "bite", 1.2)
	return true

# ---------------------------------------------------------------- the computer

## The buttons for a computer player: get behind the ball, then hit it.
func think(f: Fighter) -> int:
	var cpu: Cpu = game.cpus[f.id]
	var usual := cpu.think(f, f.foe, game)
	if wait > 0 or f.stuck() or (f.in_tar() and f.sink > 0.3): return usual
	var mind: Dictionary = minds[f.id]
	mind.tap = 0
	mind.clock -= 1
	if mind.clock <= 0:
		mind.clock = RETHINK[cpu.level] + randi() % 5
		_decide(f, mind, cpu.level)
	return usual if mind.hold < 0 else mind.hold | mind.tap

func _decide(f: Fighter, mind: Dictionary, level: int) -> void:
	var aim := 1.0 if f.id == 0 else -1.0     # which way it is shooting
	var at := p + v * 8.0                      # roughly where the ball will be
	var gap := at.x - f.position.x
	var behind := gap * aim > -6.0
	var close := absf(p.x - f.position.x) < 34.0 * f.px() and p.y > f.position.y - 34.0 * f.px()
	var dist := absf(f.foe.position.x - f.position.x)
	mind.hold = 0
	# Sometimes the rival is the better target.
	if dist < 80.0 and absf(gap) > dist and f.foe.state != "dead" and randf() < 0.6:
		mind.hold = -1
		return
	if behind and close:
		if randf() < AIM[level]: mind.tap = Pad.HEAVY if randf() < 0.35 else Pad.LIGHT
		mind.hold = Pad.RIGHT if aim > 0 else Pad.LEFT
		return
	# Run to the ball, or round to the far side of it.
	var goal_x := clampf(at.x - aim * (20.0 if behind else 60.0), 30.0, 610.0)
	var go := goal_x - f.position.x
	if absf(go) < 8.0: return
	mind.hold = Pad.RIGHT if go > 0 else Pad.LEFT
	var ahead := f.position.x + (30.0 if go > 0 else -30.0)
	if f.on_ground and (game.rock_under(ahead) < 0 or (not behind and close)): mind.tap = Pad.JUMP

# ---------------------------------------------------------------- drawing

func paint(c: CanvasItem) -> void:
	# A goal at each end, in the color of the dino that guards it.
	for i in 2:
		var x := 0.0 if i == 0 else 640.0
		var s := 1.0 if i == 0 else -1.0
		var top: float = game.ROCK_Y - MOUTH
		var col: Color = game.TEAM[i]
		if flash > 0 and int(flash / 5.0) % 2 and (p.x > 320.0) == (i == 1): col = game.HOT
		for k in 6: c.draw_rect(Rect2(x + s * (3 + k * 4) - 1, top, 2, MOUTH), Color(col, 0.3))
		for k in 5: c.draw_rect(Rect2(minf(x, x + s * 24), top + 6 + k * 12, 24, 2), Color(col, 0.3))
		c.draw_rect(Rect2(minf(x, x + s * 28), top - 4, 28, 6), game.DARK)
		c.draw_rect(Rect2(minf(x, x + s * 26), top - 2, 26, 3), col)
	var gold := golden()
	var left: int = game.fight_ticks - (game.limit - RUSH)
	if left >= 0 and left < 150:
		c.draw_rect(Rect2(124, 86, 392, 21), Color(0.11, 0.06, 0.15, 0.85))
		game._text(c, "Golden egg! Goals count double", Vector2(320, 101), 16, game.HOT, 1)
	if wait > 0 and wait < PAUSE - 6: return
	# The egg: rows of a pixel circle, with spots that roll.
	var at := p.round()
	for k in range(-9, 9):
		var w := roundf(sqrt(maxf(0.0, R * R - pow(k * 2 + 1, 2))) / 2) * 2
		c.draw_rect(Rect2(at.x - w - 2, at.y + k * 2, w * 2 + 4, 2), game.DARK)
		c.draw_rect(Rect2(at.x - w, at.y + k * 2, w * 2, 2), Color("ffc93c") if gold else Color("fff0cf"))
		c.draw_rect(Rect2(at.x + w - 6, at.y + k * 2, 6, 2), Color("d98a1f") if gold else Color("e0b98a"))
	for k in 5:
		var q := (at + Vector2.from_angle(turn + k * TAU / 5.0) * 10.0).round()
		c.draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)), Color("fff6dc") if gold else Color("ae2334"))
	c.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color("fff6dc") if gold else Color("ae2334"))
	# An arrow when it is above the top of the screen's score display.
	if p.y < 20.0: c.draw_rect(Rect2(at.x - 3, 4, 6, 6), game.HOT)
