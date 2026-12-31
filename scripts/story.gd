extends RefCounted
## Story mode: saved progress, mission rules and the story screens.
## game is main.gd. The fights themselves are the normal ones with a few rules changed.

# The story text, the save file, the names of the story screens and how long the story is.
const Data := preload("res://scripts/story_data.gd")
const More := preload("res://scripts/story_more.gd")
const Blair := preload("res://scripts/story_blair.gd")
const SAVE := "user://story.cfg"
const SCREENS := ["story_pick", "story_list", "talk", "museum"]
const COUNT := 40
const PER_ACT := 8

# Your progress, the conversation on screen, and counts used to judge the current mission.
var game
var active := false           # the fight on screen is a story mission
var dino := 0
var m := 0                    # mission number, 0 to 39
var act := 0                  # act shown on the mission list
var done := [0, 0, 0, 0, 0, 0, 0]      # missions finished, per dino
var stamps := [0, 0, 0, 0, 0, 0, 0]    # one bit per mission, per dino
var lines := []               # the talk on screen: {who, text}, who is -1 card, 0 you, 1 rival
var line := 0
var after := "fight"          # where the talk goes next
var won := false
var stamped := false
var unlocked := false         # that stamp opened a new color
var losses := 0
var snack := false            # extra bones after losing a few times
var shown := 0                # museum exhibit being read
var gold := 0
var hits := 0
var grabbed := 0
var deepest := 0.0
var aloft := 0                # ticks spent in the air, and in the pit
var wet := 0
var moves := 0                # hits landed with your own special move
var pushed := 0               # ticks left for a honked rival to land in the pit
var dunks := 0                # how many times that worked
var tally := [0, 0]            # rounds won by you and by the rival

# Runs when the game opens: load saved progress.
func _init(g) -> void:
	game = g
	load_game()

# Reads how far each of the seven story dinos has got.
func load_game() -> void:
	var f := ConfigFile.new()
	if f.load(SAVE) != OK: return
	for i in done.size():
		done[i] = clampi(int(f.get_value("story", "done%d" % i, 0)), 0, COUNT)
		stamps[i] = int(f.get_value("story", "stamps%d" % i, 0))

# Writes progress to disk.
func save_game() -> void:
	var f := ConfigFile.new()
	for i in done.size():
		f.set_value("story", "done%d" % i, done[i])
		f.set_value("story", "stamps%d" % i, stamps[i])
	f.save(SAVE)

# All forty missions of the dino being played. The last three have their own.
func missions() -> Array:
	if dino == Tuning.PARA: return Blair.MISSIONS
	if dino == 4: return More.GWEN
	return More.OTTO if dino == 5 else Data.MISSIONS

# The five act titles and museum cards of the dino being played.
func acts() -> Array:
	return Blair.ACTS if dino == Tuning.PARA else More.ACTS.get(dino, Data.ACTS)

# How that dino is getting on, told after act number a.
func arc(a: int) -> String:
	if dino == Tuning.PARA: return Blair.ARC[a]
	return More.ARC[dino][a] if dino >= 4 else Data.ARC[a][dino]

# The details of the current mission.
func mission() -> Dictionary:
	return missions()[m]

# Which species you face. "rival" in the older missions counts only the three that are not you.
func rival() -> int:
	if mission().has("who"): return int(mission().who)
	var others := [0, 1, 2, 3].filter(func(d): return d != dino)
	return others[int(mission().rival)]

# Counts the stamps. Each stamp is stored as one on/off bit in a single number.
func stamp_count(d: int) -> int:
	var n := 0
	for i in COUNT:
		if stamps[d] & (1 << i): n += 1
	return n

# How many rounds must be won in this mission.
func rounds() -> int:
	return int(mission().get("rounds", 1))

## True while a best-of-three still has a round to play.
func series_on() -> bool:
	return maxi(tally[0], tally[1]) < rounds() and tally != [0, 0]

