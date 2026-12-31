extends RefCounted
## Match rules: twists you can switch on when you pick the arena. They work against the
## computer, with two players on one keyboard, and online, where whoever made the room picks.
## game is main.gd.

const WILD := 1               # a different rule every round
const GIANTS := 2
const MOON := 3
const SUDDEN := 4
const FEAST := 5
const STORM := 6
const TURBO := 7
const BRAWL := 8              # see brawl.gd
const BALL := 9               # see ball.gd
const TRAIN := 10             # see training.gd
const DARK := 11              # see dark.gd
const BUMPER := 12
const THIEF := 13
const HAT := 14               # see hat.gd
const FUSE := 15              # see fuse.gd
const ORDER := [0, TRAIN, WILD, GIANTS, MOON, SUDDEN, FEAST, STORM, TURBO, DARK, BUMPER, THIEF, HAT, FUSE, BRAWL, BALL]   # on the button
const SURPRISES := [GIANTS, MOON, SUDDEN, FEAST, STORM, TURBO, DARK, BUMPER, THIEF, HAT, FUSE]     # what Wild picks from
const OFFLINE := [TRAIN, BRAWL]     # these need the computer, which thinks differently on every machine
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
	{name = "Training", say = "No clock. Try out every move"},
	{name = "Lights out", say = "Follow the glow"},
	{name = "Bumper", say = "Every hit sends you flying"},
	{name = "Thief", say = "Knock a bone loose and it's yours"},
	{name = "Party hat", say = "Wear the hat for 15 seconds to win"},
	{name = "Hot rock", say = "Hit your rival to pass it on"},
]

var game
var choice := 0               # what the button on the arena screen says
var now := 0                  # the rule for this round, 0 for none

func _init(g) -> void:
	game = g

# The rules button: step to the next one. Training comes right after Normal, one click away.
func cycle() -> void:
	choice = ORDER[(ORDER.find(choice) + 1) % ORDER.size()]
	if game.online and choice in OFFLINE: cycle()

## The rule in a rival's message, or none if it makes no sense.
static func checked(rule: int) -> int:
	return rule if rule in ORDER and not rule in OFFLINE else 0

# Only plain fights can have a rule. Every other mode has rules of its own.
func allowed() -> bool:
	return not (game.rung >= 0 or game.story.active or game.tutorial.active or game.daily.active or game.survival.active or game.hunt.active or game.night.active or game.deep.active or game.party.active)

## Runs at the start of every round, after the fighters exist.
func apply() -> void:
	var last := now
	now = 0
	if choice == 0 or not allowed(): return
	now = choice
	if choice == WILD:
		now = _surprise(last)
	if now == BRAWL: game.brawl.setup()
	if now == BALL: game.ball.setup()
	if now == TRAIN: game.training.setup()
	if now == HAT: game.hat.setup()
	if now == FUSE: game.fuse.setup()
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

# Never the same twice running. The fight's own dice, so two online games roll the same.
func _surprise(last: int) -> int:
	var pool := SURPRISES.filter(func(r): return r != last)
	return pool[game.rng.randi() % pool.size()]

## At a feast, or in training, a dino can only hold so much, so whoever is behind gets the leftovers.
const FULL := 15
func full(f: Fighter) -> bool:
	return now in [FEAST, TRAIN] and f.bones >= FULL

## Is this rule keeping a random event going? Rain and meteors come and go, so there is time to breathe.
func forces(event: int) -> bool:
	if now == 0: return false
	if event == game.MOON: return now == MOON
	if event == game.RAIN: return now == FEAST and game.fight_ticks % 600 < 90
	if event == game.SHOWER: return now == STORM and game.fight_ticks % 420 > 270
	return false
