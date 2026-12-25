shader_type canvas_item;
render_mode unshaded;
// Lava that pours over the ledge. The sheet is a white square, stretched. span
// is its size in pixels of the painting.

global uniform float board_time;
uniform sampler2D lava : repeat_enable, filter_linear;
uniform vec2 span = vec2(60.0, 200.0);

void fragment() {
	vec2 p = UV * span;
	float t = board_time;
	float mid = abs(p.x - span.x * 0.5) / (span.x * 0.5);
	float ragged = sin(p.y * 0.11 - t * 7.0) * 0.07 + sin(p.y * 0.27 - t * 11.0) * 0.05;
	float wide = mix(0.62, 0.86, smoothstep(0.0, 70.0, p.y)) + ragged;
	vec3 c = texture(lava, vec2(p.y / 260.0 - t * 0.9, p.x / 46.0 + sin(p.y * 0.03 - t * 2.0) * 0.05)).rgb;
	c = mix(c, vec3(1.0, 0.84, 0.36), smoothstep(0.55, 0.0, mid) * 0.45);
	c *= mix(1.0, 0.62, smoothstep(0.45, 1.0, mid / wide));
	float tip = 1.0 - smoothstep(span.y - 14.0 + sin(p.x * 0.4 + t * 9.0) * 5.0, span.y, p.y + mid * 14.0);
	COLOR = vec4(c, (1.0 - smoothstep(wide - 0.10, wide, mid)) * tip * smoothstep(0.0, 5.0, p.y - mid * mid * 12.0)) * COLOR.a;
}
