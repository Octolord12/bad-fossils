extends RefCounted
## The Dig: dinos that lost a fight stay buried where they fell (fossils.gd). Here you dig one up,
## and whatever you get out of the ground in one piece stands in the museum.
## The pit seeps back in from the bottom the whole time. The pick is fast but goes straight
## through thin dirt and chips the bone under it. The brush is slow and never harms anything.
## game is main.gd.

const Data := preload("res://scripts/story_data.gd")
const SAVE := "user://dig.cfg"
const CELL := 16.0
const COLS := 36
const ROWS := 15
const FIELD := Rect2(32, 50, 576, 240)
const GRACE := 300                # ticks before the pit starts to climb
const ROW_TICKS := 190            # ticks it takes to swallow one row
const FINGER := 40.0               # how far above a fingertip the tool works, at the top of the field
const PICK := 0
const BRUSH := 1
const WAIT := [10, 5]             # ticks between two strikes with each tool
## The frames a dino can be found in, by dino number.
const POSES := [[37, 38, 39, 30], [37, 40, 43], [38, 41, 43], [37, 40, 43], [38, 39, 40, 41], [38, 40, 43], [38, 41, 43]]
enum { BURIED, OUT, CHIPPED, LOST }
## Dirt colors for each arena, thickest first.
const DIRT := [
	[Color("3a2620"), Color("54382b"), Color("73503a"), Color("997051")],
	[Color("2e2328"), Color("48363a"), Color("6a4c49"), Color("936a5b")],
	[Color("34465f"), Color("4c6684"), Color("6c8daa"), Color("9bbdd2")],
	[Color("28301f"), Color("3e4a2b"), Color("5c683a"), Color("858f55")],
	[Color("4a3324"), Color("6b4b30"), Color("936d42"), Color("bf9860")],
	[Color("2a3338"), Color("414d50"), Color("616f6d"), Color("8b9a92")],
	[Color("5a3038"), Color("8a4c48"), Color("b8745a"), Color("dba878")],
]

var game
var kept := {}                    # dino number -> the best one you have dug up
var cache := {}                   # dino number -> its picture, with the missing bits missing
var boxes := {}                   # dino number -> the part of that picture with bones in it
var from_play := false            # the museum was opened from the Play screen

# The dig on screen.
var fossil := {}                  # the entry from the fossil record
var pose := 38
var art: Texture2D
var zoom := 4.0
var at := Vector2.ZERO            # where the picture's top left corner is
var depth := PackedByteArray()    # layers of dirt left on each square
var bone := PackedByteArray()     # 1 where there is bone underneath
var fate := PackedByteArray()     # what became of that bone
var total := 0
var out := 0
var chipped := 0
var tool := PICK
var cur := Vector2i(18, 7)
var holding := false
var struck := Vector2i(-1, -1)    # where the last strike landed, so a still pick doesn't go through
var wait := 0
var step := 0                     # keeps held arrow keys from racing
var age := 0
var finished := false
var better := false               # the one just dug beats the one in the museum
var note := ""
var strikes := 0                  # hits so far. Before the first one you can still walk away
var sure := 0                     # ticks left to confirm that you want to stop
var away := false                 # the window lost focus, so the pit waits

# Runs when the game opens: load the museum.
func _init(g) -> void:
	game = g
	var f := ConfigFile.new()
	if f.load(SAVE) == OK: kept = f.get_value("museum", "kept", {})

func save() -> void:
	var f := ConfigFile.new()
	f.set_value("museum", "kept", kept)
	f.save(SAVE)

## The buried ones of this kind, newest last.
func buried(d: int) -> Array:
	return game.fossils.list.filter(func(b): return b.dino == d)

# ---------------------------------------------------------------- getting the ground ready

