shader_type canvas_item;
render_mode unshaded;
// A plain painted sprite with clean edges at small sizes.
#include "res://shaders/smooth.gdshaderinc"

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	vec4 c;
	SMOOTH_TAP(c, UV)
	COLOR = c * tone;
}
