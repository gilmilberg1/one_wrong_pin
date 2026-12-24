shader_type canvas_item;
render_mode unshaded;
// Warms the painted gold when a ring is touched or hinted.

uniform float shine = 0.0;

#include "res://shaders/smooth.gdshaderinc"

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	vec4 c;
	SMOOTH_TAP(c, UV)
	c *= tone;
	float v = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	c.rgb += c.rgb * shine * 0.55 + vec3(1.0, 0.86, 0.50) * shine * v * 0.35;
	COLOR = c;
}
