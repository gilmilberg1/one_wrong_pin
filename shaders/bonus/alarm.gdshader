shader_type canvas_item;
render_mode unshaded;
// Light of the danger at the edges of the screen. It beats faster than it grows.

uniform vec4 tint : source_color = vec4(1.0, 0.25, 0.02, 1.0);
uniform float level = 0.0;

void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float edge = 1.0 - (1.0 - smoothstep(0.62, 1.05, d.x)) * (1.0 - smoothstep(0.70, 1.05, d.y));
	COLOR = vec4(tint.rgb, tint.a * edge * level);
}
