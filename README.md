# Bad Dinos

**[Play it in your browser](https://bad-fossils.vercel.app)**

Two dinos (raptor, Triceratops or T. rex) fight over bones in a tar pit while an asteroid falls. Bones make you bigger and stronger, but big dinos sink faster. Heaviest dino when it lands wins. Play against the computer or a friend on the same keyboard.

Made with Godot 4.8. In Godot, choose Import, pick `project.godot`, then press Play.

- `scripts/tuning.gd`: speeds, damage, sinking, round length. Change these first.
- `scripts/fighter.gd`: one dino, its moves and animation
- `scripts/cpu.gd`: the computer opponent
- `scripts/main.gd`: rounds, rocks, bones, meteors, menus
- `scripts/pad.gd`, `scripts/touch.gd`: keyboard, gamepad and touch controls

Credits: velociraptor sprites by Pixramen (https://pixramen.itch.io/2d-dino-character-velociraptor), recolored for player two. They are free to use in games but not to resell, so get your own copy from that page.
The Triceratops is slower, tougher and sinks faster, and charges with its horns instead of leaping. Its sprites (`art/trike1.png`, `art/trike2.png`) were made for this game.
The T. rex hits hardest and stomps the ground instead of leaping, so jump to avoid it. Its sprites (`art/rex1.png`, `art/rex2.png`) were also made for this game.
Silkscreen font by Jason Kottke, SIL Open Font License (`fonts/OFL.txt`).

Time tracking: the Godot Super-Wakatime plugin (MIT) in `addons/` sends editing time to Hackatime under the project name `bad-fossils`, taken from the folder name.

## Vercel

Every push to `main` goes live. `vercel.json` and `build.sh` tell Vercel to download Godot 4.8 and export the browser version into `public/`.
