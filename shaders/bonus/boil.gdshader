shader_type canvas_item;
render_mode unshaded;
// The hot spring that rises. It begins as the painted pool and grows wider.
// Lengths are board units.

global uniform float board_time;
uniform sampler2D ripples : repeat_enable, filter_linear;
uniform vec2 corner = vec2(0.0);
uniform vec2 size = vec2(100.0);
uniform float level = 1240.0;
uniform float grown = 0.0;

float bubble(vec2 p, float cell, float t) {
	vec2 id = floor(p / cell);
	float h = fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5453);
	float age = fract(t * (0.5 + 0.5 * h) + h * 7.0);
	vec2 mid = (id + 0.5 + 0.25 * vec2(sin(h * 40.0), cos(h * 60.0))) * cell;
	float r = cell * 0.30 * age;
	float d = length((p - mid) * vec2(1.0, 1.7));
	return smoothstep(4.0, 0.0, abs(d - r)) * (1.0 - age) * step(0.35, h);
}

void fragment() {
	vec2 p = corner + UV * size;
	float t = board_time;
	float open = 1.0 - smoothstep(0.0, 0.45, grown);
	float bend = pow((p.x - 470.0) / 430.0, 2.0);
	float swell = sin(p.x * 0.021 + t * 2.1) * 5.0 + sin(p.x * 0.057 - t * 3.3) * 3.0;
	float d = p.y - level - swell * (1.0 - open * 0.7) - 150.0 * bend * open;
	float deep = max(d, 0.0);
	vec3 c = mix(vec3(0.97, 0.70, 0.10), vec3(0.96, 0.86, 0.26), smoothstep(0.0, 16.0, deep));
	c = mix(c, vec3(0.26, 0.82, 0.74), smoothstep(12.0, 44.0, deep));
	c = mix(c, vec3(0.13, 0.62, 0.86), smoothstep(50.0, 190.0, deep));
	c = mix(c, vec3(0.12, 0.44, 0.80), smoothstep(200.0, 620.0, deep));
	vec2 at = p / vec2(620.0, 150.0) + vec2(sin(t * 0.7 + p.y * 0.012) * 0.02, -t * 0.07);
	vec3 r = texture(ripples, at).rgb - 0.5;
	c += r * 0.95 * smoothstep(20.0, 60.0, deep);
	float white = max(bubble(p, 74.0, t), bubble(p + 31.0, 46.0, t * 1.3)) * smoothstep(8.0, 40.0, deep);
	c = mix(c, vec3(1.0), white * 0.85);
	c = mix(c, vec3(1.0, 1.0, 0.94), (1.0 - smoothstep(2.0, 9.0, d)) * 0.9);
	COLOR = vec4(c, smoothstep(-1.5, 1.5, d) * smoothstep(0.0, 0.10, grown) * mix(0.90, 1.0, smoothstep(0.0, 200.0, deep))) * COLOR.a;
}