# The mission goal written as a sentence.
func goal_text(at: int) -> String:
	var q: Dictionary = missions()[at]
	match q.goal:
		"grow": return "Reach %d bones" % q.n
		"gold": return "Grab %d golden bones" % q.n
		"survive": return "Survive %d seconds" % q.n
		"keep": return "Finish with %d or more bones" % q.n
		"throws": return "Land %d bone throws" % q.n
		"collect": return "Pick up %d bones" % q.n
		"boss": return "Beat the giant"
		"air": return "Spend %d seconds in the air" % q.n
		"wade": return "Spend %d seconds in the %s" % [q.n, Maps.LIST[int(q.map)].pit]
		"leap": return "Hit with %d %s" % [q.n, _leaps().to_lower()]
		"shove": return "Honk them into the %s %d times" % [Maps.LIST[int(q.map)].pit, q.n]
		"sink": return "Get %d bones, then sink into the tar" % q.n
	return "Win two rounds" if int(q.get("rounds", 1)) > 1 else "Win the fight"

# What this dino's leap button does, as the goals call it.
func _leaps() -> String:
	return {Tuning.SPINO: "Waves", Tuning.PARA: "Honks"}.get(dino, "Swoops")

# "1 stamp" or "4 stamps".
func stamps_said(n: int) -> String:
	return "1 stamp" if n == 1 else "%d stamps" % n

# The bonus stamp challenge written as a sentence.
func stamp_text(at: int) -> String:
	var s: Array = missions()[at].stamp
	match s[0]:
		"fast": return "finish within %d seconds" % s[1]
		"dry": return "never sink past halfway"
	return "finish with %d or more bones" % s[1]

# The live progress counter for the goal.
## Shown under the clock during a mission.
func progress() -> String:
	var q := mission()
	var mine: int = game.fighters[0].bones
	match q.goal:
		"grow": return "Bones %d/%d" % [mine, q.n]
		"gold": return "Golden %d/%d" % [gold, q.n]
		"keep": return "Keep %d bones" % q.n
		"throws": return "Hits %d/%d" % [hits, q.n]
		"collect": return "Picked up %d/%d" % [mini(grabbed, q.n), q.n]
		"sink": return "Bones %d/%d, then sink" % [mine, q.n] if mine < q.n else "Now walk into the tar"
		"survive": return "Stay alive"
		"air": return "In the air %d/%d" % [mini(int(aloft / 60.0), q.n), q.n]
		"wade": return "In the %s %d/%d" % [game.arena().pit, mini(int(wet / 60.0), q.n), q.n]
		"leap": return "%s %d/%d" % [_leaps(), moves, q.n]
		"shove": return "Into the %s %d/%d" % [game.arena().pit, dunks, q.n]
	return goal_text(m)

# ---------------------------------------------------------------- mission rules

# Some missions drop bones faster.
func bone_gap() -> int:
	return int({"collect": 140, "sink": 160, "grow": 220}.get(mission().goal, 480))

# Bend the normal rules to fit this mission.
## Called by the game at the start of the round, after the normal setup.
func apply() -> void:
	var q := mission()
	if dino == 0:      # the small one gets a head start, a bigger one later on
		for i in (2 if m >= 2 * PER_ACT else 1): game.fighters[0].gain_bone()
	gold = 0
	hits = 0
	grabbed = 0
	deepest = 0.0
	aloft = 0
	wet = 0
	moves = 0
	pushed = 0
	dunks = 0
	game.limit = int(q.time) * 60
	game.cpus[1].level = int(q.cpu)
	if snack:
		for i in 2: game.fighters[0].gain_bone()
	if q.goal == "boss":
		var b = game.fighters[1]
		b.giant = true
		b.bones = int(q.n)
		b.size = 1
		b.self_modulate = Color(1.0, 0.55, 0.5)
	if q.goal == "sink":
		game.fighters[1].friend = true
		game.event_at = 100000
	if q.goal == "gold": game.golden_at = 300
	if m < 2:
		game.event_at = 100000      # learn the basics first

