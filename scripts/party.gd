extends RefCounted
## Party: three to six friends take turns on one keyboard (or two gamepads). Everyone picks a dino,
## the winner of each fight stays on, the loser goes to the back of the line, and the first to win
## three fights takes the cup. Set the number of players on the "Two players" picking screen.
## game is main.gd.

const GOAL := 3               # fights to win
const MOST := 6               # players

var game
var size := 2                 # how many are playing. 2 is an ordinary match
var active := false
var who := []                 # each player's dino, in the order they picked
var wins := []                # fights won by each player
var line := []                # players waiting, next one first
var up := [0, 1]              # who is on the left and on the right
var fought := [0, 1]          # the two in the fight on screen
var champion := -1
var last_map := -1

func _init(g) -> void:
	game = g

# Is a party about to start? Only for people sharing this screen.
func on() -> bool:
	return size > 2 and not (game.vs_cpu or game.online or game.hunt.picking)

func cycle() -> void:
	size = 2 if size >= MOST else size + 1
	who.clear()
	game.sel = 0

# One player has picked. The last pick starts the first fight.
func choose(d: int) -> void:
	who.append(d)
	game.sel = who.size() % 2
	if who.size() == size: begin()

# Back takes back the last pick. False when there is none to take back.
func undo() -> bool:
	if not on() or who.is_empty(): return false
	game.pick = who.pop_back()
	game.sel = who.size() % 2
	return true

func begin() -> void:
	active = true
	champion = -1
	wins = []
	for i in who.size(): wins.append(0)
	line = range(2, who.size())
	up = [0, 1]
	_fight()

func _fight() -> void:
	# Never the same arena twice in a row.
	game.map = (last_map + 1 + randi() % (Maps.LIST.size() - 1)) % Maps.LIST.size() if last_map >= 0 else randi() % Maps.LIST.size()
	last_map = game.map
	fought = up.duplicate()
	game.start_match()

## Called once when a fight is decided. After a tie the same two go again.
func finish(winner: int) -> void:
	if winner < 0: return
	wins[up[winner]] += 1
	if wins[up[winner]] >= GOAL:
		champion = up[winner]
		return
	var out := 1 - winner
	line.append(up[out])
	up[out] = line.pop_front()

func leave() -> void:
	active = false
	who.clear()

func result_choose(i: int) -> void:
	if i == 1: game._to_menu()
	elif champion >= 0: begin()
	else: _fight()

func title() -> String:
	return "Player %d, pick" % (who.size() + 1)

const WALK := [Pad.JUMP, Pad.LEFT, Pad.DODGE, Pad.RIGHT]

## The standings, and who is up next on which keys. By now "up" already holds the next two.
func paint_result(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 60, 640, 236), Color(0.11, 0.06, 0.15, 0.88))
	var w: int = game.winner
	var head := "Nobody won. Again!"
	if champion >= 0: head = "Player %d takes the cup!" % (champion + 1)
	elif w >= 0: head = "Player %d stays on" % (fought[w] + 1)
	game._text(c, head, Vector2(320, 98), 32, game.HOT if champion >= 0 else (game.TEAM[w] if w >= 0 else game.CREAM), 1)
	game._text(c, game.reason, Vector2(320, 120), 16, game.CREAM, 1)
	var wide := 100.0
	for i in who.size():
		var r := Rect2(320 + (i - who.size() / 2.0) * wide + 3, 130, wide - 6, 82)
		var side := up.find(i)
		var next: bool = side >= 0 and champion < 0
		c.draw_rect(r, Color("2a1c40"))
		c.draw_rect(r, game.HOT if i == champion else (game.TEAM[side] if next else Color("5b4a6e")), false, 2.0)
		var x := r.get_center().x
		game._dino(c, game.art[Tuning.DINOS[who[i]].art + str((side if next else 0) + 1)], int(game.ticks / 24.0) % 2, Vector2(x, 174), 0.55, 1)
		game._text(c, "Player %d" % (i + 1), Vector2(x, 190), 16, game.CREAM, 1, game.font)
		for k in GOAL:
			c.draw_rect(Rect2(x - 23 + k * 16, 195, 12, 12), game.DARK)
			if wins[i] > k: c.draw_rect(Rect2(x - 21 + k * 16, 197, 8, 8), game.HOT)
	if champion < 0:
		game._line(c, "Next: player %d (%s), player %d (%s)" % [up[0] + 1, Pad.labels(0, WALK), up[1] + 1, "arrows" if Pad.labels(1, WALK) == "Up < Down >" else Pad.labels(1, WALK)], Vector2(320, 230), game.HOT)
	game._buttons(c, ["New cup" if champion >= 0 else "Next fight", "Menu"], 262, true)
