shader_type canvas_item;
render_mode unshaded;
// A painted tank whose water line can sink. level 1 is full as painted.

global uniform float board_time;
uniform float level = 1.0;
uniform float swell = 2.4;

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * size;
	float t = board_time;
	float hold = smoothstep(0.0, 0.05, UV.x) * smoothstep(0.0, 0.05, 1.0 - UV.x) * smoothstep(0.0, 0.12, 1.0 - UV.y);
	vec2 shift = vec2(2.0 * sin(p.y * 0.035 + t * 0.9), swell * (sin(p.x * 0.021 + t * 1.3) + 0.5 * sin(p.x * 0.047 - t * 1.9)) * (1.0 - UV.y)) * hold;
	vec2 at = UV + shift * TEXTURE_PIXEL_SIZE;
	at.y -= (1.0 - level) * 0.96;
	vec4 c = texture(TEXTURE, at);
	c.a *= step(0.0, at.y) * smoothstep(0.0, 0.04, level);
	COLOR = c * tone;
}
