shader_type canvas_item;
render_mode unshaded;
// For a CanvasGroup: its pictures together as one pale copy with a bright rim.
// body 0 leaves only the rim, for the thing itself.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 tint : source_color = vec4(1.0, 0.93, 0.74, 1.0);
uniform float body = 0.5;
uniform float wash = 0.35;
uniform float rim = 3.2;
uniform float show = 1.0;

float solid(vec2 at) {
	return smoothstep(0.25, 0.75, textureLod(screen_texture, at, 0.0).a);
}

void fragment() {
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	c.rgb /= max(c.a, 0.001);
	float near = 0.0;
	for (int i = 0; i < 12; i++) {
		float turn = float(i) * 0.5236;
		near = max(near, solid(SCREEN_UV + vec2(cos(turn), sin(turn)) * rim * SCREEN_PIXEL_SIZE));
	}
	float edge = near * (1.0 - solid(SCREEN_UV));
	vec4 pale = vec4(mix(c.rgb, tint.rgb, wash), c.a * body);
	COLOR = mix(pale, vec4(tint.rgb, 0.95), edge);
	COLOR.a *= show;
}
