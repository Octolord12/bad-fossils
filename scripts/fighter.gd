class_name Fighter
extends Node2D
## One dino. step() runs once per tick with that tick's input bits.

const FRAMES := {
	"idle": [0, 2], "walk": [2, 6], "run": [8, 6], "bite": [14, 10], "roar": [24, 6], "jump": [30, 1],
	"falling": [31, 1], "ready": [32, 2], "pounce": [34, 1], "land": [35, 1], "latched": [36, 1], "hit": [37, 1], "dead": [38, 6],
}
const BODY := Color("fff6e0")

var game
var id := 0
var dino := 0                 # index into Tuning.DINOS
var foe: Fighter
var tex: Texture2D
var vel := Vector2.ZERO
var face := 1
var bones := 3
var size := 0                 # 0, 1, 2
var giant := false             # the ladder boss is always drawn huge
var friend := false            # story finale: stands with you, can't be hurt
var crack := 0.0              # at 100 a bone pops off
var sink := 0.0               # 0 = standing on top, 1 = gone
var state := "free"           # free light heavy ready pounce dive roar throw dodge stun land dead
var t := 0                    # ticks in this state
var stun_for := 0
var safe := 0                 # ticks of invulnerability
var dodge_wait := 0
var walk_ticks := 0
var mash := 0                 # escape presses so far
var mash_ticks := 0           # time left to press again
var combo := 0
var combo_clock := 0
var on_ground := true
var hit_done := false
var prev := 0
var buffer := {}
var flash := 0
var grow_flash := 0
var lost_by := ""
var frame := 0
var anim_clock := 0.0

func setup(g, i: int, x: float) -> void:
	game = g
	id = i
	tex = load("res://art/%s%d.png" % [kind().art, i + 1])
	bones = Tuning.START_BONES
	face = 1 if i == 0 else -1
	position = Vector2(x, game.floor_at(x))

func kind() -> Dictionary:
	return Tuning.DINOS[dino]

func px() -> int:
	return 4 if giant else size + 2

func hurtbox() -> Rect2:
	var s := px()
	var low := state == "ready" or state == "dodge"
	var h: float = (14 if low else kind().tall) * s
	var back: int = kind().back
	var front: int = kind().front if face > 0 or dino > 0 else kind().back
	var left: int = back if face > 0 or dino == 0 else front
	return Rect2(position.x - left * s, position.y + sink * 26 * s - h, (back + front) * s, h)

func in_tar() -> bool:
	return on_ground and (game.rock_under(position.x) < 0 or game.flooded())

## Too deep for a normal jump.
func stuck() -> bool:
	return state != "dead" and in_tar() and sink >= Tuning.ESCAPE.from

func mash_needed() -> int:
	return Tuning.ESCAPE.presses if bones > 1 else Tuning.ESCAPE.last

func power() -> float:
	return (1.0 + 0.12 * size) * (1.0 + Tuning.SINK_HIT_BONUS * sink) * float(kind().get("power", 1.0))

func go(s: String) -> void:
	state = s
	t = 0
	hit_done = false

func pressed(b: int) -> bool:
	if buffer.get(b, 0) > 0:
		buffer[b] = 0
		return true
	return false

