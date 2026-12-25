shader_type canvas_item;
render_mode unshaded;
// The soft shadow of a pin. Over the gorge it only falls on the near cliffs.

uniform sampler2D ground : hint_default_white, filter_linear;
uniform vec2 origin = vec2(0.0);
uniform float unit = 1.0;
varying vec2 spot;
varying float seen;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	seen = COLOR.a;
}

void fragment() {
	vec2 s = TEXTURE_PIXEL_SIZE * 5.0;
	float a = texture(TEXTURE, UV).a * 0.36;
	a += (texture(TEXTURE, UV + vec2(s.x, 0.0)).a + texture(TEXTURE, UV - vec2(s.x, 0.0)).a + texture(TEXTURE, UV + vec2(0.0, s.y)).a + texture(TEXTURE, UV - vec2(0.0, s.y)).a) * 0.16;
	vec2 at = ((spot - origin) / unit / 1.244709 + vec2(0.0, 230.0)) / vec2(756.0, 1844.0);
	COLOR = vec4(0.05, 0.02, 0.03, a * 0.50 * texture(ground, at).r * seen);
}
