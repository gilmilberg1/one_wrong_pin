shader_type canvas_item;
render_mode unshaded;
// The giant wave. Its left end goes on for ever, its foot melts into the sea.

global uniform float board_time;
uniform float fade = 1.0;

void fragment() {
	float t = board_time;
	vec2 uv = UV;
	uv += vec2(sin(uv.y * 17.0 - t * 3.1), sin(uv.x * 13.0 + t * 2.3) * 0.5) * 0.006 * smoothstep(0.0, 0.15, uv.x);
	vec2 at = clamp(uv, vec2(0.006, 0.0), vec2(1.0));
	vec4 c = texture(TEXTURE, at);
	// Streaks that climb up its back and face.
	float streak = sin((uv.x + 0.10 * sin(uv.y * 5.0)) * 70.0) * 0.5 + 0.5;
	float climb = smoothstep(0.70, 1.0, sin(uv.y * 26.0 + t * 5.0 + sin(uv.x * 31.0) * 2.0) * 0.5 + 0.5);
	float blue = smoothstep(0.15, 0.45, c.b - c.r);
	c.rgb += vec3(0.16, 0.14, 0.10) * streak * climb * blue;
	c.a *= 1.0 - smoothstep(0.88, 0.99, uv.y);
	COLOR = vec4(c.rgb, c.a * fade) * COLOR.a;
}
