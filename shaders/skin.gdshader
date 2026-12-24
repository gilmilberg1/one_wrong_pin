shader_type canvas_item;
render_mode unshaded;
// Four-bone skinning for a painted cut-out. Vertex colour holds the weights.
// Bones run in order, each one turns around its pivot and then moves.

uniform vec4 bone_a = vec4(0.0); // pivot xy, angle, stretch along nothing (spare)
uniform vec2 move_a = vec2(0.0);
uniform vec4 bone_b = vec4(0.0);
uniform vec2 move_b = vec2(0.0);
uniform vec4 bone_c = vec4(0.0);
uniform vec2 move_c = vec2(0.0);
uniform vec4 bone_d = vec4(0.0);
uniform vec2 move_d = vec2(0.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 light = vec3(0.0);
uniform float soot = 0.0;

#include "res://shaders/smooth.gdshaderinc"

vec2 bend(vec2 p, vec4 bone, vec2 move, float w) {
	float angle = bone.z * w;
	float c = cos(angle);
	float s = sin(angle);
	vec2 q = p - bone.xy;
	return bone.xy + vec2(q.x * c - q.y * s, q.x * s + q.y * c) + move * w;
}

void vertex() {
	vec4 w = COLOR;
	VERTEX = bend(VERTEX, bone_a, move_a, w.r);
	VERTEX = bend(VERTEX, bone_b, move_b, w.g);
	VERTEX = bend(VERTEX, bone_c, move_c, w.b);
	VERTEX = bend(VERTEX, bone_d, move_d, w.a);
	COLOR = vec4(1.0);
}

void fragment() {
	vec4 c;
	SMOOTH_TAP(c, UV)
	float v = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	c.rgb = c.rgb * tint.rgb + (0.15 + v) * light;
	c.rgb = mix(c.rgb, vec3(v * 0.46) * vec3(1.0, 0.95, 0.92) + light * 0.12 + vec3(0.05, 0.043, 0.042), soot);
	COLOR = vec4(c.rgb, c.a * tint.a);
}
