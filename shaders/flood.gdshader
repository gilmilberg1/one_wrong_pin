shader_type canvas_item;
render_mode unshaded;
// Water that fills a whole room and is then sucked down in the middle, like the
// bowl of a toilet. The polygon is the room, surface the height of the water on
// the board, whirl how deep the funnel in it has become.

global uniform float board_time;
uniform sampler2D grain : filter_linear, repeat_enable, source_color;
uniform float surface = 1400.0;
uniform float bottom = 1400.0;
uniform float whirl = 0.0;
uniform float middle = 456.0;
uniform float spin = 0.0;

varying vec2 p;
varying vec4 tone;

void vertex() {
	p = VERTEX;
	tone = COLOR;
}

void fragment() {
	float t = board_time;
	float x = p.x - middle;
	float deep_here = max(bottom - surface, 1.0);
	// The funnel, and the waves on its way.
	float dip = whirl * min(deep_here * 0.92, 330.0) * exp(-abs(x) / 88.0);
	float wave = (4.0 + whirl * 7.0) * (sin(p.x * 0.030 + t * 3.1) + 0.6 * sin(p.x * 0.071 - t * 4.7));
	float top = surface + dip + wave;
	float d = p.y - top;
	float deep = clamp(d / max(bottom - surface, 60.0), 0.0, 1.0);
	// Seen from the front, rings of a whirl are bands that slant and run around.
	float slant = p.y * 0.030 - spin + sign(x) * sqrt(abs(x)) * 0.16;
	vec2 q = mix(p / vec2(520.0, 230.0) + 0.012 * vec2(sin(p.y * 0.05 + t), cos(p.x * 0.04 + t * 0.8)),
		vec2(x / 420.0 + spin * 0.23, slant * 0.32), min(whirl, 1.0));
	float net = dot(texture(grain, q).rgb, vec3(0.2, 0.4, 0.4));
	vec3 c = mix(vec3(0.05, 0.60, 0.78), vec3(0.01, 0.24, 0.42), deep);
	c += vec3(0.08, 0.52, 0.62) * smoothstep(0.42, 1.0, net) * mix(0.46, 0.26, deep);
	c += vec3(0.30, 0.42, 0.44) * min(whirl, 1.0) * smoothstep(0.55, 1.0, sin(slant * 3.0) * 0.5 + 0.5) * 0.45;
	// The far wall of the funnel stays visible behind it.
	float far = clamp(p.y - (surface + wave * 0.6), 0.0, 1.0) * (1.0 - clamp(d, 0.0, 1.0));
	vec3 back = mix(vec3(0.02, 0.36, 0.52), vec3(0.0, 0.10, 0.20), clamp((p.y - surface) / max(dip, 1.0), 0.0, 1.0));
	back += vec3(0.10, 0.34, 0.38) * smoothstep(0.35, 1.0, sin(p.y * 0.075 - spin * 2.0 - x * 0.02) * 0.5 + 0.5) * 0.5;
	c = mix(c, vec3(0.70, 0.98, 1.0), 0.92 * (1.0 - smoothstep(0.0, 4.5, d)));
	c += vec3(0.06, 0.26, 0.28) * (1.0 - smoothstep(0.0, 30.0, d));
	float a = clamp(d + 0.5, 0.0, 1.0) * mix(0.74, 0.93, smoothstep(4.0, 60.0, d));
	a = max(a, 0.96 * step(0.0, d) * (1.0 - smoothstep(0.0, 4.5, d)));
	c = mix(back, c, clamp(d, 0.0, 1.0));
	a = max(a, far * 0.86);
	COLOR = vec4(c, a * step(surface, bottom - 1.0)) * tone;
}
