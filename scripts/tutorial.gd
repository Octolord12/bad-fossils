extends RefCounted
## The tutorial: one move at a time against a practice dino that never fights back.
## game is main.gd. Nothing here can be lost.

# A time so far away it never arrives, used to switch timers off.
# The move each lesson names, for filling in its key.
const USES := {move = [Pad.LEFT, Pad.RIGHT], jump = [Pad.JUMP], bite = [Pad.LIGHT], heavy = [Pad.HEAVY], grab = [], dodge = [Pad.DODGE], throw = [Pad.THROW], leap = [Pad.POUNCE], roar = [Pad.ROAR], tar = [Pad.JUMP]}
const FOREVER := 1000000000

## keys: what to say with a keyboard, where %s is the key for that move. touch: what to say on a phone.
const STEPS := [
	{id = "move", title = "Move", n = 1, keys = "Walk left and right with %s and %s", touch = "Walk left and right with < and >"},
	{id = "jump", title = "Jump", n = 2, keys = "Press %s to jump, twice", touch = "Tap Jump twice"},
	{id = "bite", title = "Bite", n = 2, keys = "Get close and press %s, twice", touch = "Get close and tap Bite, twice"},
	{id = "heavy", title = "Heavy", n = 1, keys = "Knock a bone loose with %s", touch = "Knock a bone loose with Heavy"},
	{id = "grab", title = "Grow", n = 1, keys = "Walk into a bone to eat it", touch = "Walk into a bone to eat it"},
	{id = "dodge", title = "Dodge", n = 2, keys = "Press %s to hop back, twice", touch = "Tap Dodge to hop back, twice"},
	{id = "throw", title = "Throw", n = 1, keys = "Face the dino and hit it with %s", touch = "Face the dino and hit it with Throw"},
	{id = "leap", title = "Leap", n = 1, keys = "Press %s for your special move", touch = "Tap Leap for your special move"},
	{id = "roar", title = "Roar", n = 1, keys = "Press %s to pull bones to you", touch = "Tap Roar to pull bones to you"},
	{id = "tar", title = "Escape", n = 1, keys = "Stuck in the tar! Mash %s", touch = "Stuck in the tar! Mash Jump"},
]
## Both dinos start on the middle platform, so nobody has to jump the gap to get close.
const ME := 265.0
const THEM := 370.0
const SKIP := Rect2(538, 82, 82, 28)

# Which lesson you are on and your progress in it.
var game
var active := false
var at := 0            # which step
var count := 0
var wait := 0          # "Nice!" before the next step
var walked := [0.0, 0.0]
var old_picks := [0, 1]
var last := {}

# Keeps a link to the main game.
func _init(g) -> void:
	game = g

# Starts the tutorial, remembering your dino picks to restore later.
func begin() -> void:
	active = true
	old_picks = game.picks.duplicate()
	game.story.active = false
	game.picks = [0, 0]
	game.map = 0
	game.vs_cpu = true
	game.rung = -1
	at = 0
	game.start_match()

# Ends the tutorial.
func leave() -> void:
	if not active: return
	active = false
	game.picks = old_picks

## Called at the end of the normal round setup: switch off everything that can hurt.
func apply() -> void:
	game.limit = FOREVER
	game.next_bone = FOREVER
	game.golden_at = -1
	game.event_at = FOREVER
	game.next_meteor = FOREVER
	for r in game.rocks: r.breaks = FOREVER
	game.bones.clear()
	_step_setup()

# The current lesson.
func step() -> Dictionary:
	return STEPS[at]

# Puts a dino back on solid ground.
func _place(f, x: float) -> void:
	f.position = Vector2(x, game.floor_at(x))
	f.vel = Vector2.ZERO
	f.on_ground = true
	f.sink = 0.0
	f.go("free")

## One bone, in easy reach on the middle platform.
func _fresh_bone() -> void:
	game.bones.clear()
	game.drop_bone(Vector2(310, 180), Vector2.ZERO, -1)

