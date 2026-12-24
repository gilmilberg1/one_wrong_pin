shader_type canvas_item;
// Gold lettering: light from above and one slow gleam passing through.

global uniform float board_time;
uniform float top = 0.0;
uniform float bottom = 90.0;
varying vec2 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float y = clamp((place.y - top) / (bottom - top), 0.0, 1.0);
	vec3 gold = mix(vec3(1.0, 0.93, 0.66), vec3(0.93, 0.62, 0.16), smoothstep(0.15, 0.62, y));
	gold = mix(gold, vec3(0.70, 0.36, 0.07), smoothstep(0.60, 1.0, y));
	float gleam = fract(board_time * 0.32) * 1500.0 - 300.0;
	gold += vec3(0.5, 0.42, 0.25) * exp(-pow((place.x + place.y * 0.6 - gleam) / 46.0, 2.0));
	float ink = max(COLOR.r, max(COLOR.g, COLOR.b));
	COLOR.rgb = mix(COLOR.rgb, gold, step(0.5, ink));
}
