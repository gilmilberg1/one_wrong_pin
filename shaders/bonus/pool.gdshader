shader_type canvas_item;
render_mode unshaded;
// The boiling pool of the gorge, rising between the two near cliffs. The sprite
// is the mask of those cliffs, as large as the backdrop. All lengths are pixels
// of the painting, row 0 is its first row.

global uniform float board_time;
uniform sampler2D lava : repeat_enable, filter_linear;
// Row where the pool begins at the back wall.
uniform float level = 1152.0;
// The part in front of the basket is drawn a second time over it.
uniform float front = 0.0;

const vec2 SIZE = vec2(756.0, 1844.0);
const float ABOVE = 230.0;

void fragment() {
	vec2 p = UV * SIZE - vec2(0.0, ABOVE);
	float t = board_time;
	float near = texture(TEXTURE, UV).r;
	float swell = sin(p.x * 0.045 + t * 1.7) * 2.6 + sin(p.x * 0.11 - t * 2.3) * 1.3;
	float d = p.y - level - swell;
	if (front > 0.5) {
		d = p.y - level - 92.0 - swell * 2.2 - sin(p.x * 0.019 - t * 0.9) * 5.0;
	}
	float open = 1.0 - near;
	// The painted pool, wider the closer it comes, mirrored on and on below.
	float deep = max(p.y - level, 0.0) / 188.0;
	vec2 at = vec2((p.x - 205.0) / 360.0, deep);
	at += vec2(sin(deep * 17.0 + t * 0.9), sin(p.x * 0.031 + t * 1.1) * 0.8) * 0.012;
	at += vec2(sin(deep * 41.0 - t * 1.6), cos(p.x * 0.07 - t * 1.3)) * 0.005;
	at.y = 1.0 - abs(1.0 - mod(at.y * 0.96 + 0.01, 2.0));
	vec3 c = texture(lava, clamp(at, vec2(0.004), vec2(0.996))).rgb;
	float hot = smoothstep(0.55, 1.0, c.r) * smoothstep(0.10, 0.62, c.g);
	c += vec3(0.34, 0.16, 0.02) * hot * (0.5 + 0.5 * sin(t * 2.4 + p.x * 0.03 + p.y * 0.05));
	c *= mix(1.0, 0.78, smoothstep(0.9, 2.4, deep));
	// Light where the pool touches rock, and along its far edge.
	float rim = max(texture(TEXTURE, UV + vec2(7.0, 0.0) / SIZE).r, texture(TEXTURE, UV - vec2(7.0, 0.0) / SIZE).r) * open;
	c = mix(c, vec3(1.0, 0.72, 0.20), rim * 0.55);
	float edge = 1.0 - smoothstep(0.0, front > 0.5 ? 9.0 : 7.0, d);
	c = mix(c, vec3(1.0, 0.80, 0.30), edge * 0.8);
	float a = smoothstep(-1.0, 1.0, d) * open;
	if (front < 0.5) {
		// Heat over the pool and on the cliffs beside it.
		float lift = level - p.y;
		float haze = exp(-max(lift, 0.0) / 62.0) * (0.42 + 0.06 * sin(t * 3.1)) * open;
		float glow = exp(-abs(lift) / 90.0) * 0.40 * near * smoothstep(120.0, 0.0, max(195.0 - p.x, p.x - 560.0));
		float other = max(haze, glow) * (1.0 - a);
		c = mix(vec3(1.0, 0.36, 0.06), c, a / max(a + other, 0.001));
		a = a + other;
	}
	COLOR = vec4(c, a) * COLOR.a;
}
