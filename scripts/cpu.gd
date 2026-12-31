class_name Cpu
## The computer opponent. think() returns the same input bits a player would.

const REACT := [26, 14, 7, 2]    # ticks between decisions: easy, normal, hard, brutal
const NERVE := [0.32, 0.62, 0.9, 0.98] # how often it takes a good opening
const MASH_EVERY := [18, 12, 8, 6]  # ticks between escape presses

## How a rival likes to fight. You find out in the title of the round.
const PLAIN := 0
const BULLY := 1              # always in your face, and hardly looks at the bones
const HOARDER := 2            # goes for every bone first
const THROWER := 3            # keeps away and throws what it has
const COWARD := 4             # backs off, unless you are stuck or stunned
const MOODS := ["", "A bully. It never backs off", "A hoarder. It wants every bone", "A thrower. Mind the flying bones", "A coward. It bites when you're down"]
var mood := PLAIN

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
	# A twister: hop back through it at the last moment. Better players time it more often.
	if game.twister.loose() and me.on_ground and me.state == "free" and me.dodge_wait == 0:
		var near: float = (me.position.x - game.twister.where()) * game.twister.dir()
		if near > 4.0 and near < 14.0 and randf() < NERVE[level] * 0.4: return hold | Pad.DODGE
	# The Mosasaur: get away from the edge while the fin is circling. Easy ones often don't notice.
	if game.monster.near() and me.on_ground and not me.in_tar() and me.state == "free" and absf(me.position.x - game.monster.x) < 62.0 and randf() < NERVE[level] * 0.6:
		return Pad.RIGHT if me.position.x > game.monster.x else Pad.LEFT
	# Out of the water it is a target. Whatever it ate comes back up.
	if game.monster.open_to(me, reach_of(me)) and me.state == "free" and randf() < NERVE[level] * 0.12: return Pad.LIGHT
	# Only rethink every few ticks, so it reacts like a person and not instantly.
	clock -= 1
	if clock <= 0:
		clock = REACT[level] + randi() % (6 if level < 3 else 3)
		_decide(me, foe, game)
	# On ice, start braking before the slide carries it off the edge.
	if game.arena().grip < 0.3 and me.on_ground and not me.in_tar() and absf(me.vel.x) > 1.0 and game.rock_under(me.position.x + me.vel.x * 14.0) < 0 and not tap & Pad.JUMP:
		return (Pad.LEFT if me.vel.x > 0 else Pad.RIGHT) | tap
	return hold | tap

# How far in front of it a bite lands.
func reach_of(me: Fighter) -> float:
	return Tuning.LIGHT.reach * me.px()

