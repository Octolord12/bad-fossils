extends RefCounted
## Dino colors earned with story stamps, or with wins for dinos that have no story. They only change how your dino looks.
## game is main.gd.

const SAVE := "user://skins.cfg"
const NAMES := ["Classic", "Midnight", "Gold", "Fossil"]
const BADGES_FOR_FOSSIL := 4
const NEED := [0, 10, 40]        # stamps with that dino
const NEED_WINS := [0, 5, 20]    # rounds won as the Ptero or Spino, who have no story
## Shadow, body and highlight for each new color.
const RAMPS := {
	1: [Color("1c1238"), Color("5b3fa6"), Color("b9a2ff")],
	2: [Color("5a3506"), Color("e0a21c"), Color("fff0a0")],
	3: [Color("5c4a3d"), Color("d8c7a6"), Color("fffbe8")],
}

# Which color is chosen for each dino, and repainted sprite sheets kept for reuse.
var game
var chosen := [0, 0, 0, 0, 0, 0]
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
	if skin == 3: return game.badges.got.size() >= BADGES_FOR_FOSSIL   # earned with badges, not stamps
	if d >= 4: return int(game.badges.dino_wins.get(d, 0)) >= NEED_WINS[skin]
	return game.story.stamp_count(d) >= NEED[skin]

## The color this dino wears. Falls back to classic if the stamps are gone.
func current(d: int) -> int:
	return chosen[d] if d < chosen.size() and open(d, chosen[d]) else 0

# Is any new color earned?
func any_open(d: int) -> bool:
	return open(d, 1) or open(d, 3)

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
	var key := d * 10 + skin
	if not cache.has(key): cache[key] = _paint(base, skin)
	return cache[key]

## Repaints the colored hide and leaves outlines, teeth, horns and spikes alone.
func _paint(base: Texture2D, skin: int) -> Texture2D:
	# Get the picture's pixels as raw numbers: red, green, blue, see-through, over and over.
	var img := base.get_image()
	if img.is_compressed(): img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var data := img.get_data()
	var lo := 1.0
	var hi := 0.0
	var hide := PackedInt32Array()
	# First pass: find the colored hide pixels and how dark and light they get.
	for i in range(0, data.size(), 4):
		if data[i + 3] == 0: continue
		var top: int = maxi(data[i], maxi(data[i + 1], data[i + 2]))
		var low: int = mini(data[i], mini(data[i + 1], data[i + 2]))
		if top < 40 or (top - low) * 100 < top * 45: continue    # outline, or pale bone
		var l := (data[i] * 0.3 + data[i + 1] * 0.59 + data[i + 2] * 0.11) / 255.0
		lo = minf(lo, l)
		hi = maxf(hi, l)
		hide.append(i)
	# Second pass: swap each of those for the matching shade of the new color.
	var ramp: Array = RAMPS[skin]
	for i in hide:
		var l := (data[i] * 0.3 + data[i + 1] * 0.59 + data[i + 2] * 0.11) / 255.0
		var t := clampf((l - lo) / maxf(0.01, (hi - lo) * 0.85), 0.0, 1.0)
		var c: Color = ramp[0].lerp(ramp[1], t * 2.0) if t < 0.5 else ramp[1].lerp(ramp[2], t * 2.0 - 1.0)
		data[i] = c.r8
		data[i + 1] = c.g8
		data[i + 2] = c.b8
	return ImageTexture.create_from_image(Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data))

# ---------------------------------------------------------------- the button

var buttons := {}      # dino -> where its color button was painted this frame

## Sits at the top of a dino's card. Before anything is unlocked it shows the progress.
func paint_button(c: CanvasItem, d: int, card: Rect2) -> void:
	if d >= chosen.size(): return
	var r := Rect2(card.position.x + 6, card.position.y + 6, card.size.x - 12, 20)
	var x := r.get_center().x
	if not any_open(d):
		var tally := "Wins %d/%d" % [game.badges.dino_wins.get(d, 0), NEED_WINS[1]] if d >= 4 else "Stamps %d/%d" % [game.story.stamp_count(d), NEED[1]]
		game._text(c, tally, Vector2(x, r.position.y + 14), 8, Color("8d7a9e"), 1, game.font)
		return
	buttons[d] = r
	c.draw_rect(r, Color("3a2a52"))
	c.draw_rect(r, game.HOT, false, 1.0)
	game._text(c, "Color: " + NAMES[current(d)], Vector2(x, r.position.y + 14), 8, game.CREAM, 1, game.font)

## A click or tap on a color button. True if it was one.
func tap(p: Vector2) -> bool:
	for d in buttons:
		if buttons[d].grow(3).has_point(p):
			cycle(d)
			return true
	return false