# Counts golden bones you grabbed.
func golden_taken(who) -> void:
	if who.id == 0: gold += 1

# You hit your rival with your own special move.
func special() -> void:
	moves += 1
	if not game.fighters[1].in_tar(): pushed = 90     # it has to fall in, not stand in it already

# The referee: has the goal been met, or has the mission been failed?
## Called every tick of a mission. Returns true when it is over.
func judge() -> bool:
	var q := mission()
	var me = game.fighters[0]
	var them = game.fighters[1]
	deepest = maxf(deepest, me.sink if me.in_tar() else 0.0)
	if me.state != "dead":
		if not me.on_ground: aloft += 1
		elif me.in_tar(): wet += 1
	pushed = maxi(0, pushed - 1)
	if pushed > 0 and them.in_tar():
		pushed = 0
		dunks += 1
		Sfx.play("pickup", 1.2)
	var out: bool = me.state == "dead"
	var time_up: bool = game.fight_ticks >= game.limit
	var goal_met := false
	match q.goal:
		"grow": goal_met = me.bones >= q.n
		"gold": goal_met = gold >= q.n
		"throws": goal_met = hits >= q.n
		"collect": goal_met = grabbed >= q.n
		"air": goal_met = aloft >= q.n * 60
		"wade": goal_met = wet >= q.n * 60
		"leap": goal_met = moves >= q.n
		"shove": goal_met = dunks >= q.n
	# The very last mission is different: the aim is to sink with enough bones.
	if q.goal == "sink":
		if out:
			var ok: bool = me.lost_by == "tar" and me.bones >= q.n
			return finish(ok, "Down together, all in one piece" if ok else "The museum wants more of you. Get %d bones first" % q.n)
		if time_up: return finish(false, "The sky landed while you were still on top")
		return false
	if out:
		return finish(false, "Swallowed by the " + str(game.arena().pit) if me.lost_by == "tar" else "Picked clean to the last bone")
	if goal_met: return finish(true, goal_text(m) + ": done")
	if them.state == "dead": return finish(true, "Your rival is out")
	if not time_up: return false
	# Out of time: some goals are won by lasting that long.
	match q.goal:
		"survive": return finish(true, "Still standing")
		"keep": return finish(me.bones >= q.n, "You finished with %d bones" % me.bones)
		"duel", "boss": return finish(me.bones > them.bones, "%d bones to %d" % [me.bones, them.bones])
	return finish(false, "Out of time")

# Ends a mission: record the result, award stamps, save progress.
func finish(ok: bool, why: String) -> bool:
	won = ok
	game.reason = why
	game.winner = 0 if ok else 1
	stamped = false
	unlocked = false
	tally[0 if ok else 1] += 1
	game.wins[0 if ok else 1] += 1
	if series_on():
		Sfx.music(false)
		Sfx.play("grow" if ok else "splat", 1.0 if ok else 0.7)
		game.set_mode("result")
		return true
	# Only a win can earn a stamp or move you forward.
	if ok:
		var s: Array = mission().stamp
		match s[0]:
			"bones": stamped = game.fighters[0].bones >= s[1]
			"fast": stamped = game.fight_ticks <= s[1] * 60
			"dry": stamped = deepest <= 0.5
		var before: Array = [1, 2].map(func(k): return game.skins.open(dino, k))
		if stamped: stamps[dino] |= 1 << m
		unlocked = before != [1, 2].map(func(k): return game.skins.open(dino, k))
		done[dino] = maxi(done[dino], m + 1)
		losses = 0
		snack = false
		save_game()
		if done[dino] >= COUNT: game.badges.grant("end")
	else: losses += 1
	Sfx.music(false)
	if mission().goal == "sink" and ok:
		game.shake = 26.0
		Sfx.play("impact")
		game.set_mode("impact")
	else:
		Sfx.play("grow" if ok else "splat", 1.0 if ok else 0.7)
		game.set_mode("result")
	return true

