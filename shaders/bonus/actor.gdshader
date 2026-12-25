shader_type canvas_item;
render_mode unshaded;
// A painted hero: hidden below a row while it stands in water, sooty after lava,
// warmed by the light of it.

uniform float hidden_from = 5000.0;
uniform float soot = 0.0;
// Share of the picture, from its top, that stays clean.
uniform float soot_from = 0.0;
uniform float heat = 0.0;
varying float row;
varying vec4 tone;

void vertex() {
	row = VERTEX.y;
	tone = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * tone;
	float v = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(v) * vec3(0.50, 0.42, 0.40), soot * 0.72 * smoothstep(soot_from - 0.12, soot_from + 0.01, UV.y));
	c.rgb += vec3(0.42, 0.13, 0.0) * heat * (0.25 + v) * UV.y;
	c.a *= 1.0 - smoothstep(hidden_from - 2.5, hidden_from + 2.5, row + sin(VERTEX.x * 0.07) * 1.5);
	COLOR = c;
}
