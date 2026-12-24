shader_type canvas_item;
// The painted stone carries baked fire light. This takes it out where the lava
// left (light 0), keeps it as painted (1) or strengthens it (above 1).
// light_map: R is the funnel, G is the trench.

global uniform float board_time;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform float funnel_light = 1.0;
uniform float trench_light = 1.0;

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 where = texture(light_map, UV).rg;
	float value = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	float fire = smoothstep(1.42, 2.1, c.r / max(c.g, 0.02)) * smoothstep(0.06, 0.2, c.r);
	vec3 cold = value * vec3(1.18, 0.95, 0.78);
	float off = where.r * (1.0 - min(funnel_light, 1.0)) + where.g * (1.0 - min(trench_light, 1.0));
	c.rgb = mix(c.rgb, cold, clamp(off, 0.0, 1.0) * fire);
	float extra = where.r * max(funnel_light - 1.0, 0.0) + where.g * max(trench_light - 1.0, 0.0);
	extra *= 0.92 + 0.08 * sin(board_time * 7.0) * sin(board_time * 4.3);
	c.rgb += (0.12 + value) * vec3(1.0, 0.36, 0.06) * extra;
	COLOR = vec4(c.rgb, c.a) * tone;
}
