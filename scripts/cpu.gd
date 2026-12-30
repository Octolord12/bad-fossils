class_name Cpu
## The computer opponent. think() returns the same input bits a player would.

const REACT := [26, 14, 7]       # ticks between decisions: easy, normal, hard
const NERVE := [0.32, 0.62, 0.9] # how often it takes a good opening
const MASH_EVERY := [18, 12, 8]  # ticks between escape presses

# What this computer player is doing: its skill level and the buttons it is holding or tapping.
var level := 1
var clock := 0
var hold := 0
var tap := 0
var beat := 0

# Called every tick. "hold" is for buttons kept down, "tap" for one quick press.
func think(me: Fighter, foe: Fighter, game) -> int:
	tap = 0
	# Stuck in tar: press jump over and over.
	if me.stuck():
		# Mashing takes a rhythm, faster than the usual reaction time.
		beat += 1
		hold = 0
		return Pad.JUMP if beat % MASH_EVERY[level] < 3 else 0
	if me.dino == Tuning.PTERO and not me.on_ground and me.state == "free" and me.vel.y > 1.0:
		# Over the pit, fly for the nearest platform: flap, then glide.
		if game.rock_under(me.position.x) < 0:
			var r: float = game.nearest_rock(me.position.x)
			beat += 1
			var steer := 0 if r < 0 else (Pad.RIGHT if r > me.position.x else Pad.LEFT)
			return steer | (Pad.JUMP if beat % 14 < 11 else 0)
	# A stampede: hop just before the next runner arrives. Better players miss less.
	if game.event_on(game.STAMPEDE) and me.on_ground and not me.in_tar():
		for k in 5:
			var d: float = me.position.x - game.herd_x(k)
			if d > 20.0 and d < 50.0 and randf() < NERVE[level] * 0.35: return hold | Pad.JUMP
	# Only rethink every few ticks, so it reacts like a person and not instantly.
	clock -= 1
	if clock <= 0:
		clock = REACT[level] + randi() % 6
		_decide(me, foe, game)
	# On ice, start braking before the slide carries it off the edge.
	if game.arena().grip < 0.3 and me.on_ground and not me.in_tar() and absf(me.vel.x) > 1.0 and game.rock_under(me.position.x + me.vel.x * 14.0) < 0 and not tap & Pad.JUMP:
		return (Pad.LEFT if me.vel.x > 0 else Pad.RIGHT) | tap
	return hold | tap

# The thinking. It goes down a list of priorities and stops at the first that applies.
func _decide(me: Fighter, foe: Fighter, game) -> void:
	# Measure the situation: distance, reach, and whether it takes the chance this time.
	hold = 0
	var gap := foe.position.x - me.position.x
	var dist := absf(gap)
	var reach := 40.0 * me.px() + 14.0 * foe.px()
	var toward := Pad.RIGHT if gap > 0 else Pad.LEFT
	var good: bool = randf() < NERVE[level]
	# In the air: drift toward the foe and dive if it is below.
	if not me.on_ground:
		hold = toward
		if good and dist < 60 and me.position.y < foe.position.y - 40: tap = Pad.LIGHT
		return
	# 1. Don't drown.
	if me.in_tar() and me.sink > [0.62, 0.45, 0.34][level]:
		if game.flooded() and game.rock_under(me.position.x) >= 0:
			tap = Pad.JUMP     # already on a platform, so hop in place
			return
		var r: float = game.nearest_rock(me.position.x)
		hold = toward if r < 0 else (Pad.RIGHT if r > me.position.x else Pad.LEFT)
		tap = Pad.JUMP
		return
	# 2. Get out of the way of a meteor or a slow attack.
	if good and game.meteor_near(me.position.x, 34.0 * me.px()):
		hold = Pad.RIGHT if me.position.x < 320 else Pad.LEFT
		return
	if good and foe.dino == 2 and foe.state == "ready" and dist < 200:
		tap = Pad.JUMP
		return
	if good and foe.dino == 3 and foe.state == "ready" and dist < 90.0 * foe.px() and me.dodge_wait == 0:
		tap = Pad.DODGE     # back out from under the club
		return
	if good and foe.state == "charge" and dist < 180:
		tap = Pad.JUMP
		return
	if good and foe.state == "wave" and not foe.hit_done and absf(me.position.x - foe.wave_x) < 80:
		tap = Pad.JUMP
		return
	if good and dist < reach * 1.2 and foe.state in ["heavy", "ready"] and randf() < 0.7:
		tap = Pad.DODGE
		return
	if good and game.throw_incoming(me) and me.dodge_wait == 0:
		tap = Pad.DODGE
		return
	# 3. Throw a bone if there's one to spare, or to finish the fight.
	var hunted: bool = game.hunt.active and me.id == 1     # a giant neither throws nor eats
	var can_throw: bool = not hunted and me.bones > 1 and dist > reach and dist < 340 and game.thrown.is_empty() and foe.safe == 0
	if good and can_throw and randf() < (0.45 if foe.bones == 1 else (0.13 if me.bones >= foe.bones else 0.05)):
		tap = Pad.THROW
		return
	# 4. Crack an egg before the other dino does.
	var egg: float = game.nest.where()
	if egg >= 0 and not hunted and good and absf(egg - me.position.x) < dist + 40:
		var way := Pad.RIGHT if egg > me.position.x else Pad.LEFT
		hold = way
		if absf(egg - me.position.x) < 30.0 * me.px(): tap = Pad.LIGHT
		elif _blocked(me, way, game): tap = Pad.JUMP
		return
	# 5. Grab loose bones.
	var bone: float = game.nearest_bone(me.position.x)
	if bone >= 0 and not hunted and (absf(bone - me.position.x) < dist + 60 or good):
		if dist > 190 and absf(bone - me.position.x) > 90 and randf() < 0.3:
			tap = Pad.ROAR
			return
		hold = Pad.RIGHT if bone > me.position.x else Pad.LEFT
		if _blocked(me, hold, game): tap = Pad.JUMP
		return
	# 6. Fight.
	if dist < reach:
		if not good:
			hold = [0, toward, Pad.LEFT + Pad.RIGHT - toward][randi() % 3]
			return
		var pick := randf()
		if foe.state in ["stun", "land", "roar"] or foe.sink > 0.5: tap = Pad.HEAVY if pick < 0.45 else Pad.LIGHT
		elif pick < 0.58: tap = Pad.LIGHT
		elif pick < 0.74: tap = Pad.HEAVY
		elif pick < 0.88: tap = Pad.DODGE
		else:
			tap = Pad.JUMP
			hold = toward
	else:
		hold = toward
		if _blocked(me, hold, game): tap = Pad.JUMP
		elif good and dist < reach + (45 if me.dino == 2 else (20 if me.dino == 3 else (90 if me.dino == Tuning.SPINO else 110))) and randf() < 0.3: tap = Pad.POUNCE
		elif good and randf() < 0.07: tap = Pad.JUMP

# Looks one step ahead to see if the ground changes.
## True when a rock edge or a gap is just ahead.
func _blocked(me: Fighter, dir: int, game) -> bool:
	var ahead := me.position.x + (30.0 if dir == Pad.RIGHT else -30.0)
	return game.rock_under(ahead) != game.rock_under(me.position.x)