func step(bits: int) -> void:
	for b in [Pad.JUMP, Pad.DODGE, Pad.LIGHT, Pad.HEAVY, Pad.POUNCE, Pad.ROAR, Pad.THROW]:
		if bits & b and not prev & b:
			buffer[b] = 8
		elif buffer.get(b, 0) > 0:
			buffer[b] -= 1
	prev = bits
	t += 1
	safe = maxi(0, safe - 1)
	flash = maxi(0, flash - 1)
	grow_flash = maxi(0, grow_flash - 1)
	dodge_wait = maxi(0, dodge_wait - 1)
	combo_clock = maxi(0, combo_clock - 1)
	if combo_clock == 0:
		combo = 0
	crack = maxf(0.0, crack - 0.05)
	mash_ticks = maxi(0, mash_ticks - 1)
	if mash_ticks == 0 or not stuck(): mash = 0
	var dir := (1 if bits & Pad.RIGHT else 0) - (1 if bits & Pad.LEFT else 0)
	match state:
		"free": _free(dir)
		"light": _swing(Tuning.LIGHT, dir)
		"heavy": _swing(Tuning.HEAVY, dir)
		"ready":
			vel.x *= 0.7
			if dino == 1 and t >= Tuning.CHARGE.start:
				go("charge")
				Sfx.play("roar", 1.5)
			elif dino == 2 and t >= Tuning.STOMP.start:
				go("stomp")
			elif dino == 3 and t >= Tuning.SWING.start:
				go("swing")
			elif dino == 0 and t >= Tuning.POUNCE.start:
				go("pounce")
				_leave_ground(Tuning.POUNCE.vy)
				vel.x = Tuning.POUNCE.vx * face
				Sfx.play("jump", 0.8)
		"charge": _charge()
		"stomp": _stomp()
		"swing": _tail_swing()
		"pounce":
			if not hit_done and _touch(Tuning.POUNCE, 20, 26):
				vel = Vector2(-2.0 * face, -4.0)
		"dive":
			if t == Tuning.DIVE.start:
				vel = Vector2(2.4 * face, 8.5)
			if t < Tuning.DIVE.start:
				vel = Vector2(vel.x * 0.6, minf(vel.y, 0.0) * 0.6)
			elif not hit_done and _touch(Tuning.DIVE, 18, 16):
				if foe.in_tar():
					foe.sink = minf(1.0, foe.sink + Tuning.DIVE.sink)
				vel = Vector2(-1.5 * face, -6.0)
				go("free")
		"roar":
			vel.x *= 0.7
			if t == Tuning.ROAR.from:
				Sfx.play("roar", 1.15 - 0.15 * size)
				game.shake = 5.0
			if t >= Tuning.ROAR.from and t < Tuning.ROAR.to:
				game.pull_bones(self, Tuning.ROAR.radius)
			if t >= Tuning.ROAR.time: go("free")
		"throw":
			vel.x *= 0.7
			if t == Tuning.THROW.start: _throw_bone()
			if t >= Tuning.THROW.time: go("free")
		"dodge":
			vel.x = -face * Tuning.DODGE.speed * (1.0 - float(t) / Tuning.DODGE.time) * (1.0 - 0.4 * sink)
			if t >= Tuning.DODGE.time: go("free")
		"stun":
			vel.x *= 0.97 if game.arena().grip < 0.3 and not in_tar() else 0.92
			if t >= stun_for and on_ground: go("free")
		"land":
			vel.x *= 0.75
			if t >= stun_for: go("free")
		"dead":
			vel.x *= 0.9
	_move()
	_sinking(dir)
	_animate(dir)

func _free(dir: int) -> void:
	if on_ground:
		if foe.state != "dead":
			var d := foe.position.x - position.x
			if absf(d) > 6: face = 1 if d > 0 else -1
		walk_ticks = walk_ticks + 1 if dir != 0 else 0
		var sp: float = Tuning.SPEED[size] * kind().speed
		if walk_ticks > 16 and dir == face: sp *= Tuning.RUN_BONUS
		if in_tar(): sp *= 0.78 - 0.45 * sink
		vel.x = move_toward(vel.x, dir * sp, 0.55 if in_tar() else float(game.arena().grip))
		if pressed(Pad.JUMP):
			if stuck(): _struggle()
			else:
				_leave_ground(-Tuning.JUMP[size] * kind().jump)
				Sfx.play("jump", 1.2 - 0.15 * size)
		elif pressed(Pad.LIGHT): go("light")
		elif pressed(Pad.HEAVY): go("heavy")
		elif pressed(Pad.POUNCE) and not stuck(): go("ready")
		elif pressed(Pad.ROAR): go("roar")
		elif pressed(Pad.THROW):
			if bones > 1: go("throw")
			else:
				game.say(self, "Last bone!")
				Sfx.play("select", 0.6)
		elif dodge_wait == 0 and pressed(Pad.DODGE):
			go("dodge")
			safe = maxi(safe, Tuning.DODGE.safe)
			dodge_wait = Tuning.DODGE.cooldown + Tuning.DODGE.time
			Sfx.play("swing", 1.3)
	else:
		vel.x = move_toward(vel.x, dir * Tuning.SPEED[size] * 1.15, 0.22)
		if pressed(Pad.LIGHT) or pressed(Pad.HEAVY) or pressed(Pad.POUNCE):
			go("dive")

