# Bad Dinos

**[Play it in your browser](https://bad-fossils.vercel.app)**

[![The Bad Dinos title screen, with two Parasaurolophus facing off under the asteroid](docs/title.png)](https://bad-fossils.vercel.app)

Seven dinos (raptor, Triceratops, T. rex, Ankylosaurus, Pterodactyl, Spinosaurus and Parasaurolophus) fight over bones in a tar pit while an asteroid falls. Bones make you bigger and stronger, but big dinos sink faster. Heaviest dino when it lands wins.

![The pick screen with all seven dinos and their leap moves](docs/dinos.png)

- Fight the computer, climb the arcade ladder, survive wave after wave, play a friend on one keyboard, or play online with a room code and four things to shout at each other
- Party: three to six friends on one keyboard, winner stays on, first to three wins
- Survival: win, pick one of three mutations, and see how far you get. Every fifth rival is a giant
- Computer rivals on four levels, from easy to brutal, each with a temperament: bully, hoarder, thrower or coward
- Gamepads: the stick moves through menus, big hits rumble, and hints name the buttons on yours
- Pack hunt: you and a partner, the computer or a friend on the same keyboard, against one giant
- Dino eggs: bite one open and the baby fights on your side for a while
- Instant replay of the hit that wins a match
- Match rules for plain fights, online too: giants, moon gravity, sudden death, feast, storm, turbo, lights out, bumper, thief, party hat, hot rock, a four-dino brawl, egg ball, or a surprise every round
- Beaten dinos stay in each arena's pit as fossils. Dig them up, bone by bone, and put them in the museum
- Beat the ladder and something bigger than the boss is waiting under the ice. Fight it alone or with a friend
- After hours, the museum's skeletons climb down and fight. Beat one and your dino can wear its bones
- Story mode with seven dinos and 280 missions, a daily challenge and a tutorial
- Training room: no clock and no losing, the strength of every hit shown, and any size for either dino
- Settings for music, effects, screen shake, rounds to win and a head start for player 1 or 2, and you can change every key
- The sky changes from round to round: dusk, a starry night, then dawn
- Seven arenas, with random events: meteor shower, rising pit, low gravity, bone rain, stampede, gale and earthquake
- Forty-eight badges, a records page and unlockable dino colors

<table>
  <tr>
    <td width="50%"><img src="docs/honk.png" alt="A Parasaurolophus honking at a Spinosaurus"><br>The Parasaurolophus shoves rivals with a honk</td>
    <td width="50%"><img src="docs/pack-hunt.png" alt="Two Triceratops facing a giant T. rex"><br>Pack hunt: two against one giant</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/egg-ball.png" alt="A Triceratops and a Pterodactyl with a big spotted egg between them"><br>Egg ball: knock the egg into the other goal</td>
    <td width="50%"><img src="docs/badlands.png" alt="A twister full of bones between two dinos"><br>The Badlands, where a twister carries off the bones</td>
  </tr>
  <tr>
    <td width="50%"><img src="docs/survival.png" alt="Three mutation cards after clearing wave 22"><br>Survival: pick a mutation after every win</td>
    <td width="50%"><img src="docs/after-hours.png" alt="A Parasaurolophus fighting a Triceratops skeleton at night"><br>After hours: fighting a museum skeleton</td>
  </tr>
</table>

Made with Godot 4.8. In Godot, choose Import, pick `project.godot`, then press Play.

- `scripts/tuning.gd`: speeds, damage, sinking, round length. Change these first.
- `scripts/fighter.gd`: one dino, its moves and animation
- `scripts/cpu.gd`: the computer opponent
- `scripts/main.gd`: rounds, rocks, bones, meteors, menus
- `scripts/pad.gd`, `scripts/touch.gd`: keyboard, gamepad and touch controls
- `scripts/story.gd`, `scripts/daily.gd`, `scripts/survival.gd`, `scripts/hunt.gd`, `scripts/brawl.gd`, `scripts/party.gd`, `scripts/tutorial.gd`: the other ways to play
- `scripts/story_data.gd`, `scripts/story_more.gd`, `scripts/story_blair.gd`: the story missions and what everyone says
- `scripts/fossils.gd`, `scripts/dig.gd`, `scripts/night.gd`: fossils in the pits, The Dig and its museum, and the skeletons after hours
- `scripts/settings.gd`, `scripts/training.gd`, `scripts/dark.gd`: the settings screen, the training room and the lights out rule
- `scripts/twister.gd`: the twister in the Badlands
- `scripts/monster.gd`, `scripts/deep.gd`: the Mosasaur in the Ice Lake and the River, and the fight against it
- `scripts/hat.gd`, `scripts/fuse.gd`: the party hat and hot rock rules
- `scripts/sfx.gd`: sounds, and which tune plays where
- `scripts/nest.gd`: eggs and babies
- `scripts/ball.gd`: egg ball
- `scripts/net.gd`, `scripts/shout.gd`: online play, and the shouts in it
- `scripts/badges.gd`, `scripts/records.gd`, `scripts/skins.gd`: badges, your records and dino colors

Credits: velociraptor sprites by Pixramen (https://pixramen.itch.io/2d-dino-character-velociraptor), recolored for player two. They are free to use in games but not to resell, so get your own copy from that page.
The Triceratops is slower, tougher and sinks faster, and charges with its horns instead of leaping. Its sprites (`art/trike1.png`, `art/trike2.png`) were made for this game.
The T. rex hits hardest and stomps the ground instead of leaping, so jump to avoid it. Its sprites (`art/rex1.png`, `art/rex2.png`) were also made for this game.
The Spinosaurus wades through tar and sends a wave along the ground. Its sprites (`art/spino1.png`, `art/spino2.png`) were made for this game from the T. rex ones.
The Parasaurolophus blows its crest like a horn and shoves rivals away, into the tar if you aim it well. Its sprites (`art/para1.png`, `art/para2.png`) were made for this game from the T. rex body, with a new neck, head, crest and arms.
The skeletons (`art/*_bones.png`) were drawn from each dino's own sprites, so the raptor's falls under the same terms as the raptor sprites.
Silkscreen font by Jason Kottke, SIL Open Font License (`fonts/OFL.txt`).

Time tracking: the Godot Super-Wakatime plugin (MIT) in `addons/` sends editing time to Hackatime under the project name `bad-fossils`, taken from the folder name.

## Vercel

Every push to `main` goes live. `vercel.json` and `build.sh` tell Vercel to download Godot 4.8 and export the browser version into `public/`.

AI Usage: Claude did a lot of the testing for the game as well as wrote documentaiton such as the README. I built most of the game. 
