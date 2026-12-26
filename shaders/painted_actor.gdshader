shader_type canvas_item;
render_mode unshaded;
// A figure off a pose sheet in the light of the room: the lava from below while it
// burns, the hole in the roof once the room is gone.

uniform vec3 tone = vec3(1.0);
// Light along the outline, from the side it comes from, in pixels of the picture.
uniform vec3 rim = vec3(0.0);
uniform vec2 rim_from = vec2(7.0, 5.0);
// Warm light on the lower part.
uniform vec3 glow = vec3(0.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float open = 1.0 - texture(TEXTURE, UV + rim_from * TEXTURE_PIXEL_SIZE).a;
	float wide = 1.0 - texture(TEXTURE, UV + rim_from * 2.2 * TEXTURE_PIXEL_SIZE).a;
	float v = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	c.rgb *= tone;
	c.rgb += rim * (0.62 * open + 0.38 * wide) * (0.18 + 0.9 * v);
	c.rgb += glow * (0.10 + v) * smoothstep(0.25, 1.0, UV.y);
	COLOR = vec4(c.rgb, c.a) * tint;
}