func _throw_bone() -> void:
	bones -= 1
	_resize()
	var s := px()
	var from := position + Vector2(26 * s * face, (-19 + sink * 26) * s)
	game.throw_bone(from, Vector2(Tuning.THROW.vx * face, Tuning.THROW.vy), self)
	Sfx.play("swing", 0.85)

func _leave_ground(vy: float) -> void:
	# Tar holds you back, but every jump drags you part of the way out.
	vel.y = vy * (1.0 - 0.5 * sink)
	if sink > 0.02:
		game.splash(position.x, 8)
		Sfx.play("splat", 1.1)
	sink = maxf(0.0, sink - Tuning.JUMP_PULL_OUT)
	on_ground = false

func _struggle() -> void:
	mash += 1
	mash_ticks = Tuning.ESCAPE.window
	game.splash(position.x, 5)
	Sfx.play("splat", 0.8 + 0.08 * mash)
	if mash < mash_needed(): return
	mash = 0
	if bones > 1: lose_bone(-face, 1)
	sink = 0.0
	safe = Tuning.ESCAPE.safe
	vel.y = -Tuning.JUMP[size] * kind().jump
	on_ground = false
	game.say(self, "Broke free!")
	Sfx.play("jump", 0.8)

## Slams a foot down and shakes the ground both ways, so jump over it.
func _stomp() -> void:
	vel.x *= 0.5
	if t == 1:
		game.shake = maxf(game.shake, 7.0)
		game.splash(position.x, 14)
		Sfx.play("heavy", 0.7)
		var reach: float = Tuning.STOMP.reach * (1.0 + 0.2 * size)
		var gap := foe.position.x - position.x
		if foe.on_ground and foe.safe == 0 and foe.state != "dead" and absf(gap) <= reach:
			foe.take_hit(Tuning.STOMP, 1 if gap >= 0 else -1, power())
	if t >= Tuning.STOMP.time: go("free")

## The club comes over the top and lands on whoever is close, in front or behind.
func _tail_swing() -> void:
	vel.x *= 0.5
	if t == 4:
		game.shake = maxf(game.shake, 6.0)
		game.splash(position.x + face * 40.0 * px(), 8)
		Sfx.play("heavy", 0.8)
	if t >= 4 and t < 10 and not hit_done:
		var gap := foe.position.x - position.x
		var close := absf(gap) <= Tuning.SWING.reach * px() and foe.position.y > position.y - 60.0 * px()
		if close and foe.safe == 0 and foe.state != "dead":
			hit_done = true
			foe.take_hit(Tuning.SWING, 1 if gap >= 0 else -1, power())
	if t >= (Tuning.SWING.time if hit_done else Tuning.SWING.miss): go("free")

## Head down and run. Stops on a hit, at a wall, or when it runs out of breath.
func _charge() -> void:
	vel.x = face * Tuning.CHARGE.speed * (1.0 - 0.6 * sink)
	if t % 6 == 1:
		game.splash(position.x, 3)
	if not hit_done and _touch(Tuning.CHARGE, 40, 22):
		go("land")
		hit_done = true
		stun_for = Tuning.CHARGE.hit
		vel.x = -2.0 * face
	# Digs its feet in at a ledge instead of flinging itself into the tar.
	elif on_ground and game.rock_under(position.x) >= 0 and game.rock_under(position.x + face * 22.0) < 0:
		go("land")
		stun_for = Tuning.CHARGE.miss
		vel.x = 0.0
	elif t >= Tuning.CHARGE.run or (face > 0 and position.x >= 616.0) or (face < 0 and position.x <= 24.0):
		go("land")
		stun_for = Tuning.CHARGE.miss

