class_name Maps
## The seven arenas: what makes each one play differently, and how it looks.

## current: how hard the pit drags along anything standing or floating in it.
## sink: how fast the pit swallows. grip: how quickly a dino starts and stops on a platform.
## bombs: seconds before things start falling. often: smaller means they fall more often.
const LIST := [
	{name = "Tar Pit", blurb = "The classic", pit = "tar", sink = 1.0, grip = 0.55, bombs = 27, often = 1.0, wear = false, sway = 0.0},
	{name = "Volcano", blurb = "Lava bombs", pit = "lava", sink = 1.25, grip = 0.55, bombs = 8, often = 0.75, wear = false, sway = 0.0},
	{name = "Ice Lake", blurb = "Slippery ice, hungry water", pit = "icy water", sink = 1.0, grip = 0.12, bombs = 27, often = 1.0, wear = true, sway = 0.0, monster = true},
	{name = "Jungle", blurb = "Swaying branches", pit = "swamp", sink = 0.9, grip = 0.55, bombs = 27, often = 1.0, wear = false, sway = 18.0},
	{name = "Geysers", blurb = "Ride the blasts", pit = "hot spring", sink = 1.1, grip = 0.55, bombs = 27, often = 1.0, wear = false, sway = 0.0, geysers = true},
	{name = "River", blurb = "Strong current, sharp teeth", pit = "river", sink = 0.85, grip = 0.55, bombs = 27, often = 1.0, wear = false, sway = 0.0, current = 1.1, monster = true},
	{name = "Badlands", blurb = "Bones ride the twister", pit = "quicksand", sink = 0.8, grip = 0.55, bombs = 27, often = 1.0, wear = false, sway = 0.0, twister = true},
]
# To change how an arena plays, edit its row above. To change how it looks, edit the code below.

## pit colour, its bright edge, its dark streaks
const PIT := [
	[Color("1c1026"), Color("4a3768"), Color("35264f")],
	[Color("c2361f"), Color("ffc45a"), Color("e8602c")],
	[Color("14365c"), Color("bfeaff"), Color("2a5d8c")],
	[Color("1e3320"), Color("7a9a3a"), Color("35532c")],
	[Color("1f6a78"), Color("9fe8e0"), Color("3d98a0")],
	[Color("12263f"), Color("6fa8c9"), Color("2b5673")],
	[Color("4a2f24"), Color("e0b27a"), Color("75503a")],
]
# Particle colors for splashes, one pair per arena.
const SPLASH := [
	[Color("3a2a52"), Color("6b5490")],
	[Color("e8602c"), Color("ffc45a")],
	[Color("7fc4e8"), Color("e8faff")],
	[Color("4d7030"), Color("9ab84a")],
	[Color("9fe8e0"), Color("e8faff")],
	[Color("6fa8c9"), Color("d5efff")],
	[Color("a8784e"), Color("e8bd85")],
]
# Color tints that recolor the same art for Volcano, Ice Lake and Jungle.
const WARM := Color(1.15, 0.62, 0.5)
const COLD := Color(0.65, 0.9, 1.35)
const LEAFY := Color(0.62, 1.05, 0.7)
const MIST := Color(0.7, 1.0, 1.15)
const NIGHT := Color(0.36, 0.52, 0.86)
const DUSTY := Color(1.25, 1.0, 0.72)
## The time of day changes from round to round: dusk, night, then dawn. It tints the sky and
## everything far away, never the dinos or the platforms. The River is always at night.
const HOURS := [Color.WHITE, Color(0.5, 0.6, 1.0), Color(1.3, 1.08, 1.02)]

# Draws the sky, fading to the doom sky as the end gets close. m is the arena number.
static func paint_back(c: CanvasItem, game, m: int, d: float) -> void:
	var tint: Color = [Color.WHITE, WARM, COLD, LEAFY, MIST, NIGHT, DUSTY][m] * HOURS[game.hour]
	c.draw_rect(Rect2(-40, -40, 720, 440), Color("22183e"))
	c.draw_texture(game.art.sky_dusk, Vector2.ZERO, tint)
	var doomed := smoothstep(0.45, 0.95, d)
	if doomed > 0.0: c.draw_texture(game.art.sky_doom, Vector2.ZERO, Color(1, 1, 1, doomed))

