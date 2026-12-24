shader_type canvas_item;
// Iron that carries heat from a tank to the floor. heat_map: G how much of the
// iron glows, B how far along the way it is, 0 at the tank and 1 at the end.

global uniform float board_time;
uniform sampler2D heat_map : filter_linear, repeat_disable;
uniform float cool = 0.0; // 0 glowing, 1 cold. The end stays hot the longest.

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	vec4 iron = texture(TEXTURE, UV);
	vec3 h = texture(heat_map, UV).rgb;
	float hot = 1.0 - smoothstep(h.b * 0.55, h.b * 0.55 + 0.45, cool);
	float wave = 0.5 + 0.5 * sin(h.b * 17.0 - board_time * 4.2);
	float beat = 0.88 + 0.12 * sin(board_time * 2.3);
	float core = h.g * hot * (0.62 + 0.38 * wave) * beat;
	vec3 fire = mix(vec3(0.85, 0.10, 0.01), vec3(1.0, 0.50, 0.08), smoothstep(0.15, 0.60, core));
	fire = mix(fire, vec3(1.0, 0.86, 0.45), smoothstep(0.62, 0.98, core));
	float grain = 0.75 + 0.9 * dot(iron.rgb, vec3(0.30, 0.59, 0.11));
	vec3 c = mix(iron.rgb, fire * grain, smoothstep(0.02, 0.42, core) * 0.94);
	c += vec3(0.30, 0.07, 0.01) * hot * (1.0 - h.g) * 0.5;
	COLOR = vec4(c, iron.a) * tone;
}
