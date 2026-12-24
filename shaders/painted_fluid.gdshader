shader_type canvas_item;
// Keeps a painted pool alive while it rests: slow drift inside, soft swell on top.

global uniform float board_time;
uniform float swell = 3.0;
uniform float drift = 2.5;
uniform float speed = 1.0;
uniform float pulse = 0.0;

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * size;
	float t = board_time * speed;
	float top = 1.0 - smoothstep(0.0, 0.45, UV.y);
	vec2 shift;
	shift.y = top * swell * (sin(p.x * 0.021 + t * 1.3) + 0.5 * sin(p.x * 0.047 - t * 1.9));
	shift.x = drift * sin(p.y * 0.035 + t * 0.9);
	shift += (1.0 - top) * drift * vec2(sin(p.y * 0.05 + t), cos(p.x * 0.043 + t * 0.8));
	// Fade the motion at the sides and floor so the liquid never leaves its walls.
	float hold = smoothstep(0.0, 0.05, UV.x) * smoothstep(0.0, 0.05, 1.0 - UV.x) * smoothstep(0.0, 0.12, 1.0 - UV.y);
	vec4 c = texture(TEXTURE, UV + shift * hold * TEXTURE_PIXEL_SIZE);
	c.rgb *= 1.0 + pulse * (0.5 + 0.5 * sin(t * 1.7 + p.x * 0.03 + p.y * 0.05)) * smoothstep(0.55, 0.95, c.r);
	COLOR = c * tone;
}
