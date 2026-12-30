extends RefCounted
## Badges: twenty-four things to earn while you play. game is main.gd.
## Only your own dino counts, and only against the computer.

const SAVE := "user://badges.cfg"
const LIST := [
	{id = "win", name = "First blood", how = "Win a fight"},
	{id = "apex", name = "Apex", how = "Grow to full size"},
	{id = "gold", name = "Golden tooth", how = "Eat a golden bone"},
	{id = "tar", name = "Tar walker", how = "Burst out of the pit"},
	{id = "arm", name = "Bone arm", how = "Land 10 throws"},
	{id = "heavy", name = "Heavyweight", how = "Carry 12 bones"},
	{id = "herd", name = "Full herd", how = "Win with all 6 dinos"},
	{id = "sky", name = "Sky watcher", how = "Win as the rock lands"},
	{id = "boss", name = "Pit boss", how = "Beat the arcade ladder"},
	{id = "live", name = "Survivor", how = "Beat 5 in survival"},
	{id = "habit", name = "Regular", how = "3 day daily streak"},
	{id = "tale", name = "Storyteller", how = "Earn 10 story stamps"},
	{id = "flaw", name = "Untouchable", how = "Win without being hit"},
	{id = "combo", name = "Combo king", how = "Land a 3 hit combo"},
	{id = "tour", name = "World tour", how = "Win on all 6 arenas"},
	{id = "slay", name = "Giant slayer", how = "Win a pack hunt"},
	{id = "big", name = "Big game", how = "Win 5 hunts in a row"},
	{id = "bend", name = "Rule bender", how = "Win with 5 match rules"},
	{id = "ball", name = "Striker", how = "Win at egg ball"},
	{id = "clean", name = "Clean sheet", how = "Win egg ball 5 to 0"},
	{id = "twins", name = "Twins!", how = "Hatch a golden egg"},
	{id = "dig", name = "Bone finder", how = "Dig up half a dino or more"},
	{id = "hall", name = "Curator", how = "All 6 in the museum at 80%"},
	{id = "end", name = "The end", how = "Finish a whole story"},
]

var game
var got := {}                 # badge id -> true once earned
var throws := 0               # thrown bones that hit
var herd := 0                 # one bit for each dino you have won with
var was_stuck := false
var toast := ""               # name of the badge just earned
var toast_until := 0
var won_total := 0            # rounds won and lost against the computer, ever
var lost_total := 0
var streak := 0               # wins in a row right now
var best_streak := 0
var bent := 0                 # one bit for each match rule you have won with
var tour := 0                 # one bit for each arena you have won on
var dino_wins := {}           # dino number -> rounds won with it
var ladder_ticks := 0         # fighting time of the ladder run in progress
var ladder_best := 0          # fastest full run, in ticks (0 = none yet)

# Runs when the game opens: load what was earned before.
func _init(g) -> void:
	game = g
	var f := ConfigFile.new()
	if f.load(SAVE) != OK: return
	for b in LIST:
		if f.get_value("got", b.id, false): got[b.id] = true
	throws = int(f.get_value("count", "throws", 0))
	herd = int(f.get_value("count", "herd", 0))
	bent = int(f.get_value("count", "bent", 0))
	tour = int(f.get_value("count", "tour", 0))
	won_total = int(f.get_value("record", "won", 0))
	lost_total = int(f.get_value("record", "lost", 0))
	dino_wins = f.get_value("record", "dinos", {})
	ladder_best = int(f.get_value("record", "ladder", 0))
	streak = int(f.get_value("record", "streak", 0))
	best_streak = int(f.get_value("record", "best", 0))

# Do this match's feats count?
func counting() -> bool:
	return game.vs_cpu and not (game.online or game.demo or game.tutorial.active)

func save() -> void:
	var f := ConfigFile.new()
	for id in got: f.set_value("got", id, true)
	f.set_value("count", "throws", throws)
	f.set_value("count", "herd", herd)
	f.set_value("count", "bent", bent)
	f.set_value("count", "tour", tour)
	f.set_value("record", "won", won_total)
	f.set_value("record", "lost", lost_total)
	f.set_value("record", "dinos", dino_wins)
	f.set_value("record", "ladder", ladder_best)
	f.set_value("record", "streak", streak)
	f.set_value("record", "best", best_streak)
	f.save(SAVE)

# Hands out a badge the first time.
func earn(id: String) -> void:
	if counting(): grant(id)

# The same, for things that are not fights.
func grant(id: String) -> void:
	if got.has(id): return
	got[id] = true
	for b in LIST:
		if b.id == id: toast = b.name
	toast_until = game.ticks + 180
	Sfx.play("grow", 1.6)
	save()

## Called every tick of a fight.
func watch() -> void:
	if not counting(): return
	var me: Fighter = game.fighters[0]
	if me.size >= 2: earn("apex")
	if me.bones >= 12: earn("heavy")
	var stuck := me.stuck()
	if was_stuck and not stuck and me.state != "dead" and not me.in_tar(): earn("tar")
	if me.state != "dead": was_stuck = stuck or (was_stuck and me.in_tar())
	else: was_stuck = false

# One of your thrown bones hit.
func threw() -> void:
	if not counting(): return
	throws += 1
	save()
	if throws >= 10: earn("arm")