# Starts digging for the newest one of this kind.
func begin(d: int) -> void:
	var found := buried(d)
	if found.is_empty(): return
	fossil = found.back()
	game.story._screen("dig")
	game.map = fossil.map
	var r := RandomNumberGenerator.new()
	r.seed = hash([fossil.x, fossil.day, d])       # the same fossil always lies the same way
	pose = pose_of(fossil)
	# Cut the pose out of the bone sheet, then find the box around the bones in it.
	var sheet: Image = game.art[Tuning.DINOS[d].art + "_bones"].get_image()
	if sheet.is_compressed(): sheet.decompress()
	sheet.convert(Image.FORMAT_RGBA8)
	var img := sheet.get_region(Rect2i((pose % 8) * 128, int(pose / 8.0) * 66, 128, 66))
	_bones_only(img)
	var box := img.get_used_rect()
	zoom = clampf(floorf(minf(540.0 / box.size.x, 200.0 / box.size.y)), 3.0, 6.0)
	if fossil.face < 0:
		img.flip_x()
		box = img.get_used_rect()
	art = ImageTexture.create_from_image(img)
	var size := Vector2(box.size) * zoom
	var corner := Vector2(r.randf_range(0.0, FIELD.size.x - size.x), FIELD.size.y - size.y - r.randf_range(10.0, minf(44.0, FIELD.size.y - size.y)))
	at = (FIELD.position + corner - Vector2(box.position) * zoom).round()
	# Lay the squares: how thick the dirt is, and whether there is bone below.
	depth.resize(COLS * ROWS)
	bone.resize(COLS * ROWS)
	fate.resize(COLS * ROWS)
	fate.fill(BURIED)
	bone.fill(0)
	total = 0
	out = 0
	chipped = 0
	var lump := FastNoiseLite.new()
	lump.seed = r.randi()
	lump.frequency = 0.16
	for i in COLS * ROWS:
		var c := Vector2i(i % COLS, int(i / float(COLS)))
		depth[i] = clampi(roundi(3.0 + lump.get_noise_2d(c.x, c.y) * 3.0), 2, 4)
		if _bone_pixels(img, c) >= 2:
			bone[i] = 1
			total += 1
	# One end is already poking out, low down, so you know where to start.
	var low := range(COLS * ROWS).filter(func(i): return bone[i] == 1)
	var tip: int = low[int(low.size() * r.randf_range(0.55, 0.9))]
	for n: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]: _dig(Vector2i(tip % COLS, int(tip / float(COLS))) + n, 9, false)
	cur = Vector2i(tip % COLS, int(tip / float(COLS)))
	tool = PICK
	holding = false
	struck = Vector2i(-1, -1)
	wait = 0
	age = 0
	finished = false
	note = ""
	strikes = 0
	sure = 0
	away = false

## Which way a fossil lies. The pit in the arena shows it like this too (fossils.gd).
func pose_of(b: Dictionary) -> int:
	return POSES[b.dino][absi(hash([b.x, b.day, b.dino])) % POSES[b.dino].size()]

# Leaves only the pale bone pixels of a picture.
func _bones_only(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).r < 0.55: img.set_pixel(x, y, Color(0, 0, 0, 0))

# The part of the picture that lies under one square.
func _under(c: Vector2i) -> Rect2:
	return Rect2((FIELD.position + Vector2(c) * CELL - at) / zoom, Vector2(CELL, CELL) / zoom)

func _bone_pixels(img: Image, c: Vector2i) -> int:
	var r := _under(c)
	var n := 0
	for y in range(int(r.position.y), ceili(r.end.y)):
		for x in range(int(r.position.x), ceili(r.end.x)):
			if x >= 0 and y >= 0 and x < 128 and y < 66 and img.get_pixel(x, y).a > 0.5: n += 1
	return n

# ---------------------------------------------------------------- digging

## How far up the pit has come, in rows. 0 means it hasn't started.
func risen() -> float:
	return clampf((age - GRACE) / float(ROW_TICKS), 0.0, ROWS)

