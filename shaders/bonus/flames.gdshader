shader_type canvas_item;
render_mode unshaded;
// A painted looking fire that stands on the lower edge of its sheet.

global uniform float board_time;
uniform vec2 size = vec2(210.0, 250.0);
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
	float body = (1.0 - pow(abs(x) / 0.86, 2.2)) * power;
	float f = body * (0.55 + 0.75 * n) - up * 1.02;
	vec3 c = mix(vec3(0.86, 0.13, 0.02), vec3(1.0, 0.46, 0.04), smoothstep(0.02, 0.16, f));
	c = mix(c, vec3(1.0, 0.80, 0.20), smoothstep(0.16, 0.34, f));
	c = mix(c, vec3(1.0, 0.97, 0.72), smoothstep(0.36, 0.60, f));
	COLOR = vec4(c, smoothstep(0.0, 0.05, f) * smoothstep(0.0, 0.10, up)) * COLOR.a;
}
