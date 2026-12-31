## dino fighting game meant for fun

class_name Tuning
## Every number that decides how the game feels. Change these first.
## Times are in ticks: 60 ticks = 1 second.

# Match rules and sizes.
const ROUND_SECONDS := 60
const ROUNDS_TO_WIN := 2
const START_BONES := 3
const SIZE_AT := [0, 5, 8]            # bones needed for size 1, 2, 3
const SIZE_NAME := ["Hatchling", "Hunter", "Apex"]

# Moving and jumping.
const GRAVITY := 0.42
const SPEED := [3.0, 2.6, 2.2]        # by size
const RUN_BONUS := 1.35
const JUMP := [8.6, 8.9, 9.2]
const JUMP_PULL_OUT := 0.34           # how much sinking a jump undoes
## Sunk this deep, one jump won't do it: mash jump to burst out. It costs a bone.
## With one bone left it costs nothing, but takes more presses.
const ESCAPE := {from = 0.6, presses = 6, last = 10, window = 36, safe = 34}

# Sinking in the pit.
const SINK_IDLE := [0.10, 0.13, 0.17] # per second, by size
const SINK_MOVING := [0.035, 0.05, 0.07]
const SINK_HIT_BONUS := 0.6           # extra power when fully sunk

# The attacks and moves. start = wind-up before it works, active = how long it can hit,
# recover or miss = time you are open afterwards, reach = how far, crack = damage
# (100 knocks a bone off), push = knockback, stun = how long the victim is frozen,
# vx and vy = sideways and upward speed (negative vy is up).
const LIGHT := {start = 5, active = 4, recover = 11, reach = 42, crack = 34, push = 3.0, stun = 13}
const HEAVY := {start = 21, active = 5, recover = 20, reach = 46, crack = 100, push = 6.5, stun = 26}
const POUNCE := {start = 12, miss = 24, hit = 12, crack = 70, push = 5.0, stun = 22, vx = 6.4, vy = -5.2}
const DIVE := {start = 5, land = 14, crack = 60, push = 3.0, stun = 18, sink = 0.22}
const ROAR := {time = 46, from = 16, to = 40, radius = 270.0}
## Throwing spends one of your own bones. You always keep your last one.
const THROW := {start = 10, time = 27, crack = 100, push = 4.5, stun = 20, vx = 7.6, vy = -1.6, drop = 0.11}
const DODGE := {time = 17, safe = 12, cooldown = 26, speed = 6.6}

# Arena timing. (METEORS_FROM is not used: each arena sets "bombs" in maps.gd.)
## Seconds into the round when each rock breaks (left/right order is random).
const ROCK_BREAKS := [20, 33, 46]
const METEORS_FROM := 27

# name and art, then speed, jump, sinking and armor (lower armor means tougher) compared with
# the Raptor, then the body's size: back, front, tall and width.
## The seven dinos. For example, the Triceratops is slower and sinks faster, but shrugs off more.
## power: how hard it hits. quick: how long it is open after a bite, a heavy or a leap (lower is
## better). grab: how many extra pixels away it can snatch a bone from. Without a number it is 1, 1 and 0.
## These were set by letting the computer play every dino against every other a few hundred times
## each until they all won about half. The small ones win by being quick, not by being tough.
const DINOS := [
	{name = "Raptor", art = "raptor", speed = 1.0, jump = 1.0, sink = 1.0, armor = 0.9, quick = 0.71, grab = 11.0, back = 17, front = 21, tall = 25, width = 1.0},
	{name = "Triceratops", art = "trike", speed = 0.88, jump = 0.92, sink = 1.2, armor = 0.68, power = 1.2, back = 24, front = 32, tall = 30, width = 1.3},
	{name = "T. Rex", art = "rex", speed = 0.9, jump = 0.9, sink = 1.25, armor = 0.78, power = 1.28, back = 24, front = 38, tall = 36, width = 1.3},
	{name = "Ankylo", art = "ankylo", speed = 0.8, jump = 0.86, sink = 1.3, armor = 0.7, power = 0.86, back = 34, front = 46, tall = 28, width = 1.35},
	{name = "Ptero", art = "ptero", speed = 1.05, jump = 0.95, sink = 1.1, armor = 0.9, power = 1.22, quick = 0.8, grab = 5.0, back = 18, front = 26, tall = 26, width = 0.95},
	{name = "Spino", art = "spino", speed = 0.88, jump = 0.92, sink = 0.6, armor = 0.84, power = 1.06, swim = 1.0, back = 24, front = 42, tall = 36, width = 1.25},
	{name = "Parasaur", art = "para", speed = 0.96, jump = 0.98, sink = 1.1, armor = 0.97, power = 0.9, quick = 0.98, grab = 4.0, back = 24, front = 40, tall = 38, width = 1.2},
]
## The Parasaurolophus blows its crest like a horn. The sound rolls out ahead of it and shoves
## rivals a long way, whether they stand or fly, and sends a thrown bone back. It barely hurts,
## so use it to put someone in the tar. Dodge as it reaches you and it passes through.
const PARA := 6
const HONK := {start = 18, run = 22, time = 40, speed = 9.0, wide = 14.0, tall = 110.0, crack = 26, push = 10.0, stun = 22}
## The Spinosaurus wades through tar at nearly full speed and sinks slowly. Its leap button
## slaps up a wave that rolls along the ground, so jump over it. A platform's side stops it.
const SPINO := 5
const WAVE := {start = 20, time = 44, speed = 6.0, wide = 20.0, tall = 34.0, crack = 60, push = 5.0, stun = 20, sink = 0.14}
## The Pterodactyl flaps in mid-air and glides while jump is held. Every bone weighs it
## down: fewer flaps, weaker ones, a faster fall, and more presses to get out of the tar.
const PTERO := 4
const FLIGHT := {flaps = [4, 3, 2, 1], lift = [6.0, 5.2, 4.3, 3.4], fall = [1.2, 2.2, 3.4, 5.0], ceiling = 90.0}
const SWOOP := {vx = 4.8, vy = -6.6}
## The Triceratops doesn't leap. It paws the ground, then charges.
const CHARGE := {start = 18, run = 30, speed = 6.2, miss = 30, hit = 15, crack = 80, push = 7.0, stun = 24}
## The T. rex stomps instead. Anyone standing close gets knocked about.
const STOMP := {start = 24, time = 28, reach = 130.0, crack = 70, push = 4.5, stun = 22}
## The Ankylosaurus swings its tail club over its back. It hits close on both sides,
## and whiffing leaves it stuck there for a moment.
const SWING := {start = 22, time = 34, miss = 56, reach = 66.0, crack = 100, push = 8.0, stun = 28}
