extends RefCounted
## The daily challenge: one fight, the same setup for everyone who plays it that day.
## game is main.gd.

# Where progress is saved, the first challenge date, and the five possible twists.
const SAVE := "user://daily.cfg"
const FIRST := "2026-12-27"      # that day is #1
const TWISTS := [
	{name = "Golden rush", say = "A golden bone every ten seconds"},
	{name = "Big rival", say = "Your rival starts with 6 bones"},
	{name = "Meteor storm", say = "The sky never lets up"},
	{name = "High tide", say = "The pit floods twice"},
	{name = "Head start", say = "You both start with 5 bones"},
]

# Today's setup and your record.
var game
var active := false
var day := 0                  # challenge number
var mine := 0                 # your dino today
var rival := 1
var map := 0
var twist := 0
var seed_value := 0
var old_level := 1
var won_day := 0              # last day you won
var streak := 0               # days won in a row
var best := 0                 # fastest win today, in seconds
var fresh := false            # that fight beat your best
var copied := false

# Runs when the game opens: load the saved record, if there is one.
func _init(g) -> void:
	game = g
	var f := ConfigFile.new()
	if f.load(SAVE) != OK: return
	won_day = int(f.get_value("daily", "won_day", 0))
	streak = int(f.get_value("daily", "streak", 0))
	best = int(f.get_value("daily", "best", 0))

# Turns a date into a challenge number: days since the first one, plus 1.
static func number(date: String) -> int:
	return int((Time.get_unix_time_from_datetime_string(date) - Time.get_unix_time_from_datetime_string(FIRST)) / 86400) + 1

## Works out the setup from the date alone, so no server is needed.
func pick_day(date := "") -> void:
	if date == "": date = Time.get_date_string_from_system()
	day = number(date)
	var r := RandomNumberGenerator.new()
	# The date is turned into a starting number, so everyone gets the same "random" picks.
	r.seed = hash("bad dinos " + date)
	seed_value = r.randi()
	var kinds := 5         # the first five dinos, for the same reason as the arenas below
	# The rival is always a different species from yours.
	mine = r.randi() % kinds
	rival = (mine + 1 + r.randi() % (kinds - 1)) % kinds
	map = r.randi() % 4   # the first four arenas, so a day's setup is the same for every version
	twist = r.randi() % TWISTS.size()

# Your best time, only if it was set today.
## Wins today and the streak are only shown while they still count.
func today_best() -> int:
	return best if won_day == day else 0

# The streak, only if you won today or yesterday.
func live_streak() -> int:
	return streak if won_day >= day - 1 else 0

# Opens the daily screen.
func open() -> void:
	pick_day()
	game.set_mode("daily")

# Starts the fight with today's setup.
func start() -> void:
	if not active: old_level = game.level
	active = true
	copied = false
	fresh = false
	game.vs_cpu = true
	game.rung = -1
	game.level = 1                # everyone meets the same computer
	game.picks = [mine, rival]
	game.map = map
	game.start_match()

# Leaving the daily: give the player their own difficulty setting back.
func leave() -> void:
	if not active: return
	active = false
	game.level = old_level

## Runs at the start of the round, after the fighters exist.
func apply() -> void:
	var me: Fighter = game.fighters[0]
	var them: Fighter = game.fighters[1]
	game.event_at = 999999
	# One block for each twist, numbered in the same order as TWISTS above.
	match twist:
		0: game.golden_at = 6 * 60
		1:
			them.bones = 6
			them.size = 1
		2:
			game.event = game.SHOWER
			game.event_at = 4 * 60
		3:
			game.event = game.TIDE
			game.event_at = 10 * 60
		4:
			for f in [me, them]:
				f.bones = 5
				f.size = 1

## Keeps the twist going.
func tick() -> void:
	var over: int = game.event_at + game.EVENT_WARN + game.EVENT_LEN
	if twist == 2 and game.fight_ticks == over: game.event_at = game.fight_ticks + 60
	if twist == 3 and game.fight_ticks == over and game.event_at < 30 * 60: game.event_at = 34 * 60

# How long the fight has lasted.
func seconds() -> int:
	return ceili(game.fight_ticks / 60.0)

# After a win, update the streak and best time and save them.
## Called once when the fight is decided.
func finish(won: bool) -> void:
	if not won: return
	var took := seconds()
	if won_day != day:
		streak = live_streak() + 1
		won_day = day
		best = took
		fresh = true
	elif took < best:
		best = took
		fresh = true
	var f := ConfigFile.new()
	f.set_value("daily", "won_day", won_day)
	f.set_value("daily", "streak", streak)
	f.set_value("daily", "best", best)
	f.save(SAVE)

# The sentence you can send to friends.
func result_line() -> String:
	return "Bad Dinos daily #%d: %s vs %s, %s. I won in %ds with %d bones.%s https://bad-fossils.vercel.app" % [day, Tuning.DINOS[mine].name, Tuning.DINOS[rival].name, TWISTS[twist].name, seconds(), game.fighters[0].bones, "" if game.touched[0] else " No hits taken!"]

# Puts that sentence on the clipboard.
func copy() -> void:
	DisplayServer.clipboard_set(result_line())
	copied = true

# ---------------------------------------------------------------- the screen

# Draws the screen shown before the fight.
func paint(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.11, 0.06, 0.15, 0.85))
	game._text(c, "Daily challenge #%d" % day, Vector2(320, 44), 32, game.CREAM, 1)
	game._text(c, "Same fight for everyone today", Vector2(320, 66), 8, game.HOT, 1, game.font)
	var fr: int = int(game.ticks / 8) % 6 + 2
	game._dino(c, game.skins.sheet(mine), fr, Vector2(170, 180), 1.5, 1)
	game._dino(c, game.art[Tuning.DINOS[rival].art + "2"], fr, Vector2(470, 180), 1.5, -1)
	game._text(c, "You: " + Tuning.DINOS[mine].name, Vector2(170, 204), 16, game.TEAM[0], 1)
	game._text(c, "Rival: " + Tuning.DINOS[rival].name, Vector2(470, 204), 16, game.TEAM[1], 1)
	game._text(c, "vs", Vector2(320, 160), 32, game.CREAM, 1)
	game._text(c, "%s: %s" % [TWISTS[twist].name, TWISTS[twist].say], Vector2(320, 236), 16, game.HOT, 1, game.font)
	game._text(c, "Arena: " + str(Maps.LIST[map].name), Vector2(320, 256), 8, game.CREAM, 1, game.font)
	var note := "Not beaten yet today" if today_best() == 0 else "Your best today: %d seconds" % today_best()
	if live_streak() > 0: note += "    Streak: %d" % live_streak()
	game._text(c, note, Vector2(320, 278), 8, game.CREAM, 1, game.font)
	game._buttons(c, ["Fight!", "Back"], 316, true)
