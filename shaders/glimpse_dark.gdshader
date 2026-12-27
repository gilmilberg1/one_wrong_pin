shader_type canvas_item;
render_mode unshaded;
// Dims the board around what a held pin moves. Every light is a capsule: two
// ends in board units and a radius, all with one soft edge. Drawn once per pin into
// a small picture, white is dark, for glimpse_veil.gdshader.

uniform int count = 0;
uniform vec4 ends[32];
uniform float radii[32];
const float EDGE = 34.0;

varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float shade = 1.0;
	for (int i = 0; i < count; i++) {
		vec2 a = ends[i].xy;
		vec2 line = ends[i].zw - a;
		float along = clamp(dot(spot - a, line) / max(dot(line, line), 0.001), 0.0, 1.0);
		shade = min(shade, smoothstep(radii[i], radii[i] + EDGE, distance(spot, a + line * along)));
	}
	COLOR = vec4(vec3(shade), 1.0);
}