# The graphics chip gets its work in batches: shapes of the same kind, drawn one after another,
# go in a single batch. So everything below draws all of one kind before starting the next,
# and circles and triangles use the two helpers here, because Godot sends each draw_circle
# and draw_colored_polygon in a batch of its own.

# A white circle, made once, that dot() stretches and colors.
static var _disc: Texture2D

## A filled circle that shares its batch with the other dots around it.
static func dot(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	if r > 100.0:     # too big for the picture to look round
		c.draw_circle(at, r, col)
		return
	if _disc == null:
		var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 0))
		for y in 256:
			var half := int(roundf(sqrt(128.0 * 128.0 - (y - 127.5) * (y - 127.5))))
			img.fill_rect(Rect2i(128 - half, y, half * 2, 1), Color.WHITE)
		_disc = ImageTexture.create_from_image(img)
	c.draw_texture_rect(_disc, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, col)

## A filled shape with 3 or 4 corners that shares its batch with others of as many corners.
static func shape(c: CanvasItem, points: PackedVector2Array, col: Color) -> void:
	var cols := PackedColorArray()
	cols.resize(points.size())
	cols.fill(col)
	c.draw_primitive(points, cols, PackedVector2Array())

## Badlands: where each butte stands, how wide it is and how tall. The rock's layers, lowest first.
const BUTTES := [[30.0, 120.0, 112.0], [128.0, 86.0, 64.0], [214.0, 70.0, 136.0], [300.0, 110.0, 56.0], [402.0, 84.0, 96.0], [486.0, 100.0, 48.0], [560.0, 78.0, 128.0], [640.0, 110.0, 80.0]]
const LAYERS := [Color("7a4350"), Color("9c5a50"), Color("c98a62"), Color("e2b98a"), Color("b8705a"), Color("8a4c54"), Color("d6a274"), Color("a8645a"), Color("ecca9c")]

## Things that move in the far sky, behind the mountains.
static func paint_far(c: CanvasItem, game, m: int) -> void:
	if m != 5 and game.hour != 1: return
	for i in 46:     # stars
		var at := Vector2(fmod(i * 137.0, 640.0), fmod(i * 61.0, 190.0))
		var lit := 0.35 + 0.35 * sin(game.ticks * 0.04 + i * 1.7)
		c.draw_rect(Rect2(at.round(), Vector2(2, 2)), Color(0.85, 0.93, 1.0, lit))

