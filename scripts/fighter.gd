class_name Fighter
extends Node2D
## One dino. step() runs once per tick with that tick's input bits.

# Which frames of the sprite sheet belong to each animation: [first frame, how many].
const FRAMES := {
	"idle": [0, 2], "walk": [2, 6], "run": [8, 6], "bite": [14, 10], "roar": [24, 6], "jump": [30, 1],
	"falling": [31, 1], "ready": [32, 2], "pounce": [34, 1], "land": [35, 1], "latched": [36, 1], "hit": [37, 1], "dead": [38, 6],
}
const BODY := Color("fff6e0")

# Who this dino is: the game it belongs to, its side, species and opponent.
var game
var id := 0
var dino := 0                 # index into Tuning.DINOS
var foe: Fighter
var tex: Texture2D
# Movement and body: speed, direction, bones, size, and how cracked and sunk it is.
var vel := Vector2.ZERO
var face := 1
var bones := 3
var size := 0                 # 0, 1, 2
var giant := false             # the ladder boss is always drawn huge
var friend := false            # story finale: stands with you, can't be hurt
var crack := 0.0              # at 100 a bone pops off
var sink := 0.0               # 0 = standing on top, 1 = gone
# What it is doing now and for how long. "state" is the key to everything below.
var state := "free"           # free light heavy ready pounce dive roar throw dodge stun land dead
var t := 0                    # ticks in this state
var stun_for := 0
var safe := 0                 # ticks of invulnerability
var dodge_wait := 0
var walk_ticks := 0
# Timers and counters for escaping tar, combos, button presses, flashing and flying.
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
var flaps := 0                # pterodactyl: flaps used since leaving the ground
var held := 0                 # this tick's buttons
var wave_x := 0.0             # where the Spinosaurus's wave, or the Parasaurolophus's honk, has got to
var wave_y := 0.0
var heard := []                # who this honk has already shoved
var frame := 0
var anim_clock := 0.0

# Sets up a new dino at the start of a round.
func setup(g, i: int, x: float) -> void:
	game = g
	id = i
	tex = load("res://art/%s%d.png" % [kind().art, i % 2 + 1])
	bones = Tuning.START_BONES
	face = 1 if i == 0 else -1
	position = Vector2(x, game.floor_at(x))

# The stat sheet for this species (from tuning.gd).
func kind() -> Dictionary:
	return Tuning.DINOS[dino] if mods.is_empty() else mods

# This dino's own copy of the stat sheet, once a survival mutation or match rule has changed it.
var mods := {}
var spill := 0                # extra bones that fall out every time one is knocked loose

# Multiplies one stat, for this dino and this round only.
func tweak(stat: String, times: float) -> void:
	if mods.is_empty(): mods = Tuning.DINOS[dino].duplicate()
	mods[stat] = float(mods.get(stat, 1.0)) * times

# Everyone this dino can hit. It is more than one for the giant in a pack hunt, and in a brawl.
func rivals() -> Array:
	if game.brawl.on(): return game.fighters.filter(func(f: Fighter): return f != self)
	return game.hunt.hunters() if game.hunt.active and id == 1 else [foe]

# How many screen pixels one art pixel takes. Bigger dinos are drawn bigger.
func px() -> int:
	return 4 if giant else size + 2

# The rectangle where this dino can be hit. It is lower while crouching or dodging.
func hurtbox() -> Rect2:
	var s := px()
	var low := state == "ready" or state == "dodge"
	var h: float = (14 if low else kind().tall) * s
	var back: int = kind().back
	# "front" reaches toward the nose and "back" toward the tail. They swap sides when facing left
	# (except the Raptor, which gets an even box facing left).
	var front: int = kind().front if face > 0 or dino > 0 else kind().back
	var left: int = back if face > 0 or dino == 0 else front
	return Rect2(position.x - left * s, position.y + sink * 26 * s - h, (back + front) * s, h)