# ---------------------------------------------------------------- moving between screens

# Clears the arena before showing a story screen.
func _screen(name: String) -> void:
	active = false
	for f in game.fighters: f.queue_free()
	game.fighters.clear()
	game.bones.clear()
	game.thrown.clear()
	game.meteors.clear()
	game.words.clear()
	game.bits_fx.clear()
	game.fight_ticks = 0
	Sfx.music(false)
	game.set_mode(name)
	game.menu_rects.clear()

# Shows an arena behind a menu.
func _arena(i: int) -> void:
	game.map = i
	game.rng.randomize()
	game._build_rocks()

# The "whose story?" screen.
func open_pick() -> void:
	_screen("story_pick")
	_arena(0)
	game.pick = dino

# The mission list for one dino.
func open_list(d: int) -> void:
	dino = d
	_screen("story_list")
	m = mini(done[d], COUNT - 1)
	act = int(m / float(PER_ACT))
	_arena(int(mission().map))
	game.pick = m % PER_ACT

# The museum of finished stories.
func open_museum() -> void:
	game.dig.from_play = false
	game.dig.open_hall(dino)

# Builds the list of talk cards, then shows them.
## The talk before a mission.
func begin(at: int) -> void:
	if at != m: losses = 0
	m = at
	_screen("talk")
	_arena(int(mission().map))
	var q := mission()
	lines = []
	if m % PER_ACT == 0:
		if m > 0: lines.append({who = -1, text = arc(int(q.act) - 1)})
		lines.append({who = -1, text = acts()[int(q.act)].title})
		lines.append({who = -1, text = acts()[int(q.act)].card})
	lines.append({who = 1, text = q.say if q.say is String else q.say[rival()]})
	lines.append({who = 0, text = q.back if q.back is String else q.back[dino]})
	line = 0
	after = "fight"

# Starts the mission's fight.
func fight() -> void:
	active = true
	tally = [0, 0]
	game.picks = [dino, rival()]
	game.map = int(mission().map)
	game.vs_cpu = true
	game.rung = -1
	game.start_match()

# Next talk card. The short wait stops one press skipping two cards.
func advance() -> void:
	if game.clock < 12: return
	line += 1
	var cards := lines.size() + (1 if after == "fight" else 0)     # the last card before a fight is the goal
	if line < cards:
		game.clock = 0
		return
	if after == "fight": fight()
	else: open_museum()

# Jump straight to the goal card.
func skip() -> void:
	if after == "fight":
		line = lines.size()
		game.clock = 0
	else: open_museum()

# The closing cards after mission 40.
func ending() -> void:
	_screen("talk")
	_arena(0)
	lines = [
		{who = -1, text = "Sixty-six million years later."},
		{who = -1, text = Data.ENDINGS[dino]},
		{who = -1, text = "Thank you for remembering them.  The End."},
	]
	line = 0
	after = "museum"

# The back button on each story screen.
func back() -> void:
	match game.mode:
		"story_pick": game._to_menu()
		"story_list": open_pick()
		"talk": open_list(dino)
		"museum": game.dig.leave_hall()

# What each button does on each story screen.
func choose(i: int) -> void:
	match game.mode:
		"story_pick":
			if i < done.size(): open_list(i)
			elif i == done.size(): open_museum()
			else: back()
		"story_list":
			if i < PER_ACT:
				var at := act * PER_ACT + i
				if at <= done[dino]:
					snack = false
					begin(at)
				else: Sfx.play("select", 0.5)
			elif i == 8: _turn(-1)
			elif i == 9: _turn(1)
			elif i == 10: open_museum()
			else: back()
		"talk":
			if i == 0: advance()
			else: skip()
		"museum":
			game.dig.choose_hall(i)

# Flips between the five acts on the mission list.
func _turn(by: int) -> void:
	act = posmod(act + by, 5)
	_arena(int(missions()[act * PER_ACT].map))

