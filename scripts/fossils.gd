extends RefCounted
## The fossil record: a beaten dino stays in that arena's pit as a fossil, right where it fell,
## and is still there next time you play. It is only a picture, so it never changes a fight.
## game is main.gd.

const SAVE := "user://fossils.cfg"
const KEEP := 4               # fossils per arena. The oldest goes first
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const LAST_FRAME := 43        # lying flat, the end of the falling-over animation

var game
var list := []                # {map, dino, x, face, day}, oldest first

# Runs when the game opens: dig up the saved ones.
func _init(g) -> void:
	game = g
	var f := ConfigFile.new()
	if f.load(SAVE) == OK: list = f.get_value("fossils", "list", [])

## Called when a round ends with a dino down.
func bury(f: Fighter) -> void:
	if game.demo or game.tutorial.active: return
	var here := list.filter(func(b): return b.map == game.map)
	if here.size() >= KEEP: list.erase(here.pop_front())
	var now := Time.get_date_dict_from_system()
	list.append({map = game.map, dino = f.dino, x = _free_spot(f.position.x, here), face = f.face, day = "%s %d" % [MONTHS[now.month - 1], now.day]})
	var file := ConfigFile.new()
	file.set_value("fossils", "list", list)
	file.save(SAVE)

# The closest place to x that is not on top of another fossil.
func _free_spot(x: float, here: Array) -> float:
	x = clampf(x, 60.0, 580.0)
	for off in range(0, 520, 10):
		for spot: float in [x - off, x + off]:
			if spot < 60.0 or spot > 580.0: continue
			if not here.any(func(b): return absf(b.x - spot) < 100.0): return spot
	return x

# Draws the fossils lying in the pit. Their names show before the fight starts.
func paint(c: CanvasItem) -> void:
	if not game.mode in ["map", "intro", "fight", "impact", "result", "paused"] or game.tutorial.active: return
	for b in list:
		if b.map != game.map: continue
		var key: int = b.dino * 10 + 3     # the bone-colored sheet, shared with skins.gd
		if not game.skins.cache.has(key): game.skins.cache[key] = game.skins._paint(game.art[Tuning.DINOS[b.dino].art + "1"], 3)
		c.draw_set_transform(Vector2(b.x, 346), 0, Vector2(b.face, 1))
		c.draw_texture_rect_region(game.skins.cache[key], Rect2(-62, -65, 128, 66), Rect2((LAST_FRAME % 8) * 128, int(LAST_FRAME / 8.0) * 66, 128, 66), Color(1, 1, 1, 0.55))
		c.draw_set_transform(Vector2.ZERO)
		if game.mode == "intro": game._text(c, "%s, %s" % [Tuning.DINOS[b.dino].name, b.day], Vector2(b.x, 357), 8, game.CREAM, 1, game.font)
