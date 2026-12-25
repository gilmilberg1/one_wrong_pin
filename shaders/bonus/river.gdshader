shader_type canvas_item;
render_mode unshaded;
// The lava stream over the meadow. Red of the map says when it arrives, green
// where its bed is.

global uniform float board_time;
uniform sampler2D lava : repeat_enable, filter_linear;
uniform float reach = 0.0;

const vec2 SIZE = vec2(370.0, 120.0);

void fragment() {
	vec4 m = texture(TEXTURE, UV);
	vec2 p = UV * SIZE;
	float t = board_time;
	float d = reach - m.r + (sin(p.x * 0.5 + p.y * 0.8) + sin(p.y * 1.1 - p.x * 0.23)) * 0.006;
	vec2 at = vec2(p.x / 74.0 + t * 0.16, p.y / 52.0 + sin(p.x * 0.09 + t) * 0.05);
	vec3 c = texture(lava, at).rgb;
	float hot = smoothstep(0.15, 0.8, c.g);
	c += vec3(0.25, 0.14, 0.02) * hot * (0.5 + 0.5 * sin(t * 2.6 + p.x * 0.12));
	// A thick bright snout, and scorched banks.
	c = mix(c, vec3(1.0, 0.86, 0.36), (1.0 - smoothstep(0.0, 0.035, d)) * 0.85);
	float inside = smoothstep(0.45, 0.75, m.g);
	c = mix(vec3(0.24, 0.07, 0.03), c, inside);
	COLOR = vec4(c, smoothstep(0.0, 0.25, m.g) * smoothstep(-0.004, 0.006, d)) * COLOR.a;
}
