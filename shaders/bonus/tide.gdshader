shader_type canvas_item;
render_mode unshaded;
// The sea that takes the island. Red of the map says when the water arrives, .2
// at the painted shore and 1 at the feet of the explorer. Green stays dry: palms
// and rocks. The water is the painted lagoon again: foam, pale shallows, deep blue.

global uniform float board_time;
uniform sampler2D ripples : repeat_enable, filter_linear;
uniform float level = 0.17;

const vec2 SIZE = vec2(756.0, 1344.0);

void fragment() {
	vec2 p = UV * SIZE;
	float t = board_time;
	float swash = sin(t * 1.5 + p.x * 0.012 + p.y * 0.007) * 0.012;
	float here = texture(TEXTURE, UV).r;
	vec2 step_by = 7.0 / SIZE;
	float slope = length(vec2(texture(TEXTURE, UV + vec2(step_by.x, 0.0)).r - texture(TEXTURE, UV - vec2(step_by.x, 0.0)).r, texture(TEXTURE, UV + vec2(0.0, step_by.y)).r - texture(TEXTURE, UV - vec2(0.0, step_by.y)).r)) / 14.0;
	slope = max(slope, 0.0011);
	// Pixels behind the edge of the water, negative on dry sand.
	float edge = (sin(p.x * 0.11 + t * 0.8) + sin(p.y * 0.13 - t * 0.7) + sin((p.x + p.y) * 0.047 + t * 1.1)) * 1.7;
	float d = min((level + swash - here) / slope, 400.0) + edge + max(level - 1.0, 0.0) * 500.0;
	vec3 r = texture(ripples, p / vec2(210.0, 116.0) + vec2(t * 0.012, sin(t * 0.4) * 0.02)).rgb - 0.5;
	vec3 r2 = texture(ripples, p / vec2(170.0, 94.0) - vec2(t * 0.017, t * 0.008)).rgb - 0.5;
	vec3 shallow = vec3(0.66, 0.86, 0.72);
	vec3 lagoon = vec3(0.16, 0.74, 0.74);
	vec3 deep = vec3(0.07, 0.60, 0.70);
	vec3 c = mix(shallow, lagoon, smoothstep(4.0, 58.0, d));
	c = mix(c, deep, smoothstep(60.0, 190.0, d)) + (r + r2) * 1.5 * smoothstep(6.0, 40.0, d);
	float a = mix(0.62, 0.97, smoothstep(6.0, 52.0, d)) * smoothstep(-0.8, 0.8, d);
	// Two lines of foam: the edge, and the last wave behind it.
	float lace = 0.5 + 0.5 * sin(p.x * 0.31 + sin(p.y * 0.19) * 2.0 + t * 0.6) * sin(p.y * 0.27 + sin(p.x * 0.23) * 2.0);
	float foam = smoothstep(-0.8, 1.0, d) * (1.0 - smoothstep(5.0 + lace * 4.0, 8.0 + lace * 5.0, d));
	float back = 26.0 + sin(t * 0.9 + p.x * 0.02) * 6.0;
	float second = smoothstep(back - 4.0, back, d) * (1.0 - smoothstep(back, back + 5.0, d)) * smoothstep(0.25, 0.7, lace) * 0.6;
	c = mix(c, vec3(1.0, 0.995, 0.96), max(foam, second));
	a = max(a, max(foam * 0.97, second));
	// Wet sand ahead of the water.
	float wet = smoothstep(-26.0, -1.0, d) * (1.0 - step(0.0, d)) * 0.34;
	c = mix(vec3(0.45, 0.28, 0.12), c, clamp(a / max(a + wet, 0.001), 0.0, 1.0));
	a = max(a, wet);
	// Far outside the old shore the painted sea is there already.
	a *= smoothstep(0.004, 0.10, here);
	a *= 1.0 - texture(TEXTURE, UV).g;
	COLOR = vec4(c, a) * COLOR.a;
}
