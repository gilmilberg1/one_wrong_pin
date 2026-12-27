shader_type canvas_item;
render_mode unshaded;
// The painted surface of the tank, gently alive.

uniform float time = 0.0;
varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	vec2 calm = min(UV, 1.0 - UV) * vec2(6.0, 4.0);
	float inside = clamp(min(calm.x, calm.y), 0.0, 1.0);
	vec2 drift = vec2(sin(UV.y * 26.0 + time * 1.7) * 0.007, sin(UV.x * 19.0 - time * 1.3) * 0.030 + sin(UV.x * 41.0 + time * 2.1) * 0.014);
	vec4 c = texture(TEXTURE, UV + drift * inside);
	c.a = texture(TEXTURE, UV).a;
	COLOR = c * tone;
}