## The part of each arena's background that never moves. It is painted once, when the arena changes.
static func paint_still(c: CanvasItem, game, m: int) -> void:
	c.self_modulate = HOURS[game.hour]
	var tint: Color = [Color.WHITE, WARM, COLD, LEAFY, MIST, NIGHT, DUSTY][m]
	c.draw_texture(game.art.mountains, Vector2.ZERO, tint)
	match m:
		0: c.draw_texture(game.art.jungle, Vector2.ZERO)
		# Volcano: the mountain.
		1:
			shape(c, [Vector2(90, 298), Vector2(262, 128), Vector2(310, 128), Vector2(500, 298)], Color("3a1a24"))
			c.draw_rect(Rect2(262, 124, 48, 6), Color("ffc45a"))
		# Ice Lake: icy peaks.
		2:
			for i in 7:
				var x := i * 108.0 - 30
				var h := 46.0 + (i * 37) % 50
				shape(c, [Vector2(x, 298), Vector2(x + 40, 298 - h), Vector2(x + 90, 298)], Color("6f9cc4"))
				shape(c, [Vector2(x + 26, 298 - h * 0.65), Vector2(x + 40, 298 - h), Vector2(x + 58, 298 - h * 0.65)], Color("e8faff"))
		3: c.draw_texture(game.art.jungle, Vector2.ZERO, LEAFY)
		# Geyser Field: stone spires.
		4:
			for i in 8:
				var x := i * 92.0 - 20
				var h := 40.0 + (i * 41) % 66
				shape(c, [Vector2(x, 298), Vector2(x + 16, 298 - h), Vector2(x + 30, 298 - h), Vector2(x + 48, 298)], Color("3d5a66"))
			for i in 8: c.draw_rect(Rect2(i * 92.0 - 4, 258.0 - (i * 41) % 66, 14, 3), Color("9fe8e0"))
		# River: a treeline.
		5:
			for i in 15:
				var x := i * 46.0 - 14
				var h := 54.0 + (i * 43) % 60
				for k in 3:
					var w := 26.0 - k * 7
					var y := 298 - h * (0.2 + k * 0.27)
					shape(c, [Vector2(x - w, y), Vector2(x, y - h * 0.42), Vector2(x + w, y)], Color("0f1d33") if i % 2 else Color("15294a"))
			for i in 15:
				var h := 54.0 + (i * 43) % 60
				c.draw_rect(Rect2(i * 46.0 - 17, 298 - h * 0.22, 6, h * 0.22), Color("0c1626"))
		# Badlands: buttes worn out of the same layers of rock, so the stripes line up.
		6:
			for i in BUTTES.size():
				var b: Array = BUTTES[i]
				for k in int(b[2] / 8.0):
					var y := 290.0 - k * 8
					var w: float = b[1] - floorf(k / 3.0) * 8.0 + (6.0 if k % 3 == 2 else 0.0)
					c.draw_rect(Rect2(b[0] - w * 0.5, y, w, 8), LAYERS[k % LAYERS.size()].lerp(Color("5c2c48"), 0.4 if i % 2 else 0.58))
					c.draw_rect(Rect2(b[0] + w * 0.5 - w * 0.22, y, w * 0.22, 8), Color(0.2, 0.08, 0.16, 0.28))

## Things that move in front of the still background: smoke, snow, vines, steam and fireflies.
static func paint_scenery(c: CanvasItem, game, m: int) -> void:
	var t: int = game.ticks
	match m:
		# Volcano: lava streams and rising smoke.
		1:
			for i in 3:
				var x := 270.0 + i * 14
				c.draw_rect(Rect2(x, 128, 6, 30 + i * 22 % 50 + sin(t * 0.05 + i) * 6), Color("e8602c"))
			for i in 8:
				var p := fmod(t * 0.004 + i * 0.125, 1.0)
				dot(c, Vector2(286 + sin(i * 2.0 + p * 4) * 24 + p * 50, 122 - p * 110), 5 + p * 16, Color(0.16, 0.09, 0.12, 0.55 * (1.0 - p)))
		# Ice Lake: falling snow.
		2:
			for i in 40:
				var x := fmod(i * 83.0 + sin(t * 0.02 + i) * 14 + 640, 640.0)
				var y := fmod(i * 47.0 + t * (0.4 + (i % 3) * 0.2), 296.0)
				c.draw_rect(Rect2(roundf(x), roundf(y), 2, 2), Color(1, 1, 1, 0.75))
		# Jungle: hanging vines and leaves.
		3:
			for i in 11:
				var x := i * 64.0 + 14
				c.draw_line(Vector2(x, 0), Vector2(x + sin(t * 0.02 + i) * 6, 30.0 + (i * 53) % 70), Color("2f4a26"), 3)
			for i in 11:
				c.draw_rect(Rect2(i * 64.0 + 10 + sin(t * 0.02 + i) * 6, 27.0 + (i * 53) % 70, 8, 6), Color("5c8a34"))
			for i in 14: dot(c, Vector2(i * 50.0, -8 + (i * 7) % 16), 30, Color("1f3a1e"))
		# Geyser Field: drifting steam.
		4:
			for i in 16:
				var p := fmod(t * 0.003 + i * 0.0625, 1.0)
				dot(c, Vector2(fmod(i * 131.0, 640.0) + sin(p * 6 + i) * 12, 298 - p * 190), 6 + p * 18, Color(0.85, 0.97, 1.0, 0.16 * (1.0 - p)))
		# River: fireflies.
		5:
			var lit := []
			for i in 18:
				var glow := sin(t * 0.03 + i * 2.1)
				if glow > 0.0: lit.append([Vector2(fmod(i * 97.0 + sin(t * 0.011 + i) * 30.0 + 640.0, 640.0), 200.0 + (i * 29) % 84 + sin(t * 0.017 + i * 1.3) * 10.0).round(), glow])
			for f in lit: dot(c, f[0], 5, Color(0.8, 1.0, 0.4, 0.13 * f[1]))
			for f in lit: c.draw_rect(Rect2(f[0], Vector2(2, 2)), Color(0.9, 1.0, 0.55, f[1]))
		# Badlands: grit blowing past.
		6:
			for i in 30:
				var x := fposmod(i * 89.0 + t * (1.1 + (i % 4) * 0.5) * game.wind_dir(), 660.0) - 10.0
				c.draw_rect(Rect2(roundf(x), roundf(150.0 + (i * 37) % 146 + sin(t * 0.03 + i) * 5.0), 6 if i % 3 else 10, 2), Color(1.0, 0.86, 0.64, 0.35))

