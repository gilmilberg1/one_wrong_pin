shader_type canvas_item;
render_mode unshaded;
// Lake ice that breaks into floes down to a row and drifts on dark water. The
// sprite is the backdrop once more. Lengths are pixels of the painting.

global uniform float board_time;
uniform sampler2D ripples : repeat_enable, filter_linear;
uniform sampler2D lake : filter_linear;
uniform float front = 402.0;
uniform vec3 deep : source_color = vec3(0.11, 0.37, 0.53);

const vec2 SIZE = vec2(756.0, 1844.0);
const float CELL = 92.0;

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

void fragment() {
	vec2 p = UV * SIZE - vec2(0.0, 230.0);
	float t = board_time;
	vec2 g = p / CELL;
	vec2 id = floor(g);
	vec2 best = vec2(0.0);
	vec2 mid = vec2(0.0);
	float near = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = id + vec2(float(x), float(y));
			vec2 q = o + 0.15 + 0.7 * hash(o);
			float d = distance(g, q);
			if (d < near) {
				near = d;
				mid = q;
				best = o;
			}
		}
	}
	// Distance to the nearest edge of the cell.
	float edge = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = best + vec2(float(x), float(y));
			vec2 q = o + 0.15 + 0.7 * hash(o);
			if (distance(q, mid) > 0.01) {
				edge = min(edge, dot(0.5 * (mid + q) - g, normalize(q - mid)));
			}
		}
	}
	edge *= CELL;
	vec2 h = hash(best + 7.0);
	float row = mid.y * CELL + (h.x - 0.5) * 34.0;
	float gone = front - row;
	float broken = smoothstep(0.0, 10.0, gone);
	float gap = 2.0 + clamp(gone * 0.085, 0.0, 17.0) + sin(t * 1.3 + h.y * 20.0) * 1.2;
	vec4 here = texture(TEXTURE, UV);
	float wet = smoothstep(0.35, 0.65, texture(lake, UV).r) * smoothstep(406.0, 414.0, p.y);
	vec3 water = deep + (texture(ripples, p / vec2(210.0, 116.0) + vec2(t * 0.02, 0.0)).rgb - 0.5) * 0.5;
	// A floe keeps its ice, a white rim above and a dark wet one below.
	float floe = smoothstep(gap - 1.2, gap + 1.2, edge);
	vec3 ice = mix(here.rgb, vec3(0.93, 0.985, 1.0), 0.45 + 0.35 * (1.0 - smoothstep(gap + 2.0, gap + 8.0, edge)));
	vec3 c = mix(mix(water, deep * 0.55, (1.0 - smoothstep(gap - 9.0, gap, gap - edge)) * 0.4), ice, floe);
	// Cracks run ahead of the water.
	float ahead = smoothstep(150.0, 0.0, -gone) * (1.0 - broken);
	float crack = (1.0 - smoothstep(0.6, 1.0 + 2.6 * ahead, edge)) * smoothstep(0.05, 0.5, ahead);
	vec3 whole = mix(here.rgb, vec3(0.05, 0.22, 0.36), crack * 0.9);
	COLOR = vec4(mix(whole, c, broken), max(broken, crack) * wet) * COLOR.a;
}