# Takes layers off one square. A sharp tool that goes through more dirt than there is hits the bone.
func _dig(c: Vector2i, layers: int, sharp: bool, middle := false) -> void:
	if c.x < 0 or c.y < 0 or c.x >= COLS or c.y >= ROWS - int(risen()): return
	var i := c.y * COLS + c.x
	var was: int = depth[i]
	if was == 0:
		if sharp and middle and bone[i] and fate[i] == OUT and c != struck: _chip(i, c)
		return
	depth[i] = maxi(0, was - layers)
	var p := FIELD.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL
	if age > 0:
		for k in (2 if sharp else 1): game._fx(p, Vector2(randf_range(-1.6, 1.6), randf_range(-2.5, 0)), DIRT[game.map][clampi(4 - was, 0, 3)], 4 if sharp else 2)
	if depth[i] > 0 or not bone[i]: return
	if sharp and was < layers:
		_chip(i, c)
		return
	fate[i] = OUT
	out += 1
	if age > 0: Sfx.play("pickup", 0.9 + 0.8 * out / total)

func _chip(i: int, c: Vector2i) -> void:
	if fate[i] == OUT: out -= 1
	fate[i] = CHIPPED
	chipped += 1
	note = "Crack! Use the brush where the dirt is pale."
	game.shake = 4.0
	Sfx.play("crack", 1.5)
	for k in 5: game._fx(FIELD.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL, Vector2(randf_range(-2.5, 2.5), randf_range(-3.5, -0.5)), game.CREAM, 3)

# One hit with the tool in hand. The pick loosens the corners too, but only gently.
func strike() -> void:
	wait = WAIT[tool]
	strikes += 1
	for x in range(-1, 2):
		for y in range(-1, 2):
			var corner := x != 0 and y != 0
			var c := cur + Vector2i(x, y)
			if tool == BRUSH:
				if not corner: _dig(c, 1, false)
			else: _dig(c, 1 if corner else 2, not corner, x == 0 and y == 0)
	struck = cur
	Sfx.play("tick" if tool == PICK else "swing", 0.6 if tool == PICK else 1.9)

## Called every tick while digging.
func tick() -> void:
	game._step_fx()
	if finished or away or game.upright: return
	age += 1
	sure = maxi(0, sure - 1)
	wait = maxi(0, wait - 1)
	var bits := Pad.read(0) | Pad.read(1)
	var dir := Vector2i((1 if bits & Pad.RIGHT else 0) - (1 if bits & Pad.LEFT else 0), (1 if bits & Pad.DODGE else 0) - (1 if bits & Pad.JUMP else 0))
	step = maxi(0, step - 1) if dir != Vector2i.ZERO else 0
	if dir != Vector2i.ZERO and step == 0:
		cur = (cur + dir).clamp(Vector2i.ZERO, Vector2i(COLS - 1, ROWS - 1))
		step = 4
	var digging := holding or bits & Pad.LIGHT or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_ENTER)
	if not digging: struck = Vector2i(-1, -1)
	elif wait == 0 and age > 12: strike()
	# The pit takes whatever is still in the ground.
	var gone := ROWS - int(risen())
	if gone < ROWS:
		for x in COLS:
			var i := gone * COLS + x
			if bone[i] and fate[i] == BURIED: fate[i] = LOST
	if gone <= 0 or fate_left() == 0: finish()

## Squares of bone still waiting in the dirt.
func fate_left() -> int:
	var n := 0
	for i in COLS * ROWS:
		if bone[i] and fate[i] == BURIED: n += 1
	return n

func percent() -> int:
	return int(100.0 * out / maxi(1, total))

func grade(p: int) -> String:
	if p >= 95: return "Museum quality!"
	if p >= 80: return "Good enough for the front hall"
	if p >= 50: return "Mostly there"
	if p >= 20: return "Some of it, anyway"
	return "A box of bits"

