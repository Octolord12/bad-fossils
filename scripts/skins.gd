extends RefCounted
## Dino colors earned with story stamps, or with wins as the Ptero, the Spino or the Parasaur. They only change how your dino looks.
## game is main.gd.

const SAVE := "user://skins.cfg"
const NAMES := ["Classic", "Midnight", "Gold", "Fossil", "Bones", "Deep"]
const BONES := 4
const DEEP := 5
const BADGES_FOR_FOSSIL := 4
const NEED := [0, 10, 40]        # stamps with that dino
const NEED_WINS := [0, 5, 20]    # rounds won as the Ptero, Spino or Parasaur
## Shadow, body and highlight for each new color.
const RAMPS := {
	1: [Color("1c1238"), Color("5b3fa6"), Color("b9a2ff")],
	2: [Color("5a3506"), Color("e0a21c"), Color("fff0a0")],
	5: [Color("0a1838"), Color("1b62a8"), Color("7df3ff")],
	3: [Color("5c4a3d"), Color("d8c7a6"), Color("fffbe8")],
}

# Which color is chosen for each dino, and repainted sprite sheets kept for reuse.
var game
var chosen := [0, 0, 0, 0, 0, 0, 0]
var cache := {}

# Runs when the game opens: load the chosen colors.
func _init(g) -> void:
	game = g
	var f := ConfigFile.new()
	if f.load(SAVE) != OK: return
	for i in chosen.size(): chosen[i] = clampi(int(f.get_value("skins", "dino%d" % i, 0)), 0, NAMES.size() - 1)

# Has this color been earned for this dino?
func open(d: int, skin: int) -> bool:
	if d >= chosen.size(): return false
	if skin == BONES: return game.night.beat.has(d)     # beaten in the museum after hours
	if skin == DEEP: return game.deep.beaten
	if skin == 3: return game.badges.got.size() >= BADGES_FOR_FOSSIL   # earned with badges, not stamps
	if d >= 4 and int(game.badges.dino_wins.get(d, 0)) >= NEED_WINS[skin]: return true
	return game.story.stamp_count(d) >= NEED[skin]

## The color this dino wears. Falls back to classic if the stamps are gone.
func current(d: int) -> int:
	return chosen[d] if d < chosen.size() and open(d, chosen[d]) else 0

# Is any new color earned?
func any_open(d: int) -> bool:
	return open(d, 1) or open(d, 3) or open(d, BONES) or open(d, DEEP)

# Switches to the next earned color and saves the choice.
func cycle(d: int) -> void:
	if not any_open(d): return
	var at := current(d)
	for i in NAMES.size():
		at = (at + 1) % NAMES.size()
		if open(d, at): break
	chosen[d] = at
	var f := ConfigFile.new()
	for i in chosen.size(): f.set_value("skins", "dino%d" % i, chosen[i])
	f.save(SAVE)
	Sfx.play("grow", 1.3)

## The sprite sheet for your dino in the color you picked.
func sheet(d: int) -> Texture2D:
	var skin := current(d)
	var base: Texture2D = game.art[Tuning.DINOS[d].art + "1"]
	if skin == 0: return base
	if skin == BONES: return game.art[Tuning.DINOS[d].art + "_bones"]
	var key := d * 10 + skin
	if not cache.has(key): cache[key] = _paint(base, skin)
	return cache[key]

