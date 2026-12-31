extends RefCounted
## Hot rock: the match rule where a piece of the asteroid sticks to one dino and burns down.
## Hit your rival and it's theirs. Whoever has it when it blows loses bones, and then the next one
## lands on the heavier dino. game is main.gd.

const LONGEST := 540          # ticks the first one burns
const SHORTEST := 300         # they burn faster as the round goes on
const REST := 100             # ticks between one going off and the next
const BLAST := {crack = 400, push = 6.0, stun = 30, sky = true}

var game
var who := -1                 # the dino that has it, -1 between rocks
var left := 0                 # ticks until it blows, or until the next one comes
var burn := 1                 # how long this one burns in all
var hop := 0                  # ticks since it changed owners

func _init(g) -> void:
	game = g

func on() -> bool:
	return game.rules.now == game.rules.FUSE

func setup() -> void:
	who = -1
	left = REST
	hop = 0

## Every tick of a fight.
func tick() -> void:
	left -= 1
	hop += 1
	if who < 0:
		if left > 0: return
		var a: Fighter = game.fighters[0]
		var b: Fighter = game.fighters[1]
		who = (0 if a.bones > b.bones else 1) if a.bones != b.bones else int(game.rng.randi() % 2)
		burn = int(lerpf(LONGEST, SHORTEST, clampf(float(game.fight_ticks) / game.limit, 0.0, 1.0)))
		left = burn
		hop = 0
		Sfx.play("heavy", 1.3)
		return
	var f: Fighter = game.fighters[who]
	if f.state == "dead": return
	# It ticks, and faster toward the end.
	if left % (60 if left > 180 else (30 if left > 60 else 12)) == 0: Sfx.play("select", 1.8 if left > 180 else 2.2)
	if left % 4 == 0: game._fx(spot(), Vector2(randf_range(-1.5, 1.5), randf_range(-3, -1)), game.HOT if left % 8 else game.CREAM, 3)
	if left > 0: return
	var at := spot()
	for i in 34: game._fx(at, Vector2(randf_range(-6, 6), randf_range(-7, 2)), [game.HOT, Color("e8602c"), game.CREAM][i % 3], 5 if i % 3 else 3)
	who = -1
	left = REST
	f.take_hit(BLAST, -f.face, 1.0)
	game.shake = 14.0
	Sfx.play("impact", 1.5)

## f was just hit by its rival. If the rival had the rock, it is f's now.
func passed(f: Fighter) -> void:
	if who != 1 - f.id: return
	who = f.id
	hop = 0
	left = maxi(left, 45)     # never so late that nobody could do a thing
	Sfx.play("pop", 1.5)

# Just above the head of whoever has it.
func spot() -> Vector2:
	var f: Fighter = game.fighters[who]
	return f.position + game.hat.head(f) + Vector2(0, -13)

func paint(c: CanvasItem) -> void:
	if who < 0: return
	var at := spot()
	at.y -= sin(clampf(hop / 14.0, 0.0, 1.0) * PI) * 26.0     # it hops over when it changes owners
	var late := left < 120
	var beat := int(left / (5.0 if late else 12.0)) % 2 == 0
	Maps.dot(c, at, 26 if beat else 21, Color(1.0, 0.45, 0.1, 0.28))
	Maps.dot(c, at, 12, Color("1c1026"))
	Maps.dot(c, at, 10.5, Color("ff5a36") if late and beat else Color("a8452e"))
	Maps.dot(c, at + Vector2(-3, -3), 4, Color("ffc93c"))
	game._text(c, str(ceili(left / 60.0)), at + Vector2(0, -18), 16, game.HOT if beat else game.CREAM, 1)