func _swing(a: Dictionary, dir: int) -> void:
	vel.x = move_toward(vel.x, dir * 0.8, 0.3)
	if t == a.start:
		vel.x = face * (2.4 if a.crack < 90 else 4.4) * (1.0 - 0.6 * sink)
		Sfx.play("swing", 1.2 if a.crack < 90 else 0.7)
	if t >= a.start and t < a.start + a.active and not hit_done:
		_touch(a, a.reach, 26)
	if t >= a.start + a.active + a.recover: go("free")

## Hits the other dino if it's inside a box reaching forward from this one.
func _touch(a: Dictionary, reach: int, tall: int) -> bool:
	var s := px()
	var y := position.y + sink * 26 * s
	var box := Rect2(position.x if face > 0 else position.x - reach * s, y - tall * s, reach * s, tall * s + 6)
	if foe.safe > 0 or foe.state == "dead" or not box.intersects(foe.hurtbox()):
		return false
	hit_done = true
	foe.take_hit(a, face, power())
	return true

func take_hit(a: Dictionary, dir: int, p: float) -> void:
	if friend: return
	combo += 1
	combo_clock = 50
	crack += a.crack * p * kind().armor
	flash = 5
	go("stun")
	stun_for = a.stun
	vel = Vector2(dir * a.push * (1.2 - 0.18 * size) * (1.0 - 0.5 * sink), -1.6 if a.crack < 60 else -3.4)
	if sink < 0.35: on_ground = false
	else: vel.y = 0.0
	game.hitstop = 4 if a.crack < 60 else 8
	game.shake = maxf(game.shake, 2.5 if a.crack < 60 else 6.0)
	game.burst(position + Vector2(0, -14 * px() + sink * 26 * px()), dir, 5 if a.crack < 60 else 11)
	Sfx.play("bite" if a.crack < 60 else "heavy", randf_range(0.92, 1.08))
	if crack >= 100.0:
		crack = 0.0
		lose_bone(dir, 2 if size == 2 and a.crack >= 90 else 1)
	elif combo >= 4:
		combo = 0
		safe = 36
		vel = Vector2(dir * 6.0, -3.0)

func lose_bone(dir: int, count: int) -> void:
	for i in mini(count, bones):
		bones -= 1
		game.drop_bone(position + Vector2(0, -16 * px()), Vector2(dir * game.rng.randf_range(1.0, 3.6), game.rng.randf_range(-6.4, -4.6)), id)
	Sfx.play("pop")
	safe = 34
	combo = 0
	_resize()
	if bones <= 0: die("bones")

func gain_bone() -> void:
	bones += 1
	Sfx.play("pickup", 1.0 + 0.03 * bones)
	_resize()

func _resize() -> void:
	var was := size
	size = 0
	for i in 3:
		if bones >= Tuning.SIZE_AT[i]: size = i
	if size > was:
		grow_flash = 40
		Sfx.play("grow")
		game.say(self, Tuning.SIZE_NAME[size] + "!")

func die(how: String) -> void:
	if state == "dead": return
	lost_by = how
	go("dead")

func _move() -> void:
	if not on_ground:
		vel.y += Tuning.GRAVITY
	var nx := clampf(position.x + vel.x, 24.0, 616.0)
	# Rock edges are walls when you're standing in the tar below them.
	var rock: int = game.rock_under(nx)
	if rock >= 0 and position.y > game.ROCK_Y + 8 and game.rock_under(position.x) < 0:
		nx = position.x
		if not on_ground and vel.y < 0: nx += signf(vel.x) * 0.0
	position.x = nx
	# Two grounded dinos shove each other apart. The bigger one moves less.
	if on_ground and foe.on_ground and state != "dead" and foe.state != "dead" and state != "dodge":
		var gap := position.x - foe.position.x
		var need: float = 11.0 * (px() * kind().width + foe.px() * foe.kind().width)
		if absf(gap) < need:
			var push := (need - absf(gap)) * 0.12 * (1.0 - 0.2 * (size - foe.size))
			var want := clampf(position.x + (push if gap >= 0 else -push), 24.0, 616.0)
			if game.rock_under(want) < 0 or position.y <= game.ROCK_Y + 8: position.x = want
	var ground: float = game.floor_at(position.x)
	if on_ground:
		if ground > position.y + 1: on_ground = false
		else: position.y = ground
	else:
		position.y += vel.y
		if vel.y >= 0 and position.y >= ground:
			position.y = ground
			on_ground = true
			vel.y = 0
			if in_tar():
				game.splash(position.x, 12)
				Sfx.play("splat", 1.0 - 0.12 * size)
				sink = minf(1.0, sink + 0.03 + 0.03 * size)
			if state == "pounce":
				var clean := hit_done
				go("land")
				stun_for = Tuning.POUNCE.hit if clean else Tuning.POUNCE.miss
			elif state == "dive":
				go("land")
				stun_for = Tuning.DIVE.land