# The dig is over. The fossil leaves the ground either way, and the museum keeps the better one.
func finish() -> void:
	finished = true
	holding = false
	for i in COLS * ROWS:
		if bone[i] and fate[i] == BURIED: fate[i] = LOST
	game.clock = 0
	game.pick = 0
	game.fossils.take(fossil)
	var d: int = fossil.dino
	better = not kept.has(d) or percent() > int(kept[d].pct)
	if better:
		kept[d] = {pct = percent(), pose = pose, face = fossil.face, fate = fate.duplicate(), at = at, zoom = zoom, map = fossil.map, day = fossil.day}
		cache.erase(d)
		save()
	Sfx.play("grow" if percent() >= 50 else "splat")
	if percent() >= 50: game.badges.grant("dig")
	if kept.size() == Tuning.DINOS.size() and kept.values().all(func(k): return int(k.pct) >= 80): game.badges.grant("hall")

# ---------------------------------------------------------------- mouse, touch and keys

func input(e: InputEvent) -> void:
	if (e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton) and e.pressed: away = false
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT and e.pressed: _swap()
		if e.button_index != MOUSE_BUTTON_LEFT: return
		if not e.pressed:
			holding = false
			return
		for i in game.menu_rects.size():
			if game.menu_rects[i].grow(3).has_point(e.position):
				_press(i)
				return
		if not finished and FIELD.grow(6).has_point(e.position):
			_aim(e.position)
			holding = true
			struck = Vector2i(-1, -1)
	elif e is InputEventMouseMotion and FIELD.grow(6).has_point(e.position): _aim(e.position)
	elif (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventJoypadButton and e.pressed):
		var code: int = e.physical_keycode if e is InputEventKey else -1
		var joy: int = e.button_index if e is InputEventJoypadButton else -1
		if finished:
			if game.clock > 25 and (code in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER, KEY_ESCAPE] or joy == JOY_BUTTON_A): _press(0)
		elif code == KEY_ESCAPE or joy == JOY_BUTTON_START: stop()
		elif code in [KEY_TAB, KEY_Q, KEY_G, KEY_K] or joy == JOY_BUTTON_Y: _swap()
		elif code == KEY_M: Sfx.set_muted(not Sfx.muted)

## Stopping early costs you the bones still in the ground, so it asks once. Before the first
## strike nothing is lost: the fossil stays buried for another day.
func stop() -> void:
	if strikes == 0: open_hall(int(fossil.dino))
	elif sure > 0: finish()
	else:
		sure = 150
		Sfx.play("select", 0.7)

func _aim(p: Vector2) -> void:
	# A fingertip hides the squares under it, so on a phone the tool works a little above it.
	if game.touch.seen: p.y -= FINGER * clampf((FIELD.end.y - p.y) / FIELD.size.y, 0.0, 1.0)
	cur = Vector2i(((p - FIELD.position) / CELL).floor()).clamp(Vector2i.ZERO, Vector2i(COLS - 1, ROWS - 1))

func _swap() -> void:
	tool = 1 - tool
	Sfx.play("select")

# The buttons under the field, or the one on the result card.
func _press(i: int) -> void:
	if finished:
		if game.clock > 25: open_hall(int(fossil.dino))
	elif i == 2: stop()
	elif tool != i: _swap()

# ---------------------------------------------------------------- painting the dig

