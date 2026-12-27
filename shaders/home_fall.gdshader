shader_type canvas_item;
render_mode unshaded;
// Water out of the opened stone, in an arc onto his helmet. It is made of strands: the
// sides fray by themselves, and it thins out into single strands when the tank runs dry.
// head runs from 0 to 1 while it comes down, tail when its end follows, flow is how much
// water there is.

uniform sampler2D surface : filter_linear, repeat_enable, source_color;
uniform float head = 0.0;
uniform float tail = 0.0;
uniform float flow = 1.0;
uniform float time = 0.0;
uniform vec2 size = vec2(300.0, 240.0);
// Where it leaves the stone, and how far it goes to the side and down until the helmet.
uniform vec2 mouth = vec2(200.0, 10.0);
uniform vec2 way = vec2(-104.0, 170.0);
uniform vec2 half_width = vec2(41.0, 45.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 9371.7);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * size - mouth;
	// The moment of the fall at this height: some speed at the start, then gravity.
	float t = (-0.42 + sqrt(max(0.0, 0.1764 + 2.32 * p.y / way.y))) / 1.16;
	float across = (p.x - way.x * t) / mix(half_width.x, half_width.y, t);
	float fine = noise(vec2(across * 9.0, t * 2.2 - time * 7.0));
	float wide = noise(vec2(across * 3.5 + 7.0, t * 1.1 - time * 4.6));
	float strands = fine * 0.55 + wide * 0.45;
	float a = smoothstep(1.0, 0.62, abs(across) + (strands - 0.5) * mix(0.35, 0.95, t));
	float dry = 1.0 - flow;
	a *= smoothstep(dry * 1.1 - 0.22, dry * 1.1 + 0.10, strands);
	a *= smoothstep(head, head - 0.16, t + (wide - 0.5) * 0.36);
	a *= smoothstep(tail - 0.02, tail + 0.20, t + (fine - 0.5) * 0.34 + 0.001);
	a *= step(0.0, p.y) * smoothstep(1.16, 0.98, t + (fine - 0.5) * 0.16);
	vec3 paint = texture(surface, vec2(across * 0.34 + 0.5, t * 0.55 - time * 2.1)).rgb;
	vec3 c = mix(vec3(0.10, 0.44, 0.55), vec3(0.42, 0.86, 0.92), strands);
	c = mix(c, paint, 0.45);
	c += vec3(0.75, 0.90, 0.92) * pow(fine, 5.0) * 0.9;
	c = mix(c, vec3(0.86, 0.98, 1.0), smoothstep(0.70, 1.05, t) * 0.55);
	COLOR = vec4(c, a * mix(0.88, 0.80, t));
}
