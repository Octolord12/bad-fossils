class_name Maps
## The four arenas: what makes each one play differently, and how it looks.

## sink: how fast the pit swallows. grip: how quickly a dino starts and stops on a platform.
## bombs: seconds before things start falling. often: smaller means they fall more often.
const LIST := [
	{name = "Tar Pit", blurb = "The classic", pit = "tar", sink = 1.0, grip = 0.55, bombs = 27, often = 1.0, wear = false, sway = 0.0},
	{name = "Volcano", blurb = "Lava bombs", pit = "lava", sink = 1.25, grip = 0.55, bombs = 8, often = 0.75, wear = false, sway = 0.0},
	{name = "Ice Lake", blurb = "Slippery, cracking", pit = "icy water", sink = 1.0, grip = 0.12, bombs = 27, often = 1.0, wear = true, sway = 0.0},
	{name = "Jungle", blurb = "Swaying branches", pit = "swamp", sink = 0.9, grip = 0.55, bombs = 27, often = 1.0, wear = false, sway = 18.0},
]
# To change how an arena plays, edit its row above. To change how it looks, edit the code below.
const LADDER := [0, 2, 0, 3, 1]     # which arena each arcade ladder fight is in

## pit colour, its bright edge, its dark streaks
const PIT := [
	[Color("1c1026"), Color("4a3768"), Color("35264f")],
	[Color("c2361f"), Color("ffc45a"), Color("e8602c")],
	[Color("14365c"), Color("bfeaff"), Color("2a5d8c")],
	[Color("1e3320"), Color("7a9a3a"), Color("35532c")],
]
# Particle colors for splashes, one pair per arena.
const SPLASH := [
	[Color("3a2a52"), Color("6b5490")],
	[Color("e8602c"), Color("ffc45a")],
	[Color("7fc4e8"), Color("e8faff")],
	[Color("4d7030"), Color("9ab84a")],
]
# Color tints that recolor the same art for Volcano, Ice Lake and Jungle.
const WARM := Color(1.15, 0.62, 0.5)
const COLD := Color(0.65, 0.9, 1.35)
const LEAFY := Color(0.62, 1.05, 0.7)

# Draws the sky, fading to the doom sky as the end gets close. m is the arena number.
static func paint_back(c: CanvasItem, game, m: int, d: float) -> void:
	var tint: Color = [Color.WHITE, WARM, COLD, LEAFY][m]
	c.draw_rect(Rect2(-40, -40, 720, 440), Color("22183e"))
	c.draw_texture(game.art.sky_dusk, Vector2.ZERO, tint)
	c.draw_texture(game.art.sky_doom, Vector2.ZERO, Color(1, 1, 1, smoothstep(0.45, 0.95, d)))

# Draws the far background of each arena.
static func paint_scenery(c: CanvasItem, game, m: int) -> void:
	var t: int = game.ticks
	match m:
		# Tar Pit: mountains and jungle.
		0:
			c.draw_texture(game.art.mountains, Vector2.ZERO)
			c.draw_texture(game.art.jungle, Vector2.ZERO)
		# Volcano: the mountain, lava streams and rising smoke.
		1:
			c.draw_texture(game.art.mountains, Vector2.ZERO, WARM)
			c.draw_colored_polygon(PackedVector2Array([Vector2(90, 298), Vector2(262, 128), Vector2(310, 128), Vector2(500, 298)]), Color("3a1a24"))
			c.draw_rect(Rect2(262, 124, 48, 6), Color("ffc45a"))
			for i in 3:
				var x := 270.0 + i * 14
				c.draw_rect(Rect2(x, 128, 6, 30 + i * 22 % 50 + sin(t * 0.05 + i) * 6), Color("e8602c"))
			for i in 8:
				var p := fmod(t * 0.004 + i * 0.125, 1.0)
				c.draw_circle(Vector2(286 + sin(i * 2.0 + p * 4) * 24 + p * 50, 122 - p * 110), 5 + p * 16, Color(0.16, 0.09, 0.12, 0.55 * (1.0 - p)))
		# Ice Lake: icy peaks and falling snow.
		2:
			c.draw_texture(game.art.mountains, Vector2.ZERO, COLD)
			for i in 7:
				var x := i * 108.0 - 30
				var h := 46.0 + (i * 37) % 50
				c.draw_colored_polygon(PackedVector2Array([Vector2(x, 298), Vector2(x + 40, 298 - h), Vector2(x + 90, 298)]), Color("6f9cc4"))
				c.draw_colored_polygon(PackedVector2Array([Vector2(x + 26, 298 - h * 0.65), Vector2(x + 40, 298 - h), Vector2(x + 58, 298 - h * 0.65)]), Color("e8faff"))
			for i in 40:
				var x := fmod(i * 83.0 + sin(t * 0.02 + i) * 14 + 640, 640.0)
				var y := fmod(i * 47.0 + t * (0.4 + (i % 3) * 0.2), 296.0)
				c.draw_rect(Rect2(roundf(x), roundf(y), 2, 2), Color(1, 1, 1, 0.75))
		# Jungle: hanging vines and leaves.
		3:
			c.draw_texture(game.art.mountains, Vector2.ZERO, LEAFY)
			c.draw_texture(game.art.jungle, Vector2.ZERO, LEAFY)
			for i in 11:
				var x := i * 64.0 + 14
				var length := 30.0 + (i * 53) % 70
				var lean := sin(t * 0.02 + i) * 6
				c.draw_line(Vector2(x, 0), Vector2(x + lean, length), Color("2f4a26"), 3)
				c.draw_rect(Rect2(x + lean - 4, length - 3, 8, 6), Color("5c8a34"))
			for i in 14:
				c.draw_circle(Vector2(i * 50.0, -8 + (i * 7) % 16), 30, Color("1f3a1e"))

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
			for i in int(r.w / 34):
				c.draw_rect(Rect2(x + 12 + i * 34, y + 10, 18, 2), Color("4a2c1c"))
			for side in [x + 4, x + r.w - 4]:
				c.draw_circle(Vector2(side, y + 14), 9, Color("3f6a2a"))
				c.draw_circle(Vector2(side + 7, y + 18), 7, Color("5c8a34"))

# Draws the pit: the liquid, its moving edge, streaks and bubbles.
static func paint_pit(c: CanvasItem, game, m: int, surface: float) -> void:
	var t: int = game.ticks
	var col: Array = PIT[m]
	c.draw_rect(Rect2(-40, surface, 720, 100), col[0])
	for x in range(-8, 648, 8):
		var up := 2.0 if sin(x * 0.045 + t * 0.03) > 0.25 else 0.0
		c.draw_rect(Rect2(x, surface - up, 8, 2 + up), col[1])
	for i in 14:
		var x := fmod(i * 97.0 + t * (0.1 + (i % 3) * 0.06), 680.0) - 20
		c.draw_rect(Rect2(roundf(x), 310 + (i * 17) % 44, 18 + (i % 4) * 10, 2), col[2])
	if m == 2: return     # nothing bubbles up through ice water
	for i in 6:
		var phase := fmod(t * 0.012 + i * 0.37, 1.0)
		var bx := 60 + fmod(i * 191.0 + floorf(t * 0.012 + i * 0.37) * 73.0, 530.0)
		if phase < 0.5: c.draw_circle(Vector2(bx, surface + 1), 2 + phase * 9, col[1])