func paint(c: CanvasItem) -> void:
	game.menu_rects.clear()
	c.draw_rect(Rect2(0, 0, 640, 360), Color("1b1222"))
	var kind: String = Tuning.DINOS[fossil.dino].name
	game._text(c, "%s, %s, %s" % [kind, game.arena().name, fossil.day], Vector2(32, 24), 16, game.CREAM)
	game._line(c, note if note != "" else "The %s is rising. Low bones first!" % game.arena().pit, Vector2(32, 42), game.HOT, 0, 460.0)
	game._text(c, "%d%%" % percent(), Vector2(608, 38), 32, game.HOT, 2)
	c.draw_rect(FIELD.grow(3), Color("0f0914"))
	# The holes, then whatever dirt is left.
	var shades: Array = DIRT[game.map]
	for i in COLS * ROWS:
		var g := Vector2i(i % COLS, int(i / float(COLS)))
		var p := FIELD.position + Vector2(g) * CELL
		var speck := hash(i * 7919)
		if depth[i] == 0:
			c.draw_rect(Rect2(p, Vector2(CELL, CELL)), Color("1a1118"))
			if speck % 5 == 0: c.draw_rect(Rect2(p + Vector2(speck % 11, speck % 13), Vector2(2, 2)), shades[0])
			continue
		c.draw_rect(Rect2(p, Vector2(CELL, CELL)), shades[4 - depth[i]])
		var grain: Color = shades[clampi(5 - depth[i], 0, 3)] if speck % 2 else shades[clampi(3 - depth[i], 0, 3)]
		c.draw_rect(Rect2(p + Vector2(speck % 13, (speck >> 4) % 13), Vector2(2, 2)), grain)
		c.draw_rect(Rect2(p + Vector2((speck >> 8) % 11, (speck >> 12) % 12), Vector2(4, 2)), grain)
		# A lit edge along the top and a shadow below, wherever a hole starts.
		if g.y > 0 and depth[i - COLS] == 0: c.draw_rect(Rect2(p, Vector2(CELL, 2)), shades[3])
		if g.y < ROWS - 1 and depth[i + COLS] == 0: c.draw_rect(Rect2(p + Vector2(0, CELL - 3), Vector2(CELL, 3)), shades[0])
		# Thin dirt over bone shows pale crumbs.
		if bone[i] and depth[i] == 1:
			for k in 3: c.draw_rect(Rect2(p + Vector2((speck >> (k * 4)) % 12 + 1, (speck >> (k * 3 + 2)) % 12 + 1), Vector2(3, 2)), Color("f6ecd2"))
	# The pit, with a slow swell along the top.
	var wet := risen() * CELL
	if wet > 0.0:
		var pit: Array = Maps.PIT[game.map]
		var top := FIELD.end.y - wet
		c.draw_rect(Rect2(FIELD.position.x, top, FIELD.size.x, wet), pit[0])
		for x in range(0, int(FIELD.size.x), 8):
			var up := roundf(1.5 + sin(age * 0.05 + x * 0.05) * 1.5) * 2.0
			c.draw_rect(Rect2(FIELD.position.x + x, top - up, 8, up + 2), pit[0])
			c.draw_rect(Rect2(FIELD.position.x + x, top - up, 8, 2), pit[1])
	# Bones that are free sit on top of everything, because you have already got them.
	for i in COLS * ROWS:
		if fate[i] != OUT and fate[i] != CHIPPED: continue
		var g := Vector2i(i % COLS, int(i / float(COLS)))
		var p := FIELD.position + Vector2(g) * CELL
		c.draw_texture_rect_region(art, Rect2(p, Vector2(CELL, CELL)), _under(g), Color.WHITE if fate[i] == OUT else Color(0.62, 0.3, 0.3))
		if fate[i] == CHIPPED:
			c.draw_line(p + Vector2(3, 2), p + Vector2(8, 8), Color("0f0914"), 2.0)
			c.draw_line(p + Vector2(8, 8), p + Vector2(5, 14), Color("0f0914"), 2.0)
			c.draw_line(p + Vector2(8, 8), p + Vector2(14, 10), Color("0f0914"), 2.0)
	for b in game.bits_fx: c.draw_rect(Rect2(b.p.round(), Vector2(b.s, b.s)), b.c)
	if finished:
		_paint_result(c, kind)
		return
	# The squares the tool is about to touch.
	for x in range(-1, 2):
		for y in range(-1, 2):
			if tool == BRUSH and x != 0 and y != 0: continue
			var g := cur + Vector2i(x, y)
			if g.x < 0 or g.y < 0 or g.x >= COLS or g.y >= ROWS: continue
			c.draw_rect(Rect2(FIELD.position + Vector2(g) * CELL, Vector2(CELL, CELL)).grow(-1), Color(1, 0.77, 0.35, 0.85 if x == 0 and y == 0 else 0.3), false, 1.0)
	game._button(c, Rect2(32, 300, 150, 32), "Pick", tool == PICK)
	game._button(c, Rect2(190, 300, 150, 32), "Brush", tool == BRUSH)
	game._button(c, Rect2(478, 300, 130, 32), "Really?" if sure > 0 else ("Leave" if strikes == 0 else "Stop here"), sure > 0)
	game._text(c, "Cracks bone" if tool == PICK else "Slow, safe", Vector2(409, 321), 16, game.HOT, 1, game.font)
	if away: game._text(c, "Paused. Click or tap to go on", Vector2(320, 176), 16, game.HOT, 1)
	if game.touch.seen: game._text(c, "Hold and drag. The tool works just above your finger.", Vector2(320, 351), 16, game.CREAM, 1, game.font)
	else: game._text(c, "Hold to dig, right click to swap. Or arrows, Space, Tab.", Vector2(320, 351), 16, game.CREAM, 1, game.font)