## Buttons on the result card.
func result_items() -> Array:
	# Which buttons the result card offers.
	if series_on(): return ["Next round", "Missions"]
	if won: return ["The end" if m == COUNT - 1 else "Continue", "Missions"]
	if losses >= 3 and not snack: return ["Retry", "Snack +2", "Missions"]
	return ["Retry", "Missions"]

# What those buttons do.
func result_choose(i: int) -> void:
	var item: String = result_items()[i]
	match item:
		"Continue": begin(m + 1)
		"The end": ending()
		"Retry": fight()
		"Next round":
			game.round_no += 1
			game.start_round()
		"Snack +2":
			snack = true
			fight()
		_: open_list(dino)

# ---------------------------------------------------------------- painting

# Draws text that wraps onto several lines.
func _wrap(c: CanvasItem, s: String, p: Vector2, width: float, fs: int, col: Color, align := 0, f: Font = null) -> void:
	if f == null: f = game.font
	if game.holding:
		game.held.append([f, fs, p, s, col, true, width, align])
		return
	c.draw_multiline_string_outline(f, p, s, align, width, fs, -1, 4, game.DARK)
	c.draw_multiline_string(f, p, s, align, width, fs, -1, col)

# Draws whichever story screen is open.
func paint(c: CanvasItem) -> void:
	game.menu_rects.clear()
	match game.mode:
		"story_pick": _paint_pick(c)
		"story_list": _paint_list(c)
		"talk": _paint_talk(c)
		"museum": game.dig.paint_hall(c)

# Draws one clickable card background.
func _card(c: CanvasItem, r: Rect2, on: bool) -> void:
	game.menu_rects.append(r)
	c.draw_rect(r.grow(3), game.HOT if on else Color("3a2a52"))
	c.draw_rect(r, Color("2a1c40"))

# Draws the seven story choices.
func _paint_pick(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.82))
	game._text(c, "Whose story?", Vector2(320, 40), 32, game.CREAM, 1)
	for i in done.size():
		_card(c, Rect2(6 + i * 90, 54, 88, 162), i == game.pick)
	for i in done.size():
		var r: Rect2 = game.menu_rects[i]
		var on: bool = i == game.pick
		var cx := r.get_center().x
		var fr: int = 2 + int(game.ticks / 6.0) % 6 if on else int(game.ticks / 24.0) % 2
		game._dino(c, game.skins.sheet(i), fr, Vector2(cx, 146), [1.15, 0.9, 0.85, 0.72, 1.0, 0.76, 0.85][i], 1)
		game.skins.paint_button(c, i, r)
		game._text(c, Data.NAMES[i], Vector2(cx, 169), 16, game.HOT if on else game.CREAM, 1)
		game._text(c, game.card_name(i), Vector2(cx, 187), 16, game.TEAM[0], 1, game.font)
		var tag := "New" if done[i] == 0 else ("Done" if done[i] >= COUNT else "%d of %d" % [done[i] + 1, COUNT])
		game._text(c, tag, Vector2(cx, 206), 16, game.HOT, 1, game.font)
	# About the highlighted one, across the whole screen so it can be read.
	var d: int = game.pick if game.pick < done.size() else dino
	var box := Rect2(20, 228, 600, 76)
	c.draw_rect(box.grow(3), Color("8a7a9e"))
	c.draw_rect(box, Color("2a1c40"))
	_wrap(c, Data.HOOKS[d], Vector2(26, 247), 588, 16, game.CREAM, 1)
	game._text(c, stamps_said(stamp_count(d)) if game.skins.any_open(d) or d >= 4 else "%d of %d stamps for a new color" % [stamp_count(d), game.skins.NEED[1]], Vector2(320, 295), 16, game.TEAM[0], 1, game.font)
	game._button(c, Rect2(478, 318, 142, 28), "Museum", game.pick == done.size())
	game._button(c, Rect2(20, 318, 120, 28), "Back", game.pick == done.size() + 1)

