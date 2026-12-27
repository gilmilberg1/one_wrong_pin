shader_type canvas_item;
render_mode unshaded;
// Painted flames that lick from side to side, more the higher they are.

uniform float time = 0.0;
varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	float up = 1.0 - UV.y;
	float lick = sin(time * 7.3 + UV.y * 9.0) * 0.5 + sin(time * 12.1 + UV.y * 17.0) * 0.3 + sin(time * 4.1) * 0.35;
	vec2 at = UV + vec2(lick * 0.05 * up * up, sin(time * 9.0 + UV.x * 11.0) * 0.022 * up);
	vec4 c = texture(TEXTURE, at) * step(0.0, at.x) * step(at.x, 1.0) * step(0.0, at.y);
	c.rgb *= 1.0 + 0.10 * sin(time * 10.7 + UV.x * 5.0);
	COLOR = c * tone;
}
