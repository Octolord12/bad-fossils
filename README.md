# Bad Dinos

**[Play it in your browser](https://bad-fossils.vercel.app)**

Six dinos (raptor, Triceratops, T. rex, Ankylosaurus, Pterodactyl and Spinosaurus) fight over bones in a tar pit while an asteroid falls. Bones make you bigger and stronger, but big dinos sink faster. Heaviest dino when it lands wins.

- Fight the computer, climb the arcade ladder, survive wave after wave, play a friend on one keyboard, or play online with a room code
- Party: three to six friends on one keyboard, winner stays on, first to three wins
- Survival: win, pick one of three mutations, and see how far you get
- Pack hunt: you and a partner, the computer or a friend on the same keyboard, against one giant
- Dino eggs: bite one open and the baby fights on your side for a while
- Instant replay of the hit that wins a match
- Match rules for plain fights: giants, moon gravity, sudden death, feast, storm, turbo, a four-dino brawl, egg ball, or a surprise every round
- Beaten dinos stay in each arena's pit as fossils. Dig them up, bone by bone, and put them in the museum
- After hours, the museum's skeletons climb down and fight. Beat one and your dino can wear its bones
- Story mode with six dinos and 240 missions, a daily challenge and a tutorial
- Six arenas, with random events: meteor shower, rising pit, low gravity, bone rain, stampede, gale and earthquake
- Twenty-four badges and unlockable dino colors

Made with Godot 4.8. In Godot, choose Import, pick `project.godot`, then press Play.

- `scripts/tuning.gd`: speeds, damage, sinking, round length. Change these first.
- `scripts/fighter.gd`: one dino, its moves and animation
- `scripts/cpu.gd`: the computer opponent
- `scripts/main.gd`: rounds, rocks, bones, meteors, menus
- `scripts/pad.gd`, `scripts/touch.gd`: keyboard, gamepad and touch controls
- `scripts/story.gd`, `scripts/daily.gd`, `scripts/survival.gd`, `scripts/hunt.gd`, `scripts/brawl.gd`, `scripts/party.gd`, `scripts/tutorial.gd`: the other ways to play
- `scripts/story_data.gd`, `scripts/story_more.gd`: the story missions and what everyone says
- `scripts/fossils.gd`, `scripts/dig.gd`, `scripts/night.gd`: fossils in the pits, The Dig and its museum, and the skeletons after hours
- `scripts/sfx.gd`: sounds, and which tune plays where
- `scripts/nest.gd`: eggs and babies
- `scripts/ball.gd`: egg ball
- `scripts/badges.gd`, `scripts/skins.gd`: badges and dino colors

Credits: velociraptor sprites by Pixramen (https://pixramen.itch.io/2d-dino-character-velociraptor), recolored for player two. They are free to use in games but not to resell, so get your own copy from that page.
The Triceratops is slower, tougher and sinks faster, and charges with its horns instead of leaping. Its sprites (`art/trike1.png`, `art/trike2.png`) were made for this game.
The T. rex hits hardest and stomps the ground instead of leaping, so jump to avoid it. Its sprites (`art/rex1.png`, `art/rex2.png`) were also made for this game.
The Spinosaurus wades through tar and sends a wave along the ground. Its sprites (`art/spino1.png`, `art/spino2.png`) were made for this game from the T. rex ones.
The skeletons (`art/*_bones.png`) were drawn from each dino's own sprites, so the raptor's falls under the same terms as the raptor sprites.
Silkscreen font by Jason Kottke, SIL Open Font License (`fonts/OFL.txt`).

Time tracking: the Godot Super-Wakatime plugin (MIT) in `addons/` sends editing time to Hackatime under the project name `bad-fossils`, taken from the folder name.

## Vercel

Every push to `main` goes live. `vercel.json` and `build.sh` tell Vercel to download Godot 4.8 and export the browser version into `public/`.
