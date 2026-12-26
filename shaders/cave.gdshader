shader_type canvas_item;
render_mode unshaded;
// The painted cave behind room 13. Its alpha marks open water: 1 water, 0.5 the rest.
// The same picture once more in front, from the surface of the lake down, is what
// everything that falls disappears behind.

global uniform float board_time;
// 0 while there is a puzzle in front of it, 1 in full daylight.
uniform float daylight = 0.0;
uniform bool front = false;
// Row of the surface in painted pixels, for the picture in front.
uniform float surface = 1152.0;
const float ROWS = 1844.0;
const float ABOVE = 230.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 at = vec2(UV.x * 756.0, UV.y * ROWS - ABOVE);
	float t = board_time;
	float water = smoothstep(0.55, 0.95, texture(TEXTURE, UV).a);
	vec2 push = vec2(sin(at.y * 0.55 + t * 1.9) + 0.6 * sin(at.y * 0.23 - t * 1.3 + at.x * 0.02), 0.5 * sin(at.x * 0.09 + t * 1.6)) * water * (0.5 + (at.y - 930.0) * 0.004);
	vec4 c = texture(TEXTURE, UV + push / vec2(756.0, ROWS));
	float v = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	// Falling water glitters.
	float fall = smoothstep(0.42, 0.75, v) * (1.0 - water) * smoothstep(240.0, 300.0, at.y);
	c.rgb *= 1.0 + 0.07 * fall * sin(at.y * 0.13 - t * 6.0 + at.x * 0.21) * sin(at.y * 0.05 - t * 3.7 - at.x * 0.09);
	// Behind the puzzle: darker, bluer, and quietest in the middle where the pins are.
	float middle = 1.0 - smoothstep(250.0, 420.0, abs(at.x - 378.0)) * 0.35;
	vec3 calm = mix(vec3(v), c.rgb, 0.80) * vec3(0.62, 0.74, 0.88) * mix(1.12, 0.94, middle);
	c.rgb = mix(calm, c.rgb * 1.06, daylight);
	float a = 1.0;
	if (front) {
		float edge = surface + 1.6 * sin(at.x * 0.07 + t * 1.7) + 1.1 * sin(at.x * 0.17 - t * 2.3);
		a = smoothstep(edge - 3.0, edge + 13.0, at.y);
	}
	COLOR = vec4(c.rgb, a) * tint;
}