# The thinking. It goes down a list of priorities and stops at the first that applies.
func _decide(me: Fighter, foe: Fighter, game) -> void:
	# Measure the situation: distance, reach, and whether it takes the chance this time.
	hold = 0
	var gap := foe.position.x - me.position.x
	var dist := absf(gap)
	var reach := 40.0 * me.px() + 14.0 * foe.px()
	var toward := Pad.RIGHT if gap > 0 else Pad.LEFT
	var good: bool = randf() < NERVE[level]
	var down: bool = foe.state in ["stun", "land", "roar"] or foe.sink > 0.4
	if mood == COWARD and down: good = true
	# In the air: drift toward the foe and dive if it is below.
	if not me.on_ground:
		hold = toward
		if good and dist < 60 and me.position.y < foe.position.y - 40: tap = Pad.LIGHT
		return
	# 1. Don't drown.
	if me.in_tar() and me.sink > [0.62, 0.45, 0.34, 0.28][level]:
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
	if good and foe.state == "honk" and foe.t < 22 and absf(me.position.x - foe.wave_x) < 60 and me.dodge_wait == 0:
		tap = Pad.DODGE     # let the sound pass through
		return
	if good and dist < reach * 1.2 and foe.state in ["heavy", "ready"] and randf() < 0.7:
		tap = Pad.DODGE
		return
	if good and game.throw_incoming(me) and me.dodge_wait == 0:
		tap = Pad.DODGE
		return
	# In a party hat fight the hat comes first: fetch it, or keep away once it is on.
	if game.hat.on():
		var hat: float = game.hat.loose_x()
		if hat >= 0:
			hold = Pad.RIGHT if hat > me.position.x else Pad.LEFT
			if _blocked(me, hold, game): tap = Pad.JUMP
			return
		if game.hat.who == me.id and good and dist < 150:
			hold = Pad.LEFT + Pad.RIGHT - toward
			if me.position.x < 70 or me.position.x > 570:     # cornered: over the top
				hold = toward
				tap = Pad.JUMP
			elif dist < reach and me.dodge_wait == 0: tap = Pad.DODGE
			elif _blocked(me, hold, game): tap = Pad.JUMP
			return
	# With a hot rock: go for the rival while you have it, and stay clear while they do.
	var hot: bool = game.fuse.on() and game.fuse.who >= 0
	if hot and good:
		if game.fuse.who == me.id:
			hold = toward
			if dist < reach: tap = Pad.LIGHT if randf() < 0.7 else Pad.HEAVY
			elif dist < 170 and randf() < 0.12: tap = Pad.POUNCE
			elif me.bones > 1 and dist < 300 and game.thrown.is_empty() and foe.safe == 0 and randf() < 0.1: tap = Pad.THROW
			elif _blocked(me, hold, game): tap = Pad.JUMP
			return
		if dist < 130 and not down:
			hold = Pad.LEFT + Pad.RIGHT - toward
			if me.position.x < 70 or me.position.x > 570:     # cornered: over the top
				hold = toward
				tap = Pad.JUMP
			elif dist < reach and me.dodge_wait == 0: tap = Pad.DODGE
			elif _blocked(me, hold, game): tap = Pad.JUMP
			return
	# A coward keeps its distance, and so does a thrower with something to throw.
	if (mood == COWARD and not down and dist < reach * 1.3 and randf() < 0.3) or (mood == THROWER and me.bones > 1 and dist < reach * 1.2 and randf() < 0.25):
		hold = Pad.LEFT + Pad.RIGHT - toward
		if me.position.x < 70 or me.position.x > 570:     # cornered: over the top
			hold = toward
			tap = Pad.JUMP
		elif good and dist < reach and me.dodge_wait == 0: tap = Pad.DODGE
		elif _blocked(me, hold, game): tap = Pad.JUMP
		return
	# 3. Throw a bone if there's one to spare, or to finish the fight.
	var hunted: bool = game.hunt.active and me.id == 1     # a giant neither throws nor eats
	var can_throw: bool = not hunted and me.bones > 1 and dist > reach and dist < 340 and game.thrown.is_empty() and foe.safe == 0
	if good and can_throw and randf() < (3.0 if mood == THROWER else 1.0) * (0.45 if foe.bones == 1 else (0.13 if me.bones >= foe.bones else 0.05)):
		tap = Pad.THROW
		return
	# 4. Crack an egg before the other dino does.
	var egg: float = game.nest.where()
	if egg >= 0 and not hunted and not game.hat.on() and good and absf(egg - me.position.x) < dist + 40:
		var way := Pad.RIGHT if egg > me.position.x else Pad.LEFT
		hold = way
		if absf(egg - me.position.x) < 30.0 * me.px(): tap = Pad.LIGHT
		elif _blocked(me, way, game): tap = Pad.JUMP
		return
	# 5. Grab loose bones.
	var bone: float = game.nearest_bone(me.position.x)
	if bone >= 0 and not hunted and not (game.hat.on() and dist < 200) and (absf(bone - me.position.x) < dist + (-80 if mood == BULLY else 60) or (good and mood != BULLY) or mood == HOARDER):
		if dist > 190 and absf(bone - me.position.x) > 90 and randf() < 0.3:
			tap = Pad.ROAR
			return
		hold = Pad.RIGHT if bone > me.position.x else Pad.LEFT
		if _blocked(me, hold, game): tap = Pad.JUMP
		return
	# 6. Fight.
	if dist < reach:
		if not good and not (mood == BULLY and randf() < 0.3):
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
		elif good and dist < reach + (45 if me.dino == 2 else (20 if me.dino == 3 else (90 if me.dino == Tuning.SPINO else (120 if me.dino == Tuning.PARA else 110)))) and randf() < 0.3: tap = Pad.POUNCE
		elif good and randf() < 0.07: tap = Pad.JUMP

# Looks one step ahead to see if the ground changes.
## True when a rock edge or a gap is just ahead.
func _blocked(me: Fighter, dir: int, game) -> bool:
	var ahead := me.position.x + (30.0 if dir == Pad.RIGHT else -30.0)
	return game.rock_under(ahead) != game.rock_under(me.position.x)
