shader_type canvas_item;
render_mode unshaded;
// The whole tank coming down at once on the home screen: narrow at the hole, wide on
// the ground, leaning to the left. head and tail run from 0 to 1.

uniform sampler2D surface : filter_linear, repeat_enable, source_color;
uniform float head = 0.0;
uniform float tail = 0.0;
uniform float time = 0.0;
// Middle and half width of the water at the top and on the ground, as shares of the width.
uniform vec4 shape = vec4(0.6, 0.08, 0.4, 0.4);

void fragment() {
	float y = UV.y;
	float open = pow(y, 0.72);
	float half_width = mix(shape.y, shape.w, open);
	float middle = mix(shape.x, shape.z, open);
	float across = (UV.x - middle) / half_width;
	float torn = 0.045 * sin(across * 9.0 + time * 17.0) + 0.03 * sin(across * 23.0 - time * 11.0);
	float edge = 1.0 + 0.05 * sin(y * 21.0 - time * 26.0) + 0.03 * sin(y * 47.0 - time * 37.0);
	float a = smoothstep(edge, edge - 0.09, abs(across));
	a *= 1.0 - smoothstep(head - 0.05, head, y + torn);
	a *= smoothstep(tail - 0.04, tail + 0.04, y + torn + 0.001);
	vec3 near = texture(surface, vec2(across * 0.62 + 0.5, y * 1.15 - time * 2.3)).rgb;
	vec3 far = texture(surface, vec2(across * 0.95 + 0.2, y * 0.8 - time * 1.5)).rgb;
	vec3 c = mix(near, far, 0.35);
	c = mix(c, vec3(0.78, 0.97, 1.0), smoothstep(0.72, 1.0, abs(across)) * 0.45 + smoothstep(0.75, 1.0, y) * 0.35);
	COLOR = vec4(c, a * 0.96);
}