## The layers of a Badlands platform, top first: how thick, what color, how far in from the ends.
const SLAB := [[4, Color("f2d3a2"), 0], [4, Color("d6a274"), 0], [7, Color("b8705a"), 2], [4, Color("e2b98a"), 0], [7, Color("9c5a50"), 4], [6, Color("7a4350"), 8]]

# The round parts of the platforms, kept until every platform is drawn so they go in one batch.
static var _round := []
static func finish_rocks(c: CanvasItem) -> void:
	for d in _round: dot(c, d[0], d[1], d[2])
	_round.clear()

## One platform. left is how many ticks until it breaks.
static func paint_rock(c: CanvasItem, game, m: int, r: Dictionary, x: float, y: float, left: int) -> void:
	# Each arena draws its platforms its own way.
	match m:
		0: c.draw_texture(game.art[r.tex], Vector2(x, y))
		1:
			c.draw_texture(game.art[r.tex], Vector2(x, y), Color(0.75, 0.45, 0.45))
			c.draw_rect(Rect2(x + 6, y + 2, r.w - 12, 2), Color("ff7a36"))
		2:
			c.draw_rect(Rect2(x, y, r.w, 34), Color("8cc8ea"))
			c.draw_rect(Rect2(x, y, r.w, 5), Color("e8faff"))
			c.draw_rect(Rect2(x + 10, y + 9, r.w * 0.3, 3), Color("bfeaff"))
			# Cracks spread as the ice wears out.
			var worn := clampf(1.0 - left / 1800.0, 0.0, 1.0)
			for i in int(worn * 7):
				var cx: float = x + 14 + fmod(i * 61.0, r.w - 28)
				c.draw_polyline(PackedVector2Array([Vector2(cx, y), Vector2(cx + 5, y + 6), Vector2(cx - 3, y + 11), Vector2(cx + 2, y + 18)]), Color("2a5d8c"), 2)
		3:
			c.draw_rect(Rect2(x, y + 2, r.w, 16), Color("6b4228"))
			c.draw_rect(Rect2(x, y + 2, r.w, 4), Color("8a5a34"))
			for i in int(r.w / 34.0):
				c.draw_rect(Rect2(x + 12 + i * 34, y + 10, 18, 2), Color("4a2c1c"))
			for side in [x + 4, x + r.w - 4]:
				_round.append([Vector2(side, y + 14), 9, Color("3f6a2a")])
				_round.append([Vector2(side + 7, y + 18), 7, Color("5c8a34")])
		4:
			# Pale stone with steam vents.
			c.draw_texture(game.art[r.tex], Vector2(x, y), Color(0.7, 1.05, 1.1))
			c.draw_rect(Rect2(x + 6, y + 2, r.w - 12, 2), Color("9fe8e0"))
		5:
			# A raft of logs, seen from the side, tied with rope.
			c.draw_rect(Rect2(x, y + 2, r.w, 13), Color("6a4a3a"))
			c.draw_rect(Rect2(x, y + 2, r.w, 4), Color("9c7452"))
			c.draw_rect(Rect2(x + 5, y + 17, r.w - 10, 11), Color("4d3530"))
			for i in int(r.w / 40.0):
				c.draw_rect(Rect2(x + 10 + i * 40, y + 9, 22, 2), Color("4d3530"))
			for side in [x + 22, x + r.w - 30]:
				c.draw_rect(Rect2(side, y, 8, 29), Color("d8c08a"))
				for k in 4: c.draw_rect(Rect2(side, y + 4 + k * 7, 8, 2), Color("a88a58"))
			for side in [x, x + r.w]:
				_round.append([Vector2(side, y + 9), 7, Color("c49a6a")])
				_round.append([Vector2(side, y + 9), 3, Color("8a5f42")])
		6:
			# A slab of layered rock with old shells in it.
			var down := 0.0
			for k in SLAB.size():
				c.draw_rect(Rect2(x + SLAB[k][2], y + down, r.w - SLAB[k][2] * 2, SLAB[k][0]), SLAB[k][1])
				down += SLAB[k][0]
			for i in int(r.w / 42.0):
				c.draw_rect(Rect2(x + 16 + i * 42, y + 9 + (i % 2) * 9, 10, 3), Color("f6e2bd"))
				c.draw_rect(Rect2(x + 18 + i * 42, y + 12 + (i % 2) * 9, 5, 2), Color("d6a274"))

