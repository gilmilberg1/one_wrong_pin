shader_type canvas_item;
render_mode unshaded;
// Lays the small picture of glimpse_dark.gdshader over the board.

uniform float amount = 0.0;

void fragment() {
	COLOR = vec4(0.005, 0.012, 0.03, amount * texture(TEXTURE, UV).r);
}