# Arranges both dinos (and a bone) to suit the lesson.
func _step_setup() -> void:
	count = 0
	wait = 0
	walked = [0.0, 0.0]
	var me = game.fighters[0]
	var them = game.fighters[1]
	_place(me, ME)
	_place(them, THEM)
	them.face = -1
	me.face = 1
	them.bones = 3
	them.crack = 0.0
	# Some lessons need a special setup.
	match step().id:
		"grab":
			_fresh_bone()
		"dodge":
			_place(me, 350.0)          # room to hop back twice
			_place(them, 400.0)
		"throw":
			while me.bones < 5: me.gain_bone()
		"roar":
			_place(me, 330.0)
			_place(them, 390.0)
			game.drop_bone(Vector2(250, 180), Vector2.ZERO, -1)
		"tar":
			game.bones.clear()
			_place(me, 210.0)          # the gap between the first two platforms
			me.sink = 0.75
	_remember()

# Notes how things were last tick, so changes can be spotted.
func _remember() -> void:
	var me = game.fighters[0]
	last = {x = me.position.x, ground = me.on_ground, state = me.state, hit = me.hit_done, bones = me.bones, stuck = me.stuck()}

## Called every tick, after both dinos have moved.
func tick() -> void:
	# Keep the player safe: they cannot drown and the practice dino stays put.
	var me = game.fighters[0]
	var them = game.fighters[1]
	me.sink = minf(me.sink, 0.9)                 # you can't go under here
	them.bones = maxi(them.bones, 3)
	if them.in_tar() and them.state == "free": _place(them, THEM)
	var id: String = step().id
	if id != "tar" and me.in_tar() and me.sink > 0.7:
		_place(me, ME)
		game.say(me, "Back up!")
	if wait > 0:
		wait -= 1
		if wait == 0: skip()
		_remember()
		return
	# Has the player done this lesson's action?
	match id:
		"move":
			var d: float = me.position.x - last.x
			if me.state == "free" and absf(d) < 8.0: walked[1 if d > 0 else 0] += absf(d)
			if walked[0] > 40.0 and walked[1] > 40.0: count = 1
		"jump":
			if last.ground and not me.on_ground and me.state == "free" and me.vel.y < 0: count += 1
		"bite":
			if me.state == "light" and me.hit_done and not last.hit: count += 1
		"heavy":
			if me.state == "heavy" and me.hit_done and not last.hit: count += 1
		"grab":
			if me.bones > last.bones: count += 1
			elif not game.bones.any(func(b): return game.rock_under(b.p.x) == 1): _fresh_bone()   # it fell somewhere risky
		"dodge":
			if me.state == "dodge" and last.state != "dodge": count += 1
		"throw":
			while me.bones < 3: me.gain_bone()
		"leap":
			if me.state == "ready" and last.state != "ready": count += 1
		"roar":
			if me.state == "roar" and last.state != "roar": count += 1
		"tar":
			if last.stuck and not me.stuck() and me.sink < 0.1: count += 1
			elif me.on_ground and not me.stuck() and me.in_tar(): me.sink = 0.75
	_remember()
	# Lesson complete: cheer, then move on shortly.
	if count >= step().n:
		wait = 50
		Sfx.play("grow")

## A thrown bone of yours hit the practice dino.
func threw() -> void:
	if step().id == "throw" and wait == 0: count += 1

## On to the next step, whether this one was done or skipped.
func skip() -> void:
	if at + 1 < STEPS.size():
		at += 1
		_step_setup()
	else:
		Sfx.play("grow")
		game.set_mode("result")

# Draws the instruction box and the Skip button.
func paint(c: CanvasItem) -> void:
	var q := step()
	var box := Rect2(130, 80, 380, 48)
	c.draw_rect(box.grow(3), game.HOT)
	c.draw_rect(box, Color("2a1c40"))
	var head := "%d/%d  %s" % [at + 1, STEPS.size(), q.title]
	if wait > 0: head = "Nice!"
	elif q.n > 1: head += "  %d/%d" % [count, q.n]
	game._text(c, head, Vector2(320, 100), 16, game.HOT, 1)
	game._text(c, q.touch if game.touch.seen else str(q.keys) % USES[q.id].map(func(m): return Pad.label(0, m)), Vector2(320, 121), 16, game.CREAM, 1, game.font)
	game._button(c, SKIP, "Skip", false)
	if not game.touch.seen: game._text(c, "Enter", Vector2(SKIP.get_center().x, 126), 16, game.CREAM, 1, game.font)
