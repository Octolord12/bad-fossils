extends RefCounted
## Match rules: twists you can switch on when you pick the arena. They work against the
## computer and with two players on one keyboard, but not online. game is main.gd.

const WILD := 1               # a different rule every round
const GIANTS := 2
const MOON := 3
const SUDDEN := 4
const FEAST := 5
const STORM := 6
const TURBO := 7
const BRAWL := 8              # see brawl.gd
const BALL := 9               # see ball.gd
const LIST := [
	{name = "Normal", say = "Be the heaviest when it lands"},
	{name = "Wild", say = "A surprise rule every round"},
	{name = "Giants", say = "Both dinos are enormous"},
	{name = "Moon", say = "Low gravity all round"},
	{name = "Sudden death", say = "One bone each. Don't lose it"},
	{name = "Feast", say = "Bones rain down. 15 is a full belly"},
	{name = "Storm", say = "Meteors come in waves"},
	{name = "Turbo", say = "Everyone runs and jumps faster"},
	{name = "Brawl", say = "Four dinos. Last one standing"},
	{name = "Egg ball", say = "Bite the egg into their goal. First to 5"},
]

var game
var choice := 0               # what the button on the arena screen says
var now := 0                  # the rule for this round, 0 for none

func _init(g) -> void:
	game = g

# The rules button: step to the next one.
func cycle() -> void:
	choice = (choice + 1) % LIST.size()

# Only plain fights can have a rule. Every other mode has rules of its own.
func allowed() -> bool:
	return not (game.online or game.rung >= 0 or game.story.active or game.tutorial.active or game.daily.active or game.survival.active or game.hunt.active or game.night.active or game.party.active)

## Runs at the start of every round, after the fighters exist.
func apply() -> void:
	var last := now
	now = 0
	if choice == 0 or not allowed(): return
	now = choice
	if choice == WILD:
		now = randi_range(GIANTS, TURBO)
		if now == last: now = GIANTS + (now - GIANTS + 1) % (TURBO - GIANTS + 1)   # never the same twice running
	if now == BRAWL: game.brawl.setup()
	if now == BALL: game.ball.setup()
	for f: Fighter in game.fighters:
		match now:
			GIANTS: f.giant = true
			SUDDEN:
				f.bones = 1
				f.tweak("armor", 0.6)     # so one lucky hit does not end it
			FEAST:
				f.bones = 6
				f.size = 1
				f.spill = 1
			TURBO:
				f.tweak("speed", 1.5)
				f.tweak("jump", 1.12)

## At a feast a dino can only hold so much, so whoever is behind gets the leftovers.
const FULL := 15
func full(f: Fighter) -> bool:
	return now == FEAST and f.bones >= FULL

## Is this rule keeping a random event going? Rain and meteors come and go, so there is time to breathe.
func forces(event: int) -> bool:
	if now == 0: return false
	if event == game.MOON: return now == MOON
	if event == game.RAIN: return now == FEAST and game.fight_ticks % 600 < 90
	if event == game.SHOWER: return now == STORM and game.fight_ticks % 420 > 270
	return false
