shader_type canvas_item;
// Back wall of the chambers. Hot air bends it slightly above glowing lava.

global uniform float board_time;
uniform float funnel_heat = 1.0;
uniform float trench_heat = 0.0;
// Rows where the lower shimmer starts, is full, fades and ends, in texture pixels.
uniform vec4 trench_rows = vec4(560.0, 760.0, 900.0, 920.0);
// Centre and half width of the lower shimmer. A zero width covers the whole wall.
uniform vec2 trench_span = vec2(0.0);

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	float y = UV.y / TEXTURE_PIXEL_SIZE.y;
	float f = smoothstep(350.0, 400.0, y) * (1.0 - smoothstep(470.0, 500.0, y)) * funnel_heat;
	float t = smoothstep(trench_rows.x, trench_rows.y, y) * (1.0 - smoothstep(trench_rows.z, trench_rows.w, y)) * trench_heat;
	if (trench_span.y > 0.0) {
		t *= 1.0 - smoothstep(trench_span.y * 0.35, trench_span.y, abs(UV.x / TEXTURE_PIXEL_SIZE.x - trench_span.x));
	}
	float amount = f + t;
	vec2 shift = vec2(sin(y * 0.16 - board_time * 9.0) + 0.6 * sin(y * 0.29 - board_time * 13.0), 0.0) * 1.7 * amount;
	vec4 c = texture(TEXTURE, UV + shift * TEXTURE_PIXEL_SIZE);
	c.rgb += vec3(0.20, 0.055, 0.008) * amount * (0.35 + 0.65 * c.g * 6.0);
	COLOR = c * tone;
}