func _paint_result(c: CanvasItem, kind: String) -> void:
	c.draw_rect(Rect2(0, 296, 640, 64), Color("1b1222"))
	game._text(c, "%d%% of %s %s" % [percent(), "an" if kind == "Ankylo" else "a", kind], Vector2(32, 322), 16, game.HOT)
	var line := grade(percent())
	if not better: line = "The museum already has a better one."
	game._text(c, line, Vector2(32, 343), 16, game.CREAM, 0, game.font)
	if chipped > 0: game._text(c, "%d cracked" % chipped, Vector2(444, 322), 16, game.CREAM, 2, game.font)
	game._button(c, Rect2(458, 306, 150, 32), "Museum", true)

# ---------------------------------------------------------------- the museum

## The museum screen. d is the exhibit to look at first.
func open_hall(d: int) -> void:
	game.story.shown = d
	game.story._screen("museum")
	game.story._arena(0)
	game.pick = d

# Cuts the bones you never got out of the picture.
func exhibit(d: int) -> Texture2D:
	if cache.has(d): return cache[d]
	var k: Dictionary = kept[d]
	var sheet: Image = game.art[Tuning.DINOS[d].art + "_bones"].get_image()
	if sheet.is_compressed(): sheet.decompress()
	sheet.convert(Image.FORMAT_RGBA8)
	var img := sheet.get_region(Rect2i((int(k.pose) % 8) * 128, int(k.pose / 8.0) * 66, 128, 66))
	_bones_only(img)
	if k.face < 0: img.flip_x()
	for y in 66:
		for x in 128:
			var g := Vector2i(((Vector2(x + 0.5, y + 0.5) * k.zoom + k.at - FIELD.position) / CELL).floor())
			var there: bool = g.x >= 0 and g.y >= 0 and g.x < COLS and g.y < ROWS and k.fate[g.y * COLS + g.x] in [OUT, BURIED]
			# Specks too small to count as a bone square are left in.
			if not there: img.set_pixel(x, y, Color(0, 0, 0, 0))
	if k.face < 0: img.flip_x()        # everyone in the museum faces the same way
	boxes[d] = img.get_used_rect()
	cache[d] = ImageTexture.create_from_image(img)
	return cache[d]

# What the label under the exhibit says about the bones.
func _found(d: int) -> String:
	var kind: String = Tuning.DINOS[d].name
	if kind == "Ankylo": kind = "n Ankylo"        # a T. Rex, but an Ankylo
	else: kind = " " + kind
	var n := buried(d).size()
	if kept.has(d):
		var k: Dictionary = kept[d]
		return "%d%% of a%s. %s, %s." % [k.pct, kind, Maps.LIST[k.map].name, k.day]
	if n > 0: return "Empty, but a%s is buried in the %s." % [kind, Maps.LIST[buried(d).back().map].name]
	return "Empty. Knock out a%s to bury one." % kind