# True when standing in the pit rather than on a platform.
func in_tar() -> bool:
	return on_ground and (game.rock_under(position.x) < 0 or game.flooded())

## Too deep for a normal jump.
func stuck() -> bool:
	return state != "dead" and in_tar() and sink >= Tuning.ESCAPE.from

# How many jump presses it takes to burst out of the tar.
func mash_needed() -> int:
	var heavy := maxi(0, bones - 3) if dino == Tuning.PTERO else 0
	return (Tuning.ESCAPE.presses if bones > 1 else Tuning.ESCAPE.last) + heavy

# Hit strength: bigger and deeper in the tar both hit harder.
func power() -> float:
	return (1.0 + 0.12 * size) * (1.0 + Tuning.SINK_HIT_BONUS * sink) * float(kind().get("power", 1.0))

# Changes what the dino is doing and restarts that action's timer.
func go(s: String) -> void:
	state = s
	t = 0
	hit_done = false

# True if this button was pressed recently. Presses are remembered for a few ticks.
func pressed(b: int) -> bool:
	if buffer.get(b, 0) > 0:
		buffer[b] = 0
		return true
	return false

# Called once every tick with the buttons held. This is the dino's "brain stem".
func step(bits: int) -> void:
	# Note new presses.
	for b in [Pad.JUMP, Pad.DODGE, Pad.LIGHT, Pad.HEAVY, Pad.POUNCE, Pad.ROAR, Pad.THROW]:
		if bits & b and not prev & b:
			buffer[b] = 8
		elif buffer.get(b, 0) > 0:
			buffer[b] -= 1
	prev = bits
	held = bits
	# Count every timer down.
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
	# Which way is being steered: -1 left, 0 none, 1 right.
	var dir := (1 if bits & Pad.RIGHT else 0) - (1 if bits & Pad.LEFT else 0)
	# Run the code for the current action.
	match state:
		"free": _free(dir)
		"light": _swing(Tuning.LIGHT, dir)
		"heavy": _swing(Tuning.HEAVY, dir)
		# "ready" is the wind-up. When it ends, each species does its own special move.
		"ready":
			vel.x *= 0.7
			if dino == 1 and t >= Tuning.CHARGE.start:
				go("charge")
				Sfx.play("roar", 1.5)
			elif dino == 2 and t >= Tuning.STOMP.start:
				go("stomp")
			elif dino == 3 and t >= Tuning.SWING.start:
				go("swing")
			elif dino == Tuning.SPINO and t >= Tuning.WAVE.start:
				go("wave")
			elif dino == Tuning.PARA and t >= Tuning.HONK.start:
				go("honk")
			elif (dino == 0 or dino == Tuning.PTERO) and t >= Tuning.POUNCE.start:
				go("pounce")
				var hop: Dictionary = Tuning.SWOOP if dino == Tuning.PTERO else Tuning.POUNCE
				_leave_ground(hop.vy)
				vel.x = hop.vx * face
				Sfx.play("jump", 0.8)
		"charge": _charge()
		"stomp": _stomp()
		"swing": _tail_swing()
		"wave": _wave()
		"honk": _honk()
		# Raptor or Ptero in mid-leap.
		"pounce":
			if not hit_done and _touch(Tuning.POUNCE, 20, 26):
				vel = Vector2(-2.0 * face, -4.0)
		# Attack from the air.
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
		# Roar pulls bones closer.
		"roar":
			vel.x *= 0.7
			if t == Tuning.ROAR.from:
				Sfx.play("roar", 1.15 - 0.15 * size)
				game.shake = 5.0
			if t >= Tuning.ROAR.from and t < Tuning.ROAR.to:
				game.pull_bones(self, Tuning.ROAR.radius)
			if t >= Tuning.ROAR.time: go("free")
		# Throwing a bone.
		"throw":
			vel.x *= 0.7
			if t == Tuning.THROW.start: _throw_bone()
			if t >= Tuning.THROW.time: go("free")
		# Hopping back.
		"dodge":
			vel.x = -face * Tuning.DODGE.speed * (1.0 - float(t) / Tuning.DODGE.time) * (1.0 - 0.4 * sink)
			if t >= Tuning.DODGE.time: go("free")
		# Knocked back, or recovering after a landing.
		"stun":
			vel.x *= 0.97 if game.arena().grip < 0.3 and not in_tar() else 0.92
			if t >= stun_for and on_ground: go("free")
		"land":
			vel.x *= 0.75
			if t >= stun_for: go("free")
		"dead":
			vel.x *= 0.9
	# After the action: move, sink, and pick the animation frame.
	_move()
	_sinking(dir)
	_animate(dir)

