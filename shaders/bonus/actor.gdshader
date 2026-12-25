shader_type canvas_item;
render_mode unshaded;
// A painted hero: hidden below a row while it stands in water, sooty after lava,
// warmed by the light of it. Fear widens the painted eyes and opens the mouth.

uniform float hidden_from = 5000.0;
uniform float soot = 0.0;
// Share of the picture, from its top, that stays clean.
uniform float soot_from = 0.0;
uniform float heat = 0.0;
// Middle and radius of the eyes and the mouth, in pixels of the picture.
uniform vec3 eye_a = vec3(0.0);
uniform vec3 eye_b = vec3(0.0);
uniform vec3 mouth = vec3(0.0);
uniform float wide = 0.0;
uniform float gape = 0.0;
uniform float pale = 0.0;
varying vec4 tone;

void vertex() {
	tone = COLOR;
}

// Where to look up the picture so that a round part of it seems larger.
vec2 grow(vec2 p, vec3 spot, vec2 by) {
	vec2 d = (p - spot.xy) / max(spot.z, 0.01);
	float k = max(1.0 - dot(d, d), 0.0);
	return spot.xy + d * spot.z / mix(vec2(1.0), by, k * (2.0 - k));
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float row = p.y;
	if (wide + gape > 0.0) {
		p = grow(p, eye_a, vec2(1.0 + 0.75 * wide, 1.0 + 1.05 * wide));
		p = grow(p, eye_b, vec2(1.0 + 0.75 * wide, 1.0 + 1.05 * wide));
		p = grow(p, mouth, vec2(1.0 + 0.55 * gape, 1.0 + 1.9 * gape));
	}
	vec4 c = texture(TEXTURE, p * TEXTURE_PIXEL_SIZE) * tone;
	float v = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(v) * vec3(0.50, 0.42, 0.40), soot * 0.72 * smoothstep(soot_from - 0.12, soot_from + 0.01, UV.y));
	c.rgb += vec3(0.42, 0.13, 0.0) * heat * (0.25 + v) * UV.y;
	c.a *= 1.0 - smoothstep(hidden_from - 2.5, hidden_from + 2.5, row + sin(UV.x * 9.0) * 1.5);
	c.rgb = mix(c.rgb, vec3(v) * vec3(0.92, 1.0, 1.12) + 0.06, pale * 0.35);
	COLOR = c;
}
