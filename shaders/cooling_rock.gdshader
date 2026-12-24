shader_type canvas_item;
// Lava turning to stone. The front creeps from the splash outward, a hot line
// runs ahead of it and the cracks stay lit until the stone is cold.

global uniform float board_time;
uniform sampler2D heat_map : filter_linear, repeat_disable;
uniform float cool = 0.0;
uniform float glow = 1.0;
uniform vec2 origin = vec2(0.5, 0.0);

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	vec4 stone = texture(TEXTURE, UV);
	vec3 h = texture(heat_map, UV).rgb;
	float path = length((UV - origin) * vec2(1.0, 0.62)) * 0.95 + (h.r - 0.5) * 0.55 + 0.12;
	float front = cool * 1.25;
	float hard = smoothstep(path - 0.03, path + 0.03, front);
	float hot = hard * (1.0 - smoothstep(path + 0.02, path + 0.34, front));
	float flicker = 0.9 + 0.1 * sin(board_time * 5.0 + UV.x * 18.0);
	vec3 fire = mix(vec3(0.95, 0.20, 0.02), vec3(1.0, 0.72, 0.24), h.g);
	vec3 c = stone.rgb * mix(vec3(1.0), vec3(1.0, 0.55, 0.38), glow * 0.55);
	c += fire * (h.g * glow * 1.15 + h.b * glow * 0.22) * flicker;
	c = mix(c, vec3(0.92, 0.24, 0.02), hot * 0.55) + vec3(0.45, 0.20, 0.02) * hot * h.g;
	COLOR = vec4(c, stone.a * hard) * tone;
}