# Standing or in the air with full control: walk, run, jump and start attacks.
func _free(dir: int) -> void:
	# On the ground. First turn to face the opponent.
	if on_ground:
		if foe.state != "dead":
			var d := foe.position.x - position.x
			if absf(d) > 6: face = 1 if d > 0 else -1
		# Holding forward for a moment turns a walk into a run. Tar slows you down.
		walk_ticks = walk_ticks + 1 if dir != 0 else 0
		var sp: float = Tuning.SPEED[size] * kind().speed
		if walk_ticks > 16 and dir == face: sp *= Tuning.RUN_BONUS
		if in_tar(): sp *= lerpf(0.78 - 0.45 * sink, 1.0, 0.75 * float(kind().get("swim", 0.0)))
		vel.x = move_toward(vel.x, dir * sp, 0.55 if in_tar() else float(game.arena().grip))
		# One button, one action.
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
	# In the air: a little steering, a dive attack, or a flap for the Ptero.
	else:
		vel.x = move_toward(vel.x, dir * Tuning.SPEED[size] * 1.15, 0.22)
		if pressed(Pad.LIGHT) or pressed(Pad.HEAVY) or pressed(Pad.POUNCE):
			go("dive")
		elif dino == Tuning.PTERO and pressed(Pad.JUMP):
			_flap()

# How heavy the dino is for flying purposes.
## 0 is light, 3 is stuffed full.
func weight() -> int:
	return 3 if bones >= 8 else (2 if bones >= 6 else (1 if bones >= 4 else 0))

# Flaps remaining before it has to land.
func flaps_left() -> int:
	return maxi(0, Tuning.FLIGHT.flaps[weight()] - flaps)

# One wing beat, if it is not too heavy.
func _flap() -> void:
	if flaps_left() == 0:
		game.say(self, "Too heavy!")
		return
	flaps += 1
	vel.y = -Tuning.FLIGHT.lift[weight()]
	Sfx.play("swing", 0.6 + 0.1 * weight())

# Spends one of your own bones as a projectile.
func _throw_bone() -> void:
	bones -= 1
	_resize()
	var s := px()
	var from := position + Vector2(26 * s * face, (-19 + sink * 26) * s)
	game.throw_bone(from, Vector2(Tuning.THROW.vx * face, Tuning.THROW.vy), self)
	Sfx.play("swing", 0.85)

# Starts a jump. Jumping out of tar is weaker but pulls you partly free.
func _leave_ground(vy: float) -> void:
	# Tar holds you back, but every jump drags you part of the way out.
	vel.y = vy * (1.0 - 0.5 * sink)
	if sink > 0.02:
		game.splash(position.x, 8)
		Sfx.play("splat", 1.1)
	sink = maxf(0.0, sink - Tuning.JUMP_PULL_OUT)
	on_ground = false

# One press while stuck. Enough presses in time breaks free, costing a bone.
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

# T. rex special move.
## Slams a foot down and shakes the ground both ways, so jump over it.
func _stomp() -> void:
	vel.x *= 0.5
	if t == 1:
		game.shake = maxf(game.shake, 7.0)
		game.splash(position.x, 14)
		Sfx.play("heavy", 0.7)
		var reach: float = Tuning.STOMP.reach * (1.0 + 0.2 * size)
		for r: Fighter in rivals():
			var gap := r.position.x - position.x
			if r.on_ground and r.safe == 0 and r.state != "dead" and absf(gap) <= reach:
				r.take_hit(Tuning.STOMP, 1 if gap >= 0 else -1, power())
	if t >= Tuning.STOMP.time: go("free")

