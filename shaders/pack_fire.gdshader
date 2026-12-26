shader_type canvas_item;
render_mode unshaded;
// The fire of shaders/bonus/flames.gdshader as a drop that hangs on something: its
// foot is round, so it has no edge to stand on.

global uniform float board_time;
uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float t = board_time;
	float up = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	x += (noise(vec2(UV.x * 3.0, up * 3.0 - t * 2.6)) - 0.5) * 0.9 * up;
	float n = noise(vec2(x * 3.2 + 5.0, up * 2.4 - t * 3.0)) * 0.65 + noise(vec2(x * 7.0, up * 5.5 - t * 4.6)) * 0.35;
	float wide = 0.80 * sqrt(clamp(up / 0.26, 0.0, 1.0)) + 0.001;
	float body = (1.0 - pow(abs(x) / wide, 2.2)) * power;
	float f = body * (0.55 + 0.75 * n) - up * 1.02 - 0.30 * (1.0 - smoothstep(0.0, 0.16, up));
	vec3 c = mix(vec3(0.86, 0.13, 0.02), vec3(1.0, 0.46, 0.04), smoothstep(0.04, 0.24, f));
	c = mix(c, vec3(1.0, 0.80, 0.20), smoothstep(0.26, 0.52, f));
	c = mix(c, vec3(1.0, 0.97, 0.72), smoothstep(0.62, 0.95, f));
	COLOR = vec4(c, smoothstep(0.0, 0.05, f) * smoothstep(0.0, 0.10, up)) * COLOR.a;
}