## Repaints the colored hide and leaves outlines, teeth, horns and spikes alone.
## A sheet has 400,000 pixels but only about ten colors, so each color is worked out just once.
func _paint(base: Texture2D, skin: int) -> Texture2D:
	var img := base.get_image()
	if img.is_compressed(): img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var wide := img.get_width()
	# The whole picture as numbers, one for each pixel.
	var data := img.get_data().to_int32_array()
	# First pass: for each hide color, list the pixels that have it. Only the part of each
	# frame with something in it is looked at. A color that isn't hide gets no list.
	var piles := {}
	var last := 0       # neighbors mostly share a color, so remember the list used a moment ago
	var pile = null
	for f in 48:
		var corner := Vector2i(f % 8 * 128, int(f / 8.0) * 66)
		var used := img.get_region(Rect2i(corner, Vector2i(128, 66))).get_used_rect()
		for y in range(corner.y + used.position.y, corner.y + used.end.y):
			var row := y * wide + corner.x
			for i in range(row + used.position.x, row + used.end.x):
				var v := data[i]
				if v != last:
					if not piles.has(v): piles[v] = _new_pile(v)
					last = v
					pile = piles[v]
				if pile != null: pile.append(i)
	# How dark and light the hide gets.
	var lo := 1.0
	var hi := 0.0
	for v: int in piles:
		if piles[v] == null: continue
		lo = minf(lo, _light(v))
		hi = maxf(hi, _light(v))
	# Second pass: swap each hide color for the matching shade of the new one.
	var ramp: Array = RAMPS[skin]
	for v: int in piles:
		if piles[v] == null: continue
		var t := clampf((_light(v) - lo) / maxf(0.01, (hi - lo) * 0.85), 0.0, 1.0)
		var c: Color = ramp[0].lerp(ramp[1], t * 2.0) if t < 0.5 else ramp[1].lerp(ramp[2], t * 2.0 - 1.0)
		var fresh := (v & ~0xffffff) | c.r8 | c.g8 << 8 | c.b8 << 16
		for i: int in piles[v]: data[i] = fresh
	return ImageTexture.create_from_image(Image.create_from_data(wide, img.get_height(), false, Image.FORMAT_RGBA8, data.to_byte_array()))

# How light a pixel is. In each number, red comes first, then green, blue and see-through.
func _light(v: int) -> float:
	return ((v & 255) * 0.3 + (v >> 8 & 255) * 0.59 + (v >> 16 & 255) * 0.11) / 255.0

# An empty list for a hide color, or nothing for a color that stays as it is.
func _new_pile(v: int) -> Variant:
	if _is_hide(v): return []
	return null

# Is this a pixel of colored hide, and not an outline or pale bone?
func _is_hide(v: int) -> bool:
	if v >> 24 & 255 == 0: return false
	var top := maxi(v & 255, maxi(v >> 8 & 255, v >> 16 & 255))
	var low := mini(v & 255, mini(v >> 8 & 255, v >> 16 & 255))
	return top >= 40 and (top - low) * 100 >= top * 37

# ---------------------------------------------------------------- the button

var buttons := {}      # dino -> where its color button was painted this frame

## Sits at the top of a dino's card. Before anything is unlocked it shows the progress.
func paint_button(c: CanvasItem, d: int, card: Rect2) -> void:
	if d >= chosen.size(): return
	var r := Rect2(card.position.x, card.position.y + 3, card.size.x, 20)
	var x := r.get_center().x
	if not any_open(d):
		if d >= 4: game._text(c, "Wins %d/%d" % [game.badges.dino_wins.get(d, 0), NEED_WINS[1]], Vector2(x, r.position.y + 15), 16, Color("a996bb"), 1, game.font)
		else:
			# A little stamp, and how many you have.
			c.draw_rect(Rect2(x - 38, r.position.y + 4, 12, 12), game.TEAM[0], false, 2.0)
			c.draw_rect(Rect2(x - 34, r.position.y + 8, 4, 4), game.TEAM[0])
			game._text(c, "%d/%d" % [game.story.stamp_count(d), NEED[1]], Vector2(x + 10, r.position.y + 15), 16, Color("a996bb"), 1, game.font)
		return
	buttons[d] = r
	c.draw_rect(r, Color("3a2a52"))
	c.draw_rect(r, game.HOT, false, 1.0)
	game._text(c, NAMES[current(d)], Vector2(x, r.position.y + 15), 16, game.CREAM, 1, game.font)

## A click or tap on a color button. True if it was one.
func tap(p: Vector2) -> bool:
	for d in buttons:
		if buttons[d].grow(3).has_point(p):
			cycle(d)
			return true
	return false