# Spinosaurus special move.
## Slaps the ground and sends a wave rolling ahead. In the tar it also drags its victim down.
func _wave() -> void:
	vel.x *= 0.5
	if t == 1:
		wave_x = position.x + face * 34.0 * px()
		wave_y = game.floor_at(wave_x)
		game.shake = maxf(game.shake, 4.0)
		Sfx.play("splat", 0.7)
	if not hit_done:
		wave_x += face * Tuning.WAVE.speed
		# It pours off the end of a platform, but breaks against the side of one.
		var ground: float = game.floor_at(clampf(wave_x, 24.0, 616.0))
		if ground > wave_y: wave_y = minf(ground, wave_y + 6.0)
		if ground < wave_y - 4.0 or wave_x < 0.0 or wave_x > 640.0:
			hit_done = true
			game.splash(wave_x, 8)
			return
		for r: Fighter in rivals():
			if r.safe == 0 and r.state != "dead" and absf(r.position.x - wave_x) < Tuning.WAVE.wide + 8.0 * r.px() and absf(r.position.y - wave_y) < Tuning.WAVE.tall:
				hit_done = true
				if r.in_tar(): r.sink = minf(1.0, r.sink + Tuning.WAVE.sink)
				r.take_hit(Tuning.WAVE, face, power())
				game.splash(wave_x, 14)
	if t >= Tuning.WAVE.time: go("free")

# A curl of tar, or of dust when it runs along a platform.
func _draw_wave() -> void:
	var tar: bool = game.rock_under(wave_x) < 0
	var dark := Color("120a1c") if tar else Color("5c4a3d")
	var lit := Color("5a3f7a") if tar else Color("c9b28c")
	for k in 9:
		var tall: float = [6, 12, 20, 27, 32, 34, 28, 16, 6][k] * minf(1.0, t / 5.0)
		tall = roundf((tall + sin(t * 0.7 + k) * 2.0) / 2.0) * 2.0
		var at := Vector2(roundf(wave_x - position.x) + (k - 5) * 5 * face, wave_y - position.y)
		draw_rect(Rect2(at.x - 2, at.y - tall, 5, tall), dark)
		draw_rect(Rect2(at.x - 2, at.y - tall, 5, 4), lit)
	draw_rect(Rect2(roundf(wave_x - position.x) + (6 if face > 0 else -16), wave_y - position.y - 34, 10, 5), lit)

# Parasaurolophus special move.
## A blast from the crest that rolls ahead and shoves everyone it reaches, once each.
func _honk() -> void:
	vel.x *= 0.5
	if t == 1:
		wave_x = position.x + face * 20.0 * px()
		heard.clear()
		game.shake = maxf(game.shake, 5.0)
		Sfx.play("honk", 1.12 - 0.12 * size)
	if t <= Tuning.HONK.run:
		wave_x += face * Tuning.HONK.speed
		for r: Fighter in rivals():
			if r in heard or r.safe > 0 or r.state == "dead": continue
			if absf(r.position.x - wave_x) < Tuning.HONK.wide + 8.0 * r.px() and absf(r.position.y - position.y) < Tuning.HONK.tall:
				heard.append(r)
				hit_done = true
				r.take_hit(Tuning.HONK, face, power())
		game.blow_back(self)
	if t >= Tuning.HONK.time: go("free")

# Three curved bars of sound, one behind the other, fading as they go.
func _draw_honk() -> void:
	var fade := minf(1.0, 1.6 - 1.4 * t / Tuning.HONK.run)
	var gap := 5 + px()
	for k in 3:
		var tall := 6 - k
		for j in range(-tall, tall + 1):
			var at := Vector2(wave_x - position.x - face * (k * 14 + j * j * 0.7), -20.0 * px() + j * gap)
			draw_rect(Rect2((at / 2.0).round() * 2.0 - Vector2(4, gap / 2.0 + 1), Vector2(8 - k * 2, gap + 1)), Color(1.0, 0.95 - k * 0.12, 0.7 - k * 0.12, fade))