func _sinking(dir: int) -> void:
	if in_tar():
		var moving := dir != 0 and state == "free"
		var rate: float = Tuning.SINK_MOVING[size] if moving else Tuning.SINK_IDLE[size]
		if state == "dead": rate = 0.35
		else: rate *= kind().sink * float(game.arena().sink)
		sink = minf(1.0, sink + rate / 60.0)
		if friend: sink = minf(sink, 0.55)
		if sink >= 1.0 and state != "dead": die("tar")
	elif on_ground:
		sink = maxf(0.0, sink - 0.06)

func _animate(dir: int) -> void:
	anim_clock += 1
	match state:
		"free":
			if not on_ground: _show("jump" if vel.y < 0 else "falling", 0)
			elif absf(vel.x) > 0.5 and dir != 0:
				if walk_ticks > 16 and dir == face: _show("run", int(anim_clock / 4))
				else: _show("walk", int(anim_clock / 5) if dir == face else 600 - int(anim_clock / 5))
			else: _show("idle", int(anim_clock / 24))
		"light":
			_show("bite", 6 if t < 5 else (7 if t < 8 else (8 if t < 13 else 9)))
		"heavy":
			_show("bite", 0 if t < 4 else (4 if t < 13 else (5 if t < 21 else (1 if t < 26 else (2 if t < 34 else 3)))))
		"ready": _show("ready", int(t / 6))
		"pounce": _show("latched" if hit_done else "pounce", 0)
		"dive": _show("falling" if t < 5 else "pounce", 0)
		"roar": _show("roar", 0 if t < 6 else (1 if t < 16 else 3 + int((t - 16) / 5) % 3))
		"throw": _show("bite", 4 if t < 5 else (5 if t < 10 else 0))
		"dodge": _show("run", 5 - int(t / 3) % 6)
		"stun": _show("hit", 0)
		"land": _show("latched" if dino == 1 and stun_for == Tuning.CHARGE.hit and t < 8 else "land", 0)
		"stomp": _show("latched" if t < 12 else "land", 0)
		"charge": _show("run", int(t / 3))
		"swing": _show("pounce" if t < 4 else ("latched" if t < 18 else "land"), 0)
		"dead": _show("dead", mini(5, int(t / 7)))
	queue_redraw()

func _show(n: String, i: int) -> void:
	var f: Array = FRAMES[n]
	frame = f[0] + i % int(f[1])

func _draw() -> void:
	if safe > 0 and state != "dodge" and int(safe / 3) % 2 == 0 and state != "dead": return
	var s := px()
	var src := Rect2((frame % 8) * 128, int(frame / 8.0) * 66, 128, 66)
	var col := Color.WHITE
	if grow_flash > 0 and int(grow_flash / 4) % 2 == 0: col = Color(1.6, 1.4, 0.8)
	if flash > 0: col = Color(3, 3, 3)
	var shift := Vector2(0, roundf(sink * 26 * s))
	if state == "ready": shift.x = (t % 2) * 2 - 1
	draw_set_transform(shift, 0, Vector2(face, 1))
	draw_texture_rect_region(tex, Rect2(-62 * s, -65 * s, 128 * s, 66 * s), src, col)
	draw_set_transform(Vector2.ZERO)