# Draws the pit: the liquid, its moving edge, streaks and bubbles.
static func paint_pit(c: CanvasItem, game, m: int, surface: float) -> void:
	var t: int = game.ticks
	var col: Array = PIT[m]
	c.draw_rect(Rect2(-40, surface, 720, 100), col[0])
	for x in range(-8, 648, 8):
		var up := 2.0 if sin(x * 0.045 + t * 0.03) > 0.25 else 0.0
		c.draw_rect(Rect2(x, surface - up, 8, 2 + up), col[1])
	for i in 14:
		var flow := 0.1 + (i % 3) * 0.06
		if LIST[m].has("current"): flow = (1.2 + (i % 3) * 0.5) * game.wind_dir()
		var x := fposmod(i * 97.0 + t * flow, 680.0) - 20
		c.draw_rect(Rect2(roundf(x), 310 + (i * 17) % 44, 18 + (i % 4) * 10, 2), col[2])
	if m == 2: return     # nothing bubbles up through ice water
	for i in 6:
		var phase := fmod(t * 0.012 + i * 0.37, 1.0)
		var bx := 60 + fmod(i * 191.0 + floorf(t * 0.012 + i * 0.37) * 73.0, 530.0)
		if phase < 0.5: dot(c, Vector2(bx, surface + 1), 2 + phase * 9, col[1])

## Geyser Field: the pit blows its top in the gaps between platforms. Purely drawing.
static func paint_geysers(c: CanvasItem, game, surface: float) -> void:
	for k in game.GEYSERS.size():
		var x: float = game.GEYSERS[k]
		var p: int = game.geyser_phase(k)
		if p >= game.GEYSER_BLOW:
			# Erupting: a tall column of spray.
			var rise := minf(1.0, (p - game.GEYSER_BLOW) / 6.0)
			var h := 150.0 * rise
			c.draw_rect(Rect2(x - 14, surface - h, 28, h + 4), Color(0.6, 0.95, 1.0, 0.75))
			c.draw_rect(Rect2(x - 6, surface - h - 10, 12, h + 10), Color("e8faff"))
			for i in 9:
				var q := fmod(game.ticks * 0.05 + i * 0.11, 1.0)
				dot(c, Vector2(x + sin(i * 2.4) * (10 + q * 26), surface - h + q * 40), 4 + (i % 3) * 2, Color(0.9, 1.0, 1.0, 0.8 * (1.0 - q)))
		elif p >= game.GEYSER_WARN:
			# About to blow: bubbles and a flashing mark.
			for i in 5:
				var q := fmod(game.ticks * 0.06 + i * 0.2, 1.0)
				dot(c, Vector2(x - 12 + i * 6, surface - q * 22), 2 + i % 3, Color("e8faff"))
			if int(game.ticks / 5.0) % 2: c.draw_rect(Rect2(x - 14, surface - 3, 28, 3), Color("e8faff"))
		else:
			c.draw_rect(Rect2(x - 12, surface - 2, 24, 2), Color("9fe8e0"))