# Ankylosaurus special move.
## The club comes over the top and lands on whoever is close, in front or behind.
func _tail_swing() -> void:
	vel.x *= 0.5
	if t == 4:
		game.shake = maxf(game.shake, 6.0)
		game.splash(position.x + face * 40.0 * px(), 8)
		Sfx.play("heavy", 0.8)
	if t >= 4 and t < 10 and not hit_done:
		for r: Fighter in rivals():
			var gap := r.position.x - position.x
			var close := absf(gap) <= Tuning.SWING.reach * px() and r.position.y > position.y - 60.0 * px()
			if close and r.safe == 0 and r.state != "dead":
				hit_done = true
				r.take_hit(Tuning.SWING, 1 if gap >= 0 else -1, power())
	if t >= (Tuning.SWING.time if hit_done else Tuning.SWING.miss): go("free")

# Triceratops special move.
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

# The bite and heavy attacks: step forward, hit during a short window, then recover.
func _swing(a: Dictionary, dir: int) -> void:
	vel.x = move_toward(vel.x, dir * 0.8, 0.3)
	if t == a.start:
		vel.x = face * (2.4 if a.crack < 90 else 4.4) * (1.0 - 0.6 * sink)
		Sfx.play("swing", 1.2 if a.crack < 90 else 0.7)
	if t >= a.start and t < a.start + a.active and not hit_done:
		_touch(a, a.reach, 26)
	if t >= a.start + a.active + a.recover * float(kind().get("quick", 1.0)): go("free")

## Hits the other dino if it's inside a box reaching forward from this one.
func _touch(a: Dictionary, reach: int, tall: int) -> bool:
	var s := px()
	var y := position.y + sink * 26 * s
	var box := Rect2(position.x if face > 0 else position.x - reach * s, y - tall * s, reach * s, tall * s + 6)
	# An egg or a rival's baby in the way takes the bite as well.
	var snack: bool = game.nest.bite(self, box, a.crack) or game.ball.bite(self, box, a.crack) or game.monster.bite(self, box)
	for r: Fighter in rivals():
		if r.safe > 0 or r.state == "dead" or not box.intersects(r.hurtbox()): continue
		hit_done = true
		foe = r
		r.take_hit(a, face, power())
		return true
	hit_done = snack
	return false

# Being hit: add crack damage, get knocked back, freeze and shake the screen.
func take_hit(a: Dictionary, dir: int, p: float) -> void:
	if friend: return
	if game.story.active and id == 1 and a in [Tuning.WAVE, Tuning.POUNCE, Tuning.HONK]: game.story.special()
	combo += 1
	combo_clock = 50
	if combo >= 2: game.say(self, "%d hits!" % combo)
	if not game.brawl.on():     # in a brawl anyone could have done it
		game.hits[1 - id] += 1
		game.best_combo[1 - id] = maxi(game.best_combo[1 - id], combo)
	game.touched[id] = true
	if game.fuse.on() and not a.has("sky"): game.fuse.passed(self)
	crack += a.crack * p * kind().armor
	if game.training.on(): game.training.hit(a.crack * p * kind().armor)
	flash = 5
	go("stun")
	stun_for = a.stun
	vel = Vector2(dir * a.push * (1.2 - 0.18 * size) * (1.0 - 0.5 * sink), -1.6 if a.crack < 60 else -3.4)
	if game.hunt.active and id == 1:     # a giant shrugs hits off
		stun_for = int(stun_for * 0.5)
		vel *= 0.4
	if game.rules.now == game.rules.BUMPER and sink < 0.35: vel = Vector2(vel.x * 1.9, vel.y - 1.6)
	if sink < 0.35: on_ground = false
	else: vel.y = 0.0
	game.hitstop = 4 if a.crack < 60 else 8
	game.shake = maxf(game.shake, 2.5 if a.crack < 60 else 6.0)
	game.burst(position + Vector2(0, -14 * px() + sink * 26 * px()), dir, 5 if a.crack < 60 else 11)
	Sfx.play("bite" if a.crack < 60 else "heavy", randf_range(0.92, 1.08) + 0.12 * (combo - 1))   # combos climb in pitch
	if game.survival.active and id == 0 and not a.has("sky"): game.survival.pricked(foe)
	# A full crack bar knocks bones loose.
	if crack >= 100.0:
		crack = 0.0
		lose_bone(dir, (2 if size == 2 and a.crack >= 90 else 1) + (spill if bones > 2 else 0), game.rules.now == game.rules.THIEF and not a.has("sky") and foe.state != "dead")
	# Four quick hits in a row pushes you away, so nobody can be hit forever.
	elif combo >= 4:
		combo = 0
		safe = 36
		vel = Vector2(dir * 6.0, -3.0)

