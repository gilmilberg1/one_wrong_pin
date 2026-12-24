shader_type canvas_item;
render_mode unshaded;
// Shared look of a rig's flat parts: fire light, and soot after a mishap.

uniform vec3 light = vec3(0.0);
uniform float soot = 0.0;
uniform float lamp = 1.0;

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
	float bright = smoothstep(0.72, 0.95, v) * step(c.b, c.r);
	c.rgb = mix(c.rgb, c.rgb * vec3(0.42, 0.40, 0.38), bright * (1.0 - lamp));
	c.rgb += (0.15 + v) * light;
	c.rgb = mix(c.rgb, vec3(v * 0.46) * vec3(1.0, 0.95, 0.92) + light * 0.12 + vec3(0.05, 0.043, 0.042), soot);
	COLOR = c;
}