# Keeps the lifetime record: rounds won and lost, and the longest run of wins.
func record(won: bool) -> void:
	if game.winner < 0: return
	if won:
		won_total += 1
		var d: int = game.fighters[0].dino
		dino_wins[d] = dino_wins.get(d, 0) + 1
		streak += 1
		best_streak = maxi(best_streak, streak)
	else:
		lost_total += 1
		streak = 0
	save()

## Adds up the fighting time of a ladder run and keeps the fastest full run.
func ladder(won: bool) -> void:
	if game.rung < 0 or not counting(): return
	if game.rung == 0: ladder_ticks = 0
	ladder_ticks += game.fight_ticks
	if won and game.rung == game.RUNGS.size() - 1 and (ladder_best == 0 or ladder_ticks < ladder_best):
		ladder_best = ladder_ticks
		save()

## Called once when a round is decided.
func finish(won: bool) -> void:
	was_stuck = false
	if not counting(): return
	record(won)
	if game.best_combo[0] >= 3: earn("combo")
	if not won: return
	earn("win")
	herd |= 1 << game.fighters[0].dino
	save()
	if herd == (1 << Tuning.DINOS.size()) - 1: earn("herd")
	tour |= 1 << game.map
	if game.rules.now > 0: bent |= 1 << game.rules.now
	save()
	if _ones(bent) >= 5: earn("bend")
	if game.ball.on():
		earn("ball")
		if game.ball.goals[0] == game.ball.GOALS and game.ball.goals[1] == 0: earn("clean")
	if tour == 63: earn("tour")   # all six arenas
	if not game.touched[0] and not game.ball.on(): earn("flaw")
	if game.fight_ticks >= game.limit: earn("sky")
	if game.rung == game.RUNGS.size() - 1: earn("boss")
	if game.survival.active and game.survival.beaten() >= 5: earn("live")
	if game.daily.active and game.daily.streak >= 3: earn("habit")
	var stamps := 0
	for d in 6: stamps += game.story.stamp_count(d)
	if stamps >= 10: earn("tale")

# The little banner when you earn one.
func paint_toast(c: CanvasItem) -> void:
	if game.ticks >= toast_until: return
	c.draw_rect(Rect2(200, 330, 240, 22), Color(0.11, 0.06, 0.15, 0.9))
	c.draw_rect(Rect2(200, 330, 240, 22), game.HOT, false, 1.0)
	game._text(c, "Badge: " + toast, Vector2(320, 346), 16, game.HOT, 1)

## How far along a counting badge is, shown until you earn it.
func progress(id: String) -> String:
	match id:
		"arm": return "%d/10" % mini(throws, 10)
		"herd": return "%d/6" % _ones(herd)
		"live": return "%d/5" % mini(game.survival.best, 5)
		"bend": return "%d/5" % _ones(bent)
		"big": return "%d/5" % mini(game.hunt.best, 5)
		"tour": return "%d/6" % _ones(tour)
		"hall": return "%d/6" % game.dig.kept.values().filter(func(k): return int(k.pct) >= 80).size()
		"end": return "%d/40" % mini(game.story.done.max(), 40)
		"tale":
			var stamps := 0
			for d in 6: stamps += game.story.stamp_count(d)
			return "%d/10" % mini(stamps, 10)
	return ""

# Counts the switched-on bits in a number.
func _ones(bits: int) -> int:
	var n := 0
	for i in 16: n += (bits >> i) & 1
	return n

# The Badges screen.
func paint(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.9))
	game._text(c, "Badges %d/%d" % [got.size(), LIST.size()], Vector2(320, 40), 32, game.CREAM, 1)
	var note := "Fossil dino color unlocked! Press the color button on your dino." if got.size() >= game.skins.BADGES_FOR_FOSSIL else "Earn %d badges to unlock the Fossil dino color" % game.skins.BADGES_FOR_FOSSIL
	game._text(c, note, Vector2(320, 53), 8, game.HOT, 1, game.font)
	for i in LIST.size():
		var r := Rect2(16 + (i % 3) * 206, 57 + int(i / 3.0) * 32, 196, 30)
		var on := got.has(LIST[i].id)
		c.draw_rect(r, Color("3a2a52") if on else Color("241a34"))
		if on: c.draw_rect(r, game.HOT, false, 2.0)
		game._text(c, LIST[i].name, r.position + Vector2(36, 15), 16, game.HOT if on else Color("b9a9cc"), 0)
		game._text(c, LIST[i].how, r.position + Vector2(8, 26), 8, game.CREAM if on else Color("b9a9cc"), 0, game.font)
		if not on: game._text(c, progress(LIST[i].id), r.position + Vector2(190, 26), 8, game.HOT, 2, game.font)
	for i in LIST.size():
		c.draw_texture(game.art.bone, Vector2(24 + (i % 3) * 206, 59 + int(i / 3.0) * 32), Color.WHITE if got.has(LIST[i].id) else Color(0.3, 0.25, 0.4))
	game._button(c, Rect2(24, 318, 120, 28), "Back", true)
	game._text(c, "Rounds won %d  lost %d" % [won_total, lost_total], Vector2(616, 328), 16, game.CREAM, 2)
	game._text(c, "Best win streak %d" % best_streak, Vector2(616, 348), 16, game.HOT, 2)
