extends RefCounted
## The instant replay: the hit that wins a match plays again, slowed down and zoomed in.
## While you fight, record() keeps the last couple of seconds. Nothing here changes the result.
## game is main.gd.

const KEEP := 120             # ticks to remember
const LEAD := 55              # ticks to show before the winning hit
const ZOOM := 1.5
const PARTS := ["position", "frame", "face", "sink", "size", "bones", "state", "t", "safe", "flash", "grow_flash", "hit_done", "wave_x", "wave_y"]

var game
var tape := []                # one entry per tick, oldest first
var hit_at := -1              # where on the tape the winning hit landed
var at := 0.0                 # what is showing now
var look := Vector2.ZERO      # what the camera is pointed at

func _init(g) -> void:
	game = g

# Throws the recording away and puts the camera back.
func clear() -> void:
	tape.clear()
	hit_at = -1
	game.world.scale = Vector2.ONE

## Called after every tick of a fight, and through the slow-motion ending.
func record() -> void:
	if not _allowed(): return
	var dinos := []
	for f in game.fighters:
		var d := {}
		for p in PARTS: d[p] = f.get(p)
		dinos.append(d)
	tape.append({clock = game.fight_ticks, rocks = game.rocks.duplicate(true), dinos = dinos, bones = game.bones.duplicate(true), thrown = game.thrown.duplicate(true), fx = game.bits_fx.duplicate(true), egg = game.nest.egg.duplicate(), babies = game.nest.babies.duplicate(true), monster = [game.monster.t, game.monster.x, game.monster.shut, game.monster.hurt], hat = [game.hat.p, game.hat.who, game.hat.turn], fuse = [game.fuse.who, game.fuse.left, game.fuse.hop], ball = [game.ball.p, game.ball.turn, game.ball.wait], meteors = game.meteors.duplicate(true)})
	if tape.size() > KEEP:
		tape.pop_front()
		hit_at -= 1

# Remembers that the winning hit was the tick just recorded.
func mark() -> void:
	hit_at = tape.size() - 1

# Online games must stay in step, and story and survival move on quickly, so they have no replay.
func _allowed() -> bool:
	return not (game.online or game.story.active or game.tutorial.active or game.survival.active or game.deep.active)

# Only the hit that decides the whole match is shown again.
func wanted() -> bool:
	return _allowed() and hit_at >= 0 and game.winner >= 0 and game.wins[game.winner] + 1 >= game.needed()

func start() -> void:
	at = maxf(0.0, hit_at - LEAD)
	game.set_mode("replay")
	_show()
	look = _middle()

## One tick of the replay. It slows right down around the hit.
func step() -> void:
	var before := at
	at += 0.22 if absf(at - hit_at) < 7.0 else 0.65
	if before < hit_at and at >= hit_at:
		Sfx.play("heavy", 0.6)
		game.shake = 6.0
	if at >= tape.size() - 1:
		stop()
		return
	_show()
	look = look.lerp(_middle(), 0.08)
	# Point the camera, without showing anything past the edge of the arena.
	var z := lerpf(1.0, ZOOM, clampf(game.clock / 14.0, 0.0, 1.0))
	var p := Vector2(320, 185) - look * z
	game.world.scale = Vector2(z, z)
	game.world.position = (Vector2(clampf(p.x, 640.0 - 640.0 * z, 0.0), clampf(p.y, 360.0 - 360.0 * z, 0.0)) + game.world.position).round()

# Ends the replay, or skips it, and goes on to the result.
func stop() -> void:
	at = tape.size() - 1
	_show()
	game.world.scale = Vector2.ONE
	game._end_round()

# Puts everything back where it was at this point on the tape.
func _show() -> void:
	var now: Dictionary = tape[int(at)]
	for i in game.fighters.size():
		for p in PARTS: game.fighters[i].set(p, now.dinos[i][p])
		game.fighters[i].queue_redraw()
	game.fight_ticks = now.clock     # so the twister, the geysers and the rising pit are where they were
	game.rocks = now.rocks
	game.bones = now.bones
	game.thrown = now.thrown
	game.bits_fx = now.fx
	game.meteors = now.meteors
	game.nest.egg = now.egg
	game.nest.babies = now.babies
	game.monster.t = now.monster[0]
	game.monster.x = now.monster[1]
	game.monster.shut = now.monster[2]
	game.monster.hurt = now.monster[3]
	game.hat.p = now.hat[0]
	game.hat.who = now.hat[1]
	game.hat.turn = now.hat[2]
	game.fuse.who = now.fuse[0]
	game.fuse.left = now.fuse[1]
	game.fuse.hop = now.fuse[2]
	game.ball.p = now.ball[0]
	game.ball.turn = now.ball[1]
	game.ball.wait = now.ball[2]

# The spot between the dinos, leaning toward the one that lost.
func _middle() -> Vector2:
	if game.ball.on(): return game.ball.p - Vector2(0, 30)
	if game.brawl.on(): return game.brawl.last_down.position - Vector2(0, 45) if game.brawl.last_down else Vector2(320, 200)
	if game.hunt.active: return game.fighters[1 if game.winner == 0 else 0].position - Vector2(0, 60)
	var a: Fighter = game.fighters[game.winner]
	var b: Fighter = game.fighters[1 - game.winner]
	return a.position.lerp(b.position, 0.65) - Vector2(0, 45)

# Film bars and a label over the top.
func paint(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 640, 34), game.DARK)
	c.draw_rect(Rect2(0, 326, 640, 34), game.DARK)
	if int(game.ticks / 20.0) % 3 < 2:
		c.draw_circle(Vector2(26, 17), 5, Color("ff5a36"))
		game._text(c, "Replay", Vector2(40, 23), 16, game.CREAM)
	game._text(c, "Press anything to skip", Vector2(628, 349), 16, game.CREAM, 2, game.font)