# Drops bones onto the ground. With none left, the dino dies.
# In a thief fight they go straight to whoever knocked them out.
func lose_bone(dir: int, count: int, stolen := false) -> void:
	if stolen: game.say(foe, "Stolen!")
	for i in mini(count, bones):
		bones -= 1
		if stolen: foe.gain_bone()
		else: game.drop_bone(position + Vector2(0, -16 * px()), Vector2(dir * game.rng.randf_range(1.0, 3.6), game.rng.randf_range(-6.4, -4.6)), id)
	Sfx.play("pop")
	safe = 34
	combo = 0
	_resize()
	if bones <= 0: die("bones")

# Eat one bone.
func gain_bone() -> void:
	bones += 1
	Sfx.play("pickup", 1.0 + 0.03 * bones)
	_resize()

# Works out the size from the number of bones and celebrates if it grew.
func _resize() -> void:
	var was := size
	size = 0
	for i in 3:
		if bones >= Tuning.SIZE_AT[i]: size = i
	if (game.hunt.active and id != 1) or game.brawl.on(): size = mini(size, 1)     # there is no room for more huge ones
	if size > was:
		grow_flash = 40
		Sfx.play("grow")
		game.say(self, Tuning.SIZE_NAME[size] + "!")

# Marks the dino as dead. "how" is "bones" or "tar".
func die(how: String) -> void:
	if state == "dead" or (game.survival.active and id == 0 and game.survival.rescue(self)): return
	lost_by = how
	go("dead")

# Moves the dino: gravity, walls, pushing the other dino and landing.
func _move() -> void:
	if not on_ground:
		vel.y += Tuning.GRAVITY * (0.45 if game.event_on(game.MOON) else 1.0)
		# The Ptero glides while jump is held and cannot fly off the top of the screen.
		if dino == Tuning.PTERO:
			if state == "free" and held & Pad.JUMP: vel.y = minf(vel.y, Tuning.FLIGHT.fall[weight()])     # glide
			if position.y < Tuning.FLIGHT.ceiling: vel.y = maxf(vel.y, 0.0)
	var nx := clampf(position.x + vel.x, 24.0, 616.0)
	# In a bumper fight you bounce off the sides of the screen.
	if game.rules.now == game.rules.BUMPER and state == "stun" and nx != position.x + vel.x:
		vel.x *= -0.8
		game.shake = maxf(game.shake, 3.0)
		Sfx.play("heavy", 1.5)
	# Rock edges are walls from below. (The last line of this block adds zero, so it does nothing.)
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
	# Walk off an edge to fall, or land if falling onto something.
	if on_ground:
		if ground > position.y + 1: on_ground = false
		else: position.y = ground
	else:
		position.y += vel.y
		if vel.y >= 0 and position.y >= ground:
			position.y = ground
			on_ground = true
			# A heavy landing on a platform kicks up dust.
			if vel.y > 5.0 and not in_tar(): game.dust(position, size)
			vel.y = 0
			if in_tar():
				game.splash(position.x, 12)
				Sfx.play("splat", 1.0 - 0.12 * size)
				sink = minf(1.0, sink + 0.03 + 0.03 * size)
			if state == "pounce":
				var clean := hit_done
				go("land")
				stun_for = int((Tuning.POUNCE.hit if clean else Tuning.POUNCE.miss) * float(kind().get("quick", 1.0)))
			elif state == "dive":
				go("land")
				stun_for = Tuning.DIVE.land

