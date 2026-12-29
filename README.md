# Bad Dinos

**[Play it in your browser](https://bad-fossils.vercel.app)**

Five dinos (raptor, Triceratops, T. rex, Ankylosaurus and Pterodactyl) fight over bones in a tar pit while an asteroid falls. Bones make you bigger and stronger, but big dinos sink faster. Heaviest dino when it lands wins.

- Fight the computer, climb the arcade ladder, survive wave after wave, play a friend on one keyboard, or play online with a room code
- Story mode, a daily challenge and a tutorial
- Five arenas, with random events: meteor shower, rising pit, low gravity, bone rain, stampede, gale and earthquake
- Fifteen badges and unlockable dino colors

Made with Godot 4.8. In Godot, choose Import, pick `project.godot`, then press Play.

- `scripts/tuning.gd`: speeds, damage, sinking, round length. Change these first.
- `scripts/fighter.gd`: one dino, its moves and animation
- `scripts/cpu.gd`: the computer opponent
- `scripts/main.gd`: rounds, rocks, bones, meteors, menus
- `scripts/pad.gd`, `scripts/touch.gd`: keyboard, gamepad and touch controls
- `scripts/story.gd`, `scripts/daily.gd`, `scripts/survival.gd`, `scripts/tutorial.gd`: the other ways to play
- `scripts/badges.gd`, `scripts/skins.gd`: badges and dino colors

Credits: velociraptor sprites by Pixramen (https://pixramen.itch.io/2d-dino-character-velociraptor), recolored for player two. They are free to use in games but not to resell, so get your own copy from that page.
The Triceratops is slower, tougher and sinks faster, and charges with its horns instead of leaping. Its sprites (`art/trike1.png`, `art/trike2.png`) were made for this game.
The T. rex hits hardest and stomps the ground instead of leaping, so jump to avoid it. Its sprites (`art/rex1.png`, `art/rex2.png`) were also made for this game.
Silkscreen font by Jason Kottke, SIL Open Font License (`fonts/OFL.txt`).

Time tracking: the Godot Super-Wakatime plugin (MIT) in `addons/` sends editing time to Hackatime under the project name `bad-fossils`, taken from the folder name.

## Vercel

Every push to `main` goes live. `vercel.json` and `build.sh` tell Vercel to download Godot 4.8 and export the browser version into `public/`.
