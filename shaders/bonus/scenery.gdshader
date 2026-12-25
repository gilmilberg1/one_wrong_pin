shader_type canvas_item;
render_mode unshaded;
// The painted backdrop. Its water glitters and moves a little, below a row.

global uniform float board_time;
uniform sampler2D ripples : repeat_enable, filter_linear;
uniform float water_from = 5000.0;
uniform float lava_from = 5000.0;

const vec2 SIZE = vec2(756.0, 1844.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 p = UV * SIZE - vec2(0.0, 230.0);
	if (p.y > water_from) {
		float sea = smoothstep(0.24, 0.40, c.b - c.r) * smoothstep(0.02, 0.10, c.b - c.g + 0.14);
		float t = board_time;
		vec2 bend = vec2(sin(p.y * 0.09 + t * 1.6), sin(p.x * 0.07 + t * 1.3)) * 1.3 * sea;
		vec4 moved = texture(TEXTURE, UV + bend / SIZE);
		c = mix(c, moved, step(0.24, moved.b - moved.r));
		vec3 r = texture(ripples, p / vec2(210.0, 116.0) + vec2(t * 0.015, sin(t * 0.5) * 0.03)).rgb - 0.5;
		c.rgb += r * 0.55 * sea;
	}
	if (p.y > lava_from) {
		// Lava glows in slow waves that run down with it.
		float hot = smoothstep(0.45, 0.80, c.r - c.b) * smoothstep(0.20, 0.55, c.g);
		float wave = sin(p.y * 0.035 - board_time * 2.6 + sin(p.x * 0.04) * 1.5) * 0.5 + 0.5;
		c.rgb += vec3(0.30, 0.20, 0.06) * hot * wave;
	}
	COLOR = c;
}
