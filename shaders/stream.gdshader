shader_type canvas_item;
render_mode unshaded;
// Water falling from a spout. head runs from 0 to 1 while it reaches the ground,
// tail follows when the spout runs dry. lava falls slower and glows.

global uniform float board_time;
uniform sampler2D surface : filter_linear, repeat_enable, source_color;
uniform float head = 0.0;
uniform float tail = 0.0;
uniform vec2 size = vec2(40.0, 200.0);
uniform float narrow = 0.72;
uniform bool lava = false;

void fragment() {
	vec2 p = UV * size;
	float y = UV.y;
	float wob = sin(p.y * 0.045 - board_time * 14.0) * 1.5 + sin(p.y * 0.11 - board_time * 23.0) * 0.8;
	float reach = (size.x * 0.5 - 3.0) * mix(1.0, narrow, sqrt(y));
	float side = abs(p.x - size.x * 0.5 + wob * y);
	float edge = reach + 1.3 * sin(p.y * 0.21 - board_time * 31.0);
	float a = clamp((edge - side) / 1.4 + 0.5, 0.0, 1.0);
	float torn = 0.05 * sin(p.x * 0.55 + board_time * 21.0) + 0.03 * sin(p.x * 1.3 - board_time * 17.0);
	a *= smoothstep(tail - 0.03, tail + 0.05, y + torn * step(0.001, tail));
	a *= 1.0 - smoothstep(head - 0.05, head, y + torn);
	vec3 near = texture(surface, vec2(p.x / 150.0, p.y / 330.0 - board_time * 2.3)).rgb;
	vec3 far = texture(surface, vec2(p.x / 90.0 + 0.4, p.y / 520.0 - board_time * 1.5)).rgb;
	vec3 c = pow(mix(near, far, 0.4), vec3(1.35)) * vec3(0.85, 1.1, 1.1);
	float rim = smoothstep(reach * 0.45, reach, side);
	c = mix(c, vec3(0.50, 0.93, 1.0), rim * 0.65);
	c = mix(c, vec3(0.72, 0.98, 1.0), smoothstep(0.80, 1.0, y) * 0.35);
	if (lava) {
		c = texture(surface, vec2(p.x / 170.0, p.y / 260.0 - board_time * 1.1)).rgb * vec3(1.15, 1.05, 1.0);
		c = mix(c, vec3(1.0, 0.72, 0.22), rim * 0.55) + vec3(0.12, 0.03, 0.0);
	}
	COLOR = vec4(c, a * (lava ? 1.0 : 0.95));
}
