extends ColorRect
## The "Lights out" match rule: a dark sheet over the arena with a soft hole around everything
## that glows. It lies above the dinos and below the score. game is main.gd.

const LAMPS := 32            # as many lights as the shader below can take
const DARKEST := 0.96

var game
var level := 0.0             # 0 lit, 1 dark

const CODE := "
shader_type canvas_item;
uniform vec3 lamps[32];      // x, y and reach of each light
uniform float level = 0.0;
varying vec2 at;
void vertex() { at = VERTEX - 20.0; }
void fragment() {
	vec2 p = floor(at) + 0.5;
	float lit = 0.0;
	for (int i = 0; i < 32; i++) {
		if (lamps[i].z > 0.0) lit = max(lit, 1.0 - distance(p, lamps[i].xy) / lamps[i].z);
	}
	float shade = 1.0 - clamp(lit * 2.5, 0.0, 1.0);
	COLOR = vec4(0.04, 0.02, 0.08, floor(shade * 5.0 + 0.5) / 5.0 * level);
}
"

func _init(g) -> void:
	game = g
	position = Vector2(-20, -20)     # a little larger than the screen, so shaking shows no edge
	size = Vector2(680, 400)
	z_index = 30
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	var s := Shader.new()
	s.code = CODE
	material = ShaderMaterial.new()
	material.shader = s

## The lights come back on whenever nobody is fighting.
func _physics_process(_d: float) -> void:
	var on: bool = game.rules.now == game.rules.DARK
	if game.mode in ["paused", "settings"] and on: return
	level = move_toward(level, 1.0 if on and game.mode == "fight" else 0.0, 0.03)
	visible = level > 0.0
	if not visible: return
	material.set_shader_parameter("level", level * DARKEST)
	material.set_shader_parameter("lamps", lamps())

## Dinos glow the most, bones just enough to be found, and meteors light up the ground they will hit.
func lamps() -> PackedVector3Array:
	var all := PackedVector3Array()
	for f in game.fighters: all.append(Vector3(f.position.x, f.position.y - 16.0 * f.px(), 62.0 + 16.0 * f.px()))
	for m in game.meteors: all.append(Vector3(m.x + (game.TAR_Y - m.y) * 0.25, m.y, 70.0))     # it falls at a slant
	for m in game.meteors: all.append(Vector3(m.x, game.ROCK_Y, 50.0))
	for b in game.nest.babies: all.append(Vector3(b.p.x, b.p.y - 8.0, 44.0))
	if not game.nest.egg.is_empty(): all.append(Vector3(game.nest.egg.p.x, game.nest.egg.p.y - 8.0, 40.0))
	for b in game.thrown: all.append(Vector3(b.p.x, b.p.y, 40.0))
	for b in game.bones: all.append(Vector3(b.p.x, b.p.y, 34.0))
	all.resize(LAMPS)          # the rest are zero, which gives no light
	return all