## Seven plinths and a label.
func paint_hall(c: CanvasItem) -> void:
	var shown: int = game.story.shown
	var done: Array = game.story.done
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.92))
	game._text(c, "The Museum", Vector2(320, 40), 32, game.CREAM, 1)
	for i in Tuning.DINOS.size():
		var r := Rect2(6 + i * 90, 54, 88, 140)
		var told: bool = done[i] >= game.story.COUNT
		game.story._card(c, r, i == game.pick or i == shown)
		var cx := r.get_center().x
		c.draw_rect(Rect2(r.position.x + 5, 148, 78, 8), game.HOT if game.night.beat.has(i) else Color("8a7a9e"))     # gold once beaten after hours
		c.draw_rect(Rect2(r.position.x + 11, 156, 66, 3), Color("5b4a6e"))
		var s: float = [1.15, 0.78, 0.76, 0.68, 0.9, 0.72, 0.76][i]
		var middle := cx - 62 * s
		var tex: Texture2D = game.art[Tuning.DINOS[i].art + "1"]
		var src := Rect2(0, 0, 128, 66)
		var tint := Color(0.07, 0.04, 0.1)          # nothing here yet: only a shadow
		if kept.has(i):
			tex = exhibit(i)
			tint = Color.WHITE
			# Fill the case: as big as fits, standing in the middle of the plinth.
			var bones: Rect2i = boxes[i]
			s = clampf(minf(82.0 / maxi(1, bones.size.x), 80.0 / maxi(1, bones.size.y)), 0.5, 1.6)
			middle = cx - bones.get_center().x * s
		elif told: tint = Color(0.45, 0.4, 0.55)
		# The pterosaur is hung from the ceiling.
		var y := 118.0 if i == Tuning.PTERO else 148.0
		if i == Tuning.PTERO and kept.has(i):
			var high: float = y - (65 - boxes[i].position.y) * s + 8
			for x: float in [cx - 14, cx + 10]: c.draw_line(Vector2(x, 57), Vector2(x, high), Color("8a7a9e"), 1.0)
		c.draw_texture_rect_region(tex, Rect2(Vector2(middle, y - 65 * s).round(), Vector2(128, 66) * s), src, tint)
		game._text(c, Data.NAMES[i], Vector2(cx, 173), 16, game.HOT if i == shown else game.CREAM, 1)
		var n := buried(i).size()
		game._text(c, "%d buried" % n if n > 0 else ("%d%%" % kept[i].pct if kept.has(i) else "-"), Vector2(cx, 190), 16, game.TEAM[0] if n > 0 else game.CREAM, 1, game.font)
	var box := Rect2(20, 208, 600, 94)
	c.draw_rect(box.grow(3), Color("8a7a9e"))
	c.draw_rect(box, Color("2a1c40"))
	game._text(c, _found(shown), Vector2(320, 226), 16, game.HOT, 1, game.font)
	var text := "The label is blank. "
	if done[shown] >= game.story.COUNT: text = Data.ENDINGS[shown]
	else: text += "Finish %s's story to write it." % Data.NAMES[shown]
	game.story._wrap(c, text, Vector2(26, 249), 588, 16, game.CREAM, 1)
	game._button(c, Rect2(20, 318, 120, 28), "Back", game.pick == Tuning.DINOS.size())
	var more := extras(shown)
	for i in more.size(): game._button(c, Rect2(380, 318, 240, 28) if more[i] == "dig" else Rect2(152, 318, 216, 28), "Dig up the " + game.card_name(shown) if more[i] == "dig" else "After hours", game.pick == Tuning.DINOS.size() + 1 + i)

## The buttons that depend on the exhibit: fight it (night.gd), or dig up another one.
func extras(d: int) -> Array:
	return (["night"] if kept.has(d) else []) + (["dig"] if not buried(d).is_empty() else [])

func choose_hall(i: int) -> void:
	var back := Tuning.DINOS.size()     # the button after the exhibits
	if i < back: game.story.shown = i
	elif i == back: leave_hall()
	elif extras(game.story.shown)[i - back - 1] == "dig": begin(game.story.shown)
	else: game.night.open(game.story.shown)

func leave_hall() -> void:
	if from_play:
		game._to_menu()
		game.set_mode("play")
	else: game.story.open_pick()
