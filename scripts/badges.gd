extends RefCounted
## Badges: forty-eight things to earn while you play. game is main.gd.
## Only your own dino counts, and only against the computer.

const SAVE := "user://badges.cfg"
const LIST := [
	{id = "win", name = "First blood", how = "Win a fight"},
	{id = "apex", name = "Apex", how = "Grow to full size"},
	{id = "gold", name = "Golden tooth", how = "Eat a golden bone"},
	{id = "tar", name = "Tar walker", how = "Burst out of the pit"},
	{id = "arm", name = "Bone arm", how = "Land 10 throws"},
	{id = "heavy", name = "Heavyweight", how = "Carry 12 bones"},
	{id = "herd", name = "Full herd", how = "Win with all 7 dinos"},
	{id = "sky", name = "Sky watcher", how = "Win as the rock lands"},
	{id = "boss", name = "Pit boss", how = "Beat the arcade ladder"},
	{id = "live", name = "Survivor", how = "Beat 5 in survival"},
	{id = "habit", name = "Regular", how = "3 day daily streak"},
	{id = "tale", name = "Storyteller", how = "Earn 10 story stamps"},
	{id = "flaw", name = "Untouchable", how = "Win without being hit"},
	{id = "combo", name = "Combo king", how = "Land a 3 hit combo"},
	{id = "tour", name = "World tour", how = "Win on all 7 arenas"},
	{id = "slay", name = "Giant slayer", how = "Win a pack hunt"},
	{id = "big", name = "Big game", how = "Win 5 hunts in a row"},
	{id = "bend", name = "Rule bender", how = "Win with 5 match rules"},
	{id = "ball", name = "Striker", how = "Win at egg ball"},
	{id = "clean", name = "Clean sheet", how = "Win egg ball 5 to 0"},
	{id = "twins", name = "Twins!", how = "Hatch a golden egg"},
	{id = "dig", name = "Bone finder", how = "Dig up half a dino or more"},
	{id = "hall", name = "Curator", how = "All 7 in the museum at 80%"},
	{id = "end", name = "The end", how = "Finish a whole story"},
	{id = "storm", name = "Storm chaser", how = "Win after a twister ride"},
	{id = "sender", name = "Return to sender", how = "Honk a bone back at them"},
	{id = "watch", name = "Night watch", how = "Beat a museum skeleton"},
	{id = "last", name = "Last one standing", how = "Win a four dino brawl"},
	{id = "eyes", name = "Night eyes", how = "Win with the lights out"},
	{id = "thief", name = "Pickpocket", how = "Win a thief fight"},
	{id = "quick", name = "Fast food", how = "Win in 10 seconds"},
	{id = "back", name = "Comeback", how = "Drop to one bone, then win"},
	{id = "sitter", name = "Babysitter", how = "Win with a baby helping"},
	{id = "wear", name = "Dressed up", how = "Unlock 15 dino colors"},
	{id = "tales", name = "Librarian", how = "Finish three stories"},
	{id = "old", name = "Old bones", how = "Win 100 rounds"},
	{id = "brute", name = "Brute force", how = "Beat the brutal computer"},
	{id = "deep", name = "Big fish", how = "Beat what lives in the deep"},
	{id = "cool", name = "Cool head", how = "Win a hot rock fight"},
	{id = "hat", name = "Party animal", how = "Win a party hat fight"},
	{id = "tall", name = "Tall order", how = "Beat a survival giant"},
	{id = "ten", name = "Long haul", how = "Beat 10 in survival"},
	{id = "row", name = "On a roll", how = "Win 5 rounds in a row"},
	{id = "dawn", name = "Early bird", how = "Win a round at dawn"},
	{id = "glug", name = "Glug", how = "Win by sinking your rival"},
	{id = "small", name = "Small fry", how = "Beat a huge dino when tiny"},
	{id = "moods", name = "Mind reader", how = "Beat all 4 temperaments"},
	{id = "show", name = "Show-off", how = "Earn 40 badges"},
]

const Records := preload("res://scripts/records.gd")

var game
var records: Records
var got := {}                 # badge id -> true once earned
var throws := 0               # thrown bones that hit
var herd := 0                 # one bit for each dino you have won with
var was_stuck := false
var rode := false             # the twister has had you this round
var low := 99                 # the fewest bones you have had this round
var high := 0                 # and the most
var toast := ""               # name of the badge just earned
var toast_until := 0
var won_total := 0            # rounds won and lost against the computer, ever
var lost_total := 0
var streak := 0               # wins in a row right now
var best_streak := 0
var bent := 0                 # one bit for each match rule you have won with
var moods := 0                # one bit for each temperament you have beaten
var tour := 0                 # one bit for each arena you have won on
var dino_wins := {}           # dino number -> rounds won with it
var ladder_ticks := 0         # fighting time of the ladder run in progress
var ladder_best := 0          # fastest full run, in ticks (0 = none yet)