# Sinks a dino standing in the pit. Standing on a platform lets it climb back out.
func _sinking(dir: int) -> void:
	if on_ground: flaps = 0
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

# Picks the animation to show for the current action.
func _animate(dir: int) -> void:
	anim_clock += 1
	match state:
		"free":
			if not on_ground: _show("jump" if vel.y < 0 else "falling", 0)
			elif absf(vel.x) > 0.5 and dir != 0:
				if walk_ticks > 16 and dir == face: _show("run", int(anim_clock / 4.0))
				else: _show("walk", int(anim_clock / 5.0) if dir == face else 600 - int(anim_clock / 5.0))
			else: _show("idle", int(anim_clock / 24.0))
		"light":
			_show("bite", 6 if t < 5 else (7 if t < 8 else (8 if t < 13 else 9)))
		"heavy":
			_show("bite", 0 if t < 4 else (4 if t < 13 else (5 if t < 21 else (1 if t < 26 else (2 if t < 34 else 3)))))
		"ready": _show("ready", int(t / 6.0))
		"pounce": _show("latched" if hit_done else "pounce", 0)
		"dive": _show("falling" if t < 5 else "pounce", 0)
		"roar": _show("roar", 0 if t < 6 else (1 if t < 16 else 3 + int((t - 16) / 5.0) % 3))
		"throw": _show("bite", 4 if t < 5 else (5 if t < 10 else 0))
		"dodge": _show("run", 5 - int(t / 3.0) % 6)
		"stun": _show("hit", 0)
		"land": _show("latched" if dino == 1 and stun_for == Tuning.CHARGE.hit and t < 8 else "land", 0)
		"stomp": _show("latched" if t < 12 else "land", 0)
		"charge": _show("run", int(t / 3.0))
		"wave": _show("latched" if t < 5 else "land", 0)
		"honk": _show("roar", 3 + int(t / 5.0) % 3 if t < 30 else 1)
		"swing": _show("pounce" if t < 4 else ("latched" if t < 18 else "land"), 0)
		"dead": _show("dead", mini(5, int(t / 7.0)))
	queue_redraw()

# Chooses one frame from the named animation, looping if needed.
func _show(n: String, i: int) -> void:
	var f: Array = FRAMES[n]
	frame = f[0] + i % int(f[1])

# Draws the dino. It blinks while it cannot be hurt and flashes when hit or growing.
func _draw() -> void:
	if safe > 0 and state != "dodge" and int(safe / 3.0) % 2 == 0 and state != "dead": return
	var s := px()
	var src := Rect2((frame % 8) * 128, int(frame / 8.0) * 66, 128, 66)
	var col := Color.WHITE
	if grow_flash > 0 and int(grow_flash / 4.0) % 2 == 0: col = Color(1.6, 1.4, 0.8)
	if flash > 0: col = Color(3, 3, 3)
	var shift := Vector2(0, roundf(sink * 26 * s))
	if state == "ready": shift.x = (t % 2) * 2 - 1
	if state == "wave" and not hit_done and t > 0: _draw_wave()
	if state == "honk" and t > 0 and t <= Tuning.HONK.run: _draw_honk()
	draw_set_transform(shift, 0, Vector2(face, 1))
	draw_texture_rect_region(tex, Rect2(-62 * s, -65 * s, 128 * s, 66 * s), src, col)
	draw_set_transform(Vector2.ZERO)
