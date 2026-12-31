extends RefCounted
## The Records page behind the badges: how every dino has done for you, and your personal bests.
## Like the badges it only counts fights against the computer. game is main.gd.

const SAVE := "user://records.cfg"

var game
var beaten := {}         # dino number -> rounds you won against it
var most_bones := 0      # the most bones you ever carried
var fastest := 0         # your quickest win, in ticks (0 = none yet)
var combo := 0           # hits in your best combo
var fought := 0          # ticks spent fighting

func _init(g) -> void:
	game = g
	var f := ConfigFile.new()
	if f.load(SAVE) != OK: return
	beaten = f.get_value("records", "beaten", {})
	most_bones = int(f.get_value("records", "bones", 0))
	fastest = int(f.get_value("records", "fastest", 0))
	combo = int(f.get_value("records", "combo", 0))
	fought = int(f.get_value("records", "fought", 0))

func _save() -> void:
	var f := ConfigFile.new()
	f.set_value("records", "beaten", beaten)
	f.set_value("records", "bones", most_bones)
	f.set_value("records", "fastest", fastest)
	f.set_value("records", "combo", combo)
	f.set_value("records", "fought", fought)
	f.save(SAVE)

## Called once after every round that counts. bones is the most you carried in it.
func note(won: bool, bones: int) -> void:
	most_bones = maxi(most_bones, bones)
	combo = maxi(combo, int(game.best_combo[0]))
	fought += game.fight_ticks
	if won and not game.deep.active:
		var foe: int = game.fighters[1].dino
		beaten[foe] = beaten.get(foe, 0) + 1
		if fastest == 0 or game.fight_ticks < fastest: fastest = game.fight_ticks
	_save()

func _time() -> String:
	var minutes := int(fought / 3600.0)
	return "%dm" % minutes if minutes < 60 else "%dh %dm" % [int(minutes / 60.0), minutes % 60]

func paint(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.9))
	game._text(c, "Records", Vector2(320, 34), 32, game.CREAM, 1)
	var b = game.badges
	game._text(c, "Won as", Vector2(250, 58), 16, game.HOT, 2, game.font)
	game._text(c, "Beaten", Vector2(336, 58), 16, game.HOT, 2, game.font)
	var best := 0       # the dino you win with most
	for d in Tuning.DINOS.size():
		if b.dino_wins.get(d, 0) > b.dino_wins.get(best, 0): best = d
	for d in Tuning.DINOS.size():
		var y := 64.0 + d * 35.0
		var top: bool = d == best and b.dino_wins.get(d, 0) > 0
		c.draw_rect(Rect2(16, y, 328, 32), Color("3a2a52") if top else Color("241a34"))
		game._dino(c, game.skins.sheet(d), 14, Vector2(50, y + 30), 0.42, 1)
		game._text(c, game.card_name(d), Vector2(86, y + 22), 16, game.HOT if top else game.CREAM)
		game._text(c, str(b.dino_wins.get(d, 0)), Vector2(250, y + 22), 16, game.TEAM[0], 2)
		game._text(c, str(beaten.get(d, 0)), Vector2(336, y + 22), 16, game.CREAM, 2)
	var rows := [
		["Rounds won", str(b.won_total)], ["Rounds lost", str(b.lost_total)], ["Best win streak", str(b.best_streak)],
		["Most bones", str(most_bones)], ["Best combo", str(combo)], ["Fastest win", "%d sec" % ceili(fastest / 60.0) if fastest > 0 else "-"],
		["Fastest ladder", "%d sec" % int(b.ladder_best / 60.0) if b.ladder_best > 0 else "-"], ["Survival", str(game.survival.best)],
		["Hunts in a row", str(game.hunt.best)], ["Time fighting", _time()],
	]
	for i in rows.size():
		var y := 64.0 + i * 24.5
		if i % 2 == 0: c.draw_rect(Rect2(356, y, 268, 24), Color("241a34"))
		game._text(c, rows[i][0], Vector2(364, y + 18), 16, game.CREAM, 0, game.font)
		game._text(c, rows[i][1], Vector2(616, y + 18), 16, game.HOT, 2)
	game._button(c, Rect2(16, 318, 120, 28), "Badges", game.pick == 0)
	if game.deep.open():
		game._button(c, Rect2(424, 318, 200, 28), "Fight the deep", game.pick == 1)
		if not game.phone: game._button(c, Rect2(180, 318, 200, 28), "Bring a friend", game.pick == 2)