# Runs when the game opens: load what was earned before.
func _init(g) -> void:
	game = g
	records = Records.new(g)
	var f := ConfigFile.new()
	if f.load(SAVE) != OK: return
	for b in LIST:
		if f.get_value("got", b.id, false): got[b.id] = true
	throws = int(f.get_value("count", "throws", 0))
	herd = int(f.get_value("count", "herd", 0))
	bent = int(f.get_value("count", "bent", 0))
	tour = int(f.get_value("count", "tour", 0))
	moods = int(f.get_value("count", "moods", 0))
	won_total = int(f.get_value("record", "won", 0))
	lost_total = int(f.get_value("record", "lost", 0))
	dino_wins = f.get_value("record", "dinos", {})
	ladder_best = int(f.get_value("record", "ladder", 0))
	streak = int(f.get_value("record", "streak", 0))
	best_streak = int(f.get_value("record", "best", 0))

# Do this match's feats count?
func counting() -> bool:
	return game.vs_cpu and not (game.online or game.demo or game.tutorial.active or game.training.on())

func save() -> void:
	var f := ConfigFile.new()
	for id in got: f.set_value("got", id, true)
	f.set_value("count", "throws", throws)
	f.set_value("count", "herd", herd)
	f.set_value("count", "bent", bent)
	f.set_value("count", "tour", tour)
	f.set_value("count", "moods", moods)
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
	if game.fight_ticks <= 1:
		rode = false
		low = 99
		high = 0
	low = mini(low, me.bones)
	high = maxi(high, me.bones)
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
	records.note(won, high)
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
	if tour == (1 << Maps.LIST.size()) - 1: earn("tour")
	if not game.touched[0] and not game.ball.on(): earn("flaw")
	if game.fight_ticks >= game.limit: earn("sky")
	if game.rung == game.RUNGS.size() - 1: earn("boss")
	if game.survival.active and game.survival.beaten() >= 5: earn("live")
	if game.daily.active and game.daily.streak >= 3: earn("habit")
	var stamps := 0
	for d in 7: stamps += game.story.stamp_count(d)
	if stamps >= 10: earn("tale")
	if rode: earn("storm")
	if game.night.active: earn("watch")
	if game.brawl.on(): earn("last")
	if game.rules.now == game.rules.DARK: earn("eyes")
	if game.rules.now == game.rules.THIEF: earn("thief")
	if game.fight_ticks <= 600: earn("quick")
	if low == 1 and game.rules.now != game.rules.SUDDEN and not game.ball.on(): earn("back")
	if game.nest.babies.any(func(b): return b.who == game.fighters[0] and b.life > 0): earn("sitter")
	var rival: Fighter = game.fighters[1]
	if game.cpus[1].level == 3: earn("brute")
	if game.fuse.on(): earn("cool")
	if game.hat.on(): earn("hat")
	if game.survival.active and game.survival.beaten() % game.survival.GIANT_EVERY == 0: earn("tall")
	if streak >= 5: earn("row")
	if game.hour == 2: earn("dawn")
	if rival.state == "dead" and rival.lost_by == "tar": earn("glug")
	if rival.size >= 2 and game.fighters[0].size == 0 and not (game.deep.active or game.hunt.active): earn("small")
	if game.cpus[1].mood > 0:
		moods |= 1 << game.cpus[1].mood
		save()
		if _ones(moods) >= 4: earn("moods")
	catch_up()

## Badges for totals. Also checked when the Badges screen opens, for what you did before they existed.
func catch_up() -> void:
	if won_total >= 100: grant("old")
	if _finished() >= 3: grant("tales")
	if _colors() >= 15: grant("wear")
	if game.deep.beaten: grant("deep")
	if game.survival.best >= 10: grant("ten")
	if got.size() >= 40: grant("show")

func _finished() -> int:
	return game.story.done.filter(func(n): return n >= 40).size()

# Every color you can choose, not counting the one each dino starts with.
func _colors() -> int:
	var n := 0
	for d in Tuning.DINOS.size():
		for k in range(1, game.skins.NAMES.size()): n += int(game.skins.open(d, k))
	return n

