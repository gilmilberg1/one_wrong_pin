shader_type canvas_item;
render_mode unshaded;
// Water or lava that stands in any vessel. The polygon is the room it may fill,
// surface is the height of the liquid on the board. Coordinates are board units.

global uniform float board_time;
uniform sampler2D grain : filter_linear, repeat_enable, source_color;
uniform float surface = 0.0;
uniform float bottom = 100.0;
uniform float swell = 2.4;
uniform bool lava = false;
uniform float shade = 1.0;

varying vec2 p;
varying vec4 tone;

void vertex() {
	p = VERTEX;
	tone = COLOR;
}

void fragment() {
	float t = board_time;
	float calm = clamp((bottom - surface) / 30.0, 0.0, 1.0);
	float wave = swell * calm * (sin(p.x * 0.045 + t * (lava ? 0.8 : 1.6)) + 0.55 * sin(p.x * 0.098 - t * (lava ? 1.1 : 2.3)));
	float d = p.y - surface - wave;
	float deep = clamp(d / max(bottom - surface, 60.0), 0.0, 1.0);
	float a = clamp(d + 0.5, 0.0, 1.0) * step(surface, bottom - 0.6);
	vec3 c;
	if (lava) {
		vec3 g = texture(grain, vec2(p.x / 230.0 + 0.02 * sin(t * 0.5 + p.y * 0.02), p.y / 170.0 + t * 0.015)).rgb;
		c = g * mix(1.18, 0.72, deep);
		c = mix(c, vec3(1.0, 0.78, 0.26), 0.85 * (1.0 - smoothstep(0.0, 5.0, d)));
		c += vec3(0.35, 0.12, 0.01) * (1.0 - smoothstep(0.0, 20.0, d));
	} else {
		vec2 q = p / vec2(520.0, 230.0) + 0.012 * vec2(sin(p.y * 0.05 + t), cos(p.x * 0.04 + t * 0.8));
		float net = dot(texture(grain, q + vec2(t * 0.012, 0.0)).rgb, vec3(0.2, 0.4, 0.4));
		c = mix(vec3(0.03, 0.55, 0.72), vec3(0.01, 0.25, 0.42), deep);
		c += vec3(0.06, 0.52, 0.62) * smoothstep(0.42, 1.0, net) * mix(0.34, 0.16, deep);
		c = mix(c, vec3(0.62, 0.97, 1.0), 0.92 * (1.0 - smoothstep(0.0, 3.2, d)));
		float second = p.y - surface - 11.0 - 1.4 * swell * calm * sin(p.x * 0.037 - t * 1.3 + 1.0);
		c = mix(c, vec3(0.34, 0.90, 0.98), 0.60 * exp(-second * second / 5.0));
		c += vec3(0.06, 0.26, 0.28) * (1.0 - smoothstep(0.0, 26.0, d));
		a *= mix(0.66, 0.90, smoothstep(4.0, 46.0, d));
		a = max(a, 0.95 * step(0.0, d) * (1.0 - smoothstep(0.0, 3.2, d)));
	}
	COLOR = vec4(c * shade, a) * tone;
}
