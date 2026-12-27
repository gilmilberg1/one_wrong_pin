shader_type canvas_item;
render_mode unshaded;
// For a CanvasGroup: its pictures together as one pale copy with a bright rim.
// body 0 leaves only the rim, for the thing itself.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 tint : source_color = vec4(1.0, 0.76, 0.34, 1.0);
uniform float body = 0.5;
uniform float wash = 0.35;
uniform float gain = 1.0;
uniform float rim = 2.4;
// A soft light around the rim, as gold has near a lamp.
uniform float halo = 9.0;
uniform float show = 1.0;

float solid(vec2 at) {
	return smoothstep(0.25, 0.75, textureLod(screen_texture, at, 0.0).a);
}

void fragment() {
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	c.rgb /= max(c.a, 0.001);
	float near = 0.0;
	float far = 0.0;
	for (int i = 0; i < 12; i++) {
		float turn = float(i) * 0.5236;
		near = max(near, solid(SCREEN_UV + vec2(cos(turn), sin(turn)) * rim * SCREEN_PIXEL_SIZE));
		far += solid(SCREEN_UV + vec2(cos(turn), sin(turn)) * halo * SCREEN_PIXEL_SIZE) / 12.0;
	}
	float edge = near * (1.0 - solid(SCREEN_UV));
	vec4 pale = vec4(mix(c.rgb * gain, tint.rgb, wash), c.a * body);
	pale = mix(vec4(tint.rgb, far * 0.45), pale, solid(SCREEN_UV));
	COLOR = mix(pale, vec4(tint.rgb, 0.9), edge);
	COLOR.a *= show;
}