# The little banner when you earn one.
func paint_toast(c: CanvasItem) -> void:
	if game.ticks >= toast_until or game.mode == "badges": return     # there it lights up instead
	var wide: float = game.bold.get_string_size("Badge: " + toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20.0
	var r := Rect2(roundf(320 - wide * 0.5), 330, roundf(wide), 22)
	c.draw_rect(r, Color(0.11, 0.06, 0.15, 0.9))
	c.draw_rect(r, game.HOT, false, 1.0)
	game._text(c, "Badge: " + toast, Vector2(320, 346), 16, game.HOT, 1)

## How far along a counting badge is, shown until you earn it.
func progress(id: String) -> String:
	match id:
		"arm": return "%d/10" % mini(throws, 10)
		"herd": return "%d/7" % _ones(herd)
		"live": return "%d/5" % mini(game.survival.best, 5)
		"bend": return "%d/5" % _ones(bent)
		"big": return "%d/5" % mini(game.hunt.best, 5)
		"tour": return "%d/7" % _ones(tour)
		"hall": return "%d/7" % game.dig.kept.values().filter(func(k): return int(k.pct) >= 80).size()
		"old": return "%d/100" % mini(won_total, 100)
		"tales": return "%d/3" % mini(_finished(), 3)
		"ten": return "%d/10" % mini(game.survival.best, 10)
		"row": return "%d/5" % mini(streak, 5)
		"moods": return "%d/4" % _ones(moods)
		"show": return "%d/40" % got.size()
		"wear": return "%d/15" % mini(_colors(), 15)
		"end": return "%d/40" % mini(game.story.done.max(), 40)
		"tale":
			var stamps := 0
			for d in 7: stamps += game.story.stamp_count(d)
			return "%d/10" % mini(stamps, 10)
	return ""

# Counts the switched-on bits in a number.
func _ones(bits: int) -> int:
	var n := 0
	for i in 16: n += (bits >> i) & 1
	return n

const PER_PAGE := 12
var page := 0                 # which dozen badges are showing

# The buttons on the Badges screen: go back, or turn the page.
func choose(i: int) -> void:
	if page < 0 and i == 1: game.deep.begin()
	elif page < 0 and i == 2: game.deep.pick_pair()
	elif page < 0:
		page = 0
		game.pick = 2
	elif i == 2:
		page = -1        # the Records page
		game.pick = 0
	elif i == 1: page = (page + 1) % int(LIST.size() / float(PER_PAGE))
	else: game.set_mode("play")

# The Badges screen, twelve at a time so the words can be big enough to read.
func paint(c: CanvasItem) -> void:
	if page < 0:
		records.paint(c)
		return
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.9))
	game._text(c, "Badges %d/%d" % [got.size(), LIST.size()], Vector2(320, 32), 32, game.CREAM, 1)
	var note := "Fossil color unlocked! Use the color button on a dino." if got.size() >= game.skins.BADGES_FOR_FOSSIL else "Earn %d badges to unlock the Fossil dino color" % game.skins.BADGES_FOR_FOSSIL
	game._line(c, note, Vector2(320, 51), game.HOT)
	var first := page * PER_PAGE
	for k in PER_PAGE:
		var b: Dictionary = LIST[first + k]
		var r := _spot(k)
		var on := got.has(b.id)
		c.draw_rect(r, Color("3a2a52") if on else Color("241a34"))
		if on: c.draw_rect(r, game.HOT, false, 2.0)
		game._text(c, b.name, r.position + Vector2(36, 17), 16, game.HOT if on else Color("b9a9cc"), 0)
		game._text(c, b.how, r.position + Vector2(9, 34), 16, game.CREAM if on else Color("b9a9cc"), 0, game.font)
		if not on: game._text(c, progress(b.id), r.position + Vector2(292, 17), 16, game.HOT, 2, game.font)
	for k in PER_PAGE:
		c.draw_texture(game.art.bone, _spot(k).position + Vector2(8, 4), Color.WHITE if got.has(LIST[first + k].id) else Color(0.3, 0.25, 0.4))
	game._button(c, Rect2(16, 318, 100, 28), "Back", game.pick == 0)
	game._button(c, Rect2(124, 318, 160, 28), "Page %d of 4" % (page + 1), game.pick == 1)
	game._button(c, Rect2(292, 318, 120, 28), "Records", game.pick == 2)

# Where the badge number k on the page goes.
func _spot(k: int) -> Rect2:
	return Rect2(16 + (k % 2) * 308, 59 + int(k / 2.0) * 42, 300, 40)
