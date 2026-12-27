shader_type canvas_item;
render_mode unshaded;
// Warms the painted gold when a ring is touched or hinted.

uniform float shine = 0.0;
// Radius around the ring centre that is moonstone instead of gold. 0 is none.
uniform float stone = 0.0;

// 1 is silver from ring to tip.
uniform float silver = 0.0;

#include "res://shaders/smooth.gdshaderinc"

varying vec4 tone;
varying vec2 spot;

void vertex() {
	tone = COLOR;
	spot = VERTEX;
}

void fragment() {
	vec4 c;
	SMOOTH_TAP(c, UV)
	c *= tone;
	float v = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	float in_stone = 1.0 - smoothstep(stone * 0.94, stone, length(spot));
	if (stone > 0.0) {
		vec3 pearl = mix(vec3(0.10, 0.16, 0.30), vec3(0.62, 0.78, 0.98), smoothstep(0.05, 0.62, v)) + vec3(0.36, 0.30, 0.22) * smoothstep(0.55, 0.95, v);
		pearl += vec3(0.10, 0.02, 0.12) * sin(spot.x * 0.16 + spot.y * 0.11) * v;
		c.rgb = mix(c.rgb, pearl, in_stone * 0.92);
	}
	c.rgb = mix(c.rgb, vec3(0.74, 0.86, 1.0) * smoothstep(0.02, 0.86, v) * 1.12, silver * 0.94);
	c.rgb += c.rgb * shine * 0.55 + vec3(1.0, 0.86, 0.50) * shine * v * 0.35;
	COLOR = c;
}
