extends RefCounted
## Brawl: the match rule where two more dinos join in and everyone fights everyone.
## Last one standing wins, or the heaviest when the asteroid lands. game is main.gd.

const SPOTS := [70.0, 570.0, 270.0, 370.0]
const COLORS := [Color("3fb08f"), Color("e6cf9e"), Color("b9a2ff"), Color("ffc45a")]
const PLACES := ["1st", "2nd", "3rd", "4th"]

var game
var champion := -1            # who won, or -1 for nobody
var place := 0                # where player 1 finished, 0 for first
var last_down: Fighter        # the latest dino to go out, so the replay knows where to look

func _init(g) -> void:
	game = g

func on() -> bool:
	return game.rules.now == game.rules.BRAWL and game.fighters.size() == 4

## Runs at the start of the round: bring in the two extra dinos.
func setup() -> void:
	champion = -1
	place = 0
	last_down = null
	for i in [2, 3]:
		var f := Fighter.new()
		f.z_index = 10 + i
		game.world.add_child(f)
		f.dino = randi() % Tuning.DINOS.size()
		f.setup(game, i, SPOTS[i])
		f.face = 1 if i == 2 else -1
		f.tex = _painted(f.dino, i - 1)
		game.cpus[i].level = game.level
		game.fighters.append(f)
	for i in 2: game.fighters[i].position = Vector2(SPOTS[i], game.floor_at(SPOTS[i]))
	_aim()
	game.drop_bone(Vector2(200, 40), Vector2.ZERO, -1)
	game.drop_bone(Vector2(440, 40), Vector2.ZERO, -1)

# The purple and gold sheets, painted once and kept.
func _painted(dino: int, skin: int) -> Texture2D:
	var key := dino * 10 + skin
	if not game.skins.cache.has(key): game.skins.cache[key] = game.skins._paint(game.art[Tuning.DINOS[dino].art + "1"], skin)
	return game.skins.cache[key]

func alive() -> Array:
	return game.fighters.filter(func(f: Fighter): return f.state != "dead")

# Everybody faces and chases whoever is closest. Nobody turns in the middle of a move.
func _aim() -> void:
	for f: Fighter in game.fighters:
		if f.foe != null and f.foe.state != "dead" and f.state != "free": continue
		var near := 9999.0
		for o: Fighter in game.fighters:
			var d := absf(o.position.x - f.position.x)
			# The one it already fights counts as a little closer, so it does not dither.
			if o == f.foe: d -= 40.0
			if o != f and o.state != "dead" and d < near:
				near = d
				f.foe = o

## Called every tick of a fight.
func tick() -> void:
	_aim()
	if game.fight_ticks % 300 == 0: game.drop_bone(Vector2(game.rng.randf_range(80.0, 560.0), -8.0), Vector2.ZERO, -1)
	for f: Fighter in game.fighters:
		if f.state == "dead" and f.t == 0: last_down = f
	var up := alive()
	var me: Fighter = game.fighters[0]
	var watching: bool = game.demo or not game.vs_cpu     # two players: play on until one dino is left
	if up.size() <= 1:
		champion = up[0].id if up.size() == 1 else -1
		if champion != 0: place = 1
		_over("Last one standing")
	elif me.state == "dead" and not watching:
		place = up.size()
		_over("%d dinos outlasted you" % up.size())
	elif game.fight_ticks >= game.limit: _landed(up)

# Time is up: the heaviest one still standing wins.
func _landed(up: Array) -> void:
	up.sort_custom(func(a: Fighter, b: Fighter): return a.bones > b.bones)
	champion = up[0].id if up[0].bones > up[1].bones else -1
	place = up.filter(func(f: Fighter): return f.bones > game.fighters[0].bones).size() if game.fighters[0].state != "dead" else up.size()
	game.winner = _side()
	game.reason = "Heaviest with %d bones" % up[0].bones if champion >= 0 else "A tie. All extinct."
	Sfx.music(false)
	Sfx.play("impact")
	game.shake = 26.0
	game.set_mode("impact")

func _over(why: String) -> void:
	game.winner = _side()
	game.reason = why
	game.finishing = game.FINISH_TICKS
	game.replay.mark()

# The rest of the game only knows two sides: 0 is player 1, and 1 is anybody else.
func _side() -> int:
	if champion == 0: return 0
	return -1 if champion < 0 and place == 0 else 1

func name_of(i: int) -> String:
	if i == 0 and not game.demo: return "Player 1"
	if i == 1 and not game.vs_cpu and not game.demo: return "Player 2"
	return Tuning.DINOS[game.fighters[i].dino].name

## Four small score cards along the top, two on each side of the clock.
func paint_hud(c: CanvasItem) -> void:
	for f: Fighter in game.fighters:
		var i: int = f.id
		var x: float = [8.0, 516.0, 136.0, 388.0][i]
		var out := f.state == "dead"
		var col: Color = Color("6d5f80") if out else COLORS[i]
		game._text(c, name_of(i), Vector2(x, 16), 8, col, 0, game.font)
		if out:
			game._text(c, "Out", Vector2(x, 38), 16, col)
			continue
		c.draw_texture(game.art.bone, Vector2(x, 23))
		game._text(c, str(f.bones), Vector2(x + 26, 38), 16, Color("ff5a36") if f.bones == 1 else game.CREAM)
		c.draw_rect(Rect2(x - 2, 44, 116, 9), game.DARK)
		c.draw_rect(Rect2(x, 46, roundf(56.0 * minf(1.0, f.crack / 100.0)) * 2.0, 5), Color("ff5a36") if f.crack > 60 else game.HOT)

func paint_result(c: CanvasItem) -> void:
	var won: bool = champion == 0
	var head := "Nobody wins"
	if champion >= 0: head = name_of(champion) + " wins the brawl"
	elif place > 0: head = "You came " + PLACES[place]
	c.draw_rect(Rect2(0, 92, 640, 152), Color(0.11, 0.06, 0.15, 0.85))
	game._text(c, head, Vector2(320, 134), 32, COLORS[champion] if champion >= 0 else game.HOT, 1)
	game._text(c, game.reason, Vector2(320, 164), 16, game.CREAM, 1)
	if champion > 0 and game.vs_cpu and not game.demo: game._text(c, "You came " + PLACES[mini(place, 3)], Vector2(320, 182), 8, game.HOT, 1, game.font)
	elif won and not game.touched[0]: game._text(c, "Flawless!", Vector2(320, 182), 8, game.HOT, 1, game.font)
	game._buttons(c, ["Brawl again", "Menu"], 214, true)