# Draws the eight missions of one act.
func _paint_list(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.82))
	game._text(c, acts()[act].title, Vector2(320, 34), 32, game.CREAM, 1)
	game._text(c, "%s the %s   %d/%d missions   %s" % [Data.NAMES[dino], Tuning.DINOS[dino].name, done[dino], COUNT, stamps_said(stamp_count(dino))], Vector2(320, 55), 16, game.HOT, 1, game.font)
	for i in PER_ACT:
		var at := act * PER_ACT + i
		var r := Rect2(68, 66 + i * 31, 504, 27)
		var on: bool = i == game.pick
		var open: bool = at <= done[dino]
		_card(c, r, on)
		var col: Color = (game.HOT if on else game.CREAM) if open else Color("6b5f80")
		var y := r.position.y
		game._text(c, "%d. %s" % [at + 1, missions()[at].name if open else "???"], Vector2(76, y + 21), 16, col)
		var mark := ""
		if stamps[dino] & (1 << at): mark = "STAMP"
		elif at < done[dino]: mark = "done"
		if not open: mark = "Locked"
		if mark != "": game._text(c, mark, Vector2(564, y + 20), 16, game.TEAM[0] if mark == "STAMP" else col, 2, game.font)
		if on and open: _wrap(c, goal_text(at), Vector2(148, 329), 322, 16, game.CREAM, 1)     # between the buttons below
	game._button(c, Rect2(8, 150, 48, 40), "<", game.pick == 8)
	game._button(c, Rect2(584, 150, 48, 40), ">", game.pick == 9)
	game._button(c, Rect2(478, 318, 142, 28), "Museum", game.pick == 10)
	game._button(c, Rect2(20, 318, 120, 28), "Back", game.pick == 11)

# Draws the two dinos talking and the text box.
func _paint_talk(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.45))
	var goal_card := line >= lines.size()
	var l: Dictionary = {who = -2, text = ""} if goal_card else lines[line]
	if int(l.who) >= 0 or goal_card:
		var them := rival()
		var boss: bool = mission().goal == "boss"
		var bob := int(game.ticks / 24.0) % 2
		game._dino(c, game.skins.sheet(dino), int(game.ticks / 8.0) % 6 + 2 if l.who == 0 else bob, Vector2(140, 214), 1.6 if dino == 3 else 2.0, 1)
		var big := (1.3 if boss else 1.0) * (1.6 if them == 3 else 2.0)
		game._dino(c, game.art[Tuning.DINOS[them].art + "2"], int(game.ticks / 8.0) % 6 + 2 if l.who == 1 else bob, Vector2(500, 214), big, -1)
	var box := Rect2(30, 236, 580, 72)
	c.draw_rect(box.grow(3), game.HOT)
	c.draw_rect(box, Color("2a1c40"))
	if goal_card:
		var head := "%d. %s" % [m + 1, mission().name]
		game._text(c, head, Vector2(320, 44), 32 if game.bold.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x < 624 else 16, game.CREAM, 1)
		game._text(c, "Goal: " + goal_text(m), Vector2(320, 257), 16, game.HOT, 1)
		game._line(c, "Bonus stamp: " + stamp_text(m), Vector2(320, 278), game.CREAM, 1, 570.0)
		game._line(c, "Against " + Data.NAMES[rival()], Vector2(320, 298), game.TEAM[1])
	else:
		var who: int = l.who
		if who >= 0:
			var name: String = Data.NAMES[dino] if who == 0 else Data.NAMES[rival()]
			game._text(c, name, Vector2(44 if who == 0 else 596, 228), 16, game.TEAM[who], 0 if who == 0 else 2)
		var tall: bool = game.font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, 552, 16).y > 46
		_wrap(c, l.text, Vector2(44, 255 if tall else 262), 552, 16, game.CREAM, 1 if who < 0 else 0)
	game._button(c, Rect2(460, 318, 150, 28), "Fight!" if goal_card else "Next", game.pick == 0)
	game._button(c, Rect2(30, 318, 120, 28), "Skip", game.pick == 1)
