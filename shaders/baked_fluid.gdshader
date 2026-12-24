shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Plays a baked liquid flipbook. R amount, GB velocity, A foam. Two frames are
// blended along their own motion, so 30 baked frames look smooth at any rate.

global uniform float board_time;
uniform sampler2D frames : filter_linear, repeat_disable;
uniform sampler2D surface : filter_linear, repeat_enable, source_color;
uniform vec2 cell = vec2(128.0, 128.0);
uniform float columns = 16.0;
uniform float last_frame = 1.0;
uniform float frame = 0.0;
uniform vec2 region = vec2(512.0, 512.0);
uniform bool lava = false;
uniform float opacity = 1.0;
const float VMAX = 2200.0;
const float FPS = 30.0;

vec4 cell_at(float index, vec2 uv) {
	index = clamp(index, 0.0, last_frame);
	vec2 at = vec2(mod(index, columns), floor(index / columns));
	vec2 p = clamp(uv * cell, vec2(0.6), cell - vec2(0.6));
	return textureLod(frames, (at * cell + p) / vec2(textureSize(frames, 0)), 0.0);
}

vec3 flow(vec2 p, vec2 v, float scale) {
	// Two phases of the same picture dragged along the motion, never stretched for long.
	float t = board_time * 2.4;
	float a = fract(t);
	float b = fract(t + 0.5);
	vec2 drag = v * 0.16;
	vec3 one = textureLod(surface, (p - drag * a) / scale, 0.0).rgb;
	vec3 two = textureLod(surface, (p - drag * b) / scale + vec2(0.37, 0.61), 0.0).rgb;
	return mix(one, two, abs(2.0 * a - 1.0));
}

void fragment() {
	float f = floor(frame);
	float k = frame - f;
	vec2 uv = UV;
	float calm = smoothstep(last_frame - 12.0, last_frame, frame);
	uv.y += calm * (sin(UV.x * 21.0 + board_time * 1.9) * 1.6 + sin(UV.x * 47.0 - board_time * 2.7) * 0.8) / region.y;
	vec4 now = cell_at(f, uv);
	vec4 next = cell_at(f + 1.0, uv);
	vec2 v = (mix(now.gb, next.gb, k) - 0.502) * 2.0 * VMAX;
	vec2 travel = v / FPS / region;
	now = cell_at(f, uv - travel * k);
	next = cell_at(f + 1.0, uv + travel * (1.0 - k));
	vec4 d = mix(now, next, k);
	float amount = d.r;
	float edge = max(fwidth(amount), 0.03);
	float body = clamp((amount - 0.46) / edge + 0.5, 0.0, 1.0);
	if (amount < 0.02) {
		// Most of the picture is empty air. Leave before the costly part.
		discard;
	}
	vec2 p = UV * region;
	float speed = length(v);
	v *= min(1.0, 900.0 / max(speed, 1.0));
	// Just below a surface that faces up: nothing a little higher.
	float crest = 1.0 - smoothstep(0.30, 0.62, cell_at(f + step(0.5, k), uv - vec2(0.0, 15.0) / region).r);
	// Where the two frames disagree there is no real edge to light up.
	float agree = 1.0 - smoothstep(0.25, 0.60, abs(now.r - next.r));
	crest *= agree;
	vec3 color;
	float glow = 0.0;
	if (lava) {
		vec3 near = flow(p + vec2(board_time * 6.0, 0.0), v, 250.0);
		vec3 far = flow(p * 1.0 + vec2(-board_time * 9.0, 40.0), v, 430.0);
		float plate = smoothstep(0.10, 0.62, far.g);
		color = near * vec3(mix(0.92, 1.10, plate), mix(0.74, 1.20, plate), mix(0.6, 1.1, plate));
		color *= 1.0 - 0.22 * smoothstep(0.55, 1.0, UV.y) * calm;
		float rim = 1.0 - smoothstep(0.46, 0.86, amount);
		rim *= agree;
		color += vec3(0.75, 0.42, 0.08) * rim * rim + vec3(0.34, 0.20, 0.03) * crest;
		color += vec3(0.35, 0.16, 0.02) * (d.a + 0.25 * smoothstep(200.0, 1200.0, speed));
		color *= 0.93 + 0.07 * sin(board_time * 2.3 + p.x * 0.02);
		color.r = max(color.r, color.g * 1.5);
		glow = smoothstep(0.02, 0.5, amount) * 0.55;
	} else {
		vec3 near = flow(p + vec2(board_time * 7.0, 0.0), v, 300.0);
		color = pow(near, vec3(1.45)) * vec3(0.80, 1.06, 1.08);
		float rim = (1.0 - smoothstep(0.47, 0.70, amount)) * agree;
		color *= mix(1.0, 0.80, calm * smoothstep(0.62, 1.0, UV.y));
		color = mix(color, vec3(0.30, 0.84, 0.98), crest * 0.42);
		color = mix(color, vec3(0.62, 0.97, 1.0), rim * 0.8);
		float foam = smoothstep(0.22, 0.85, d.a);
		float grain = foam > 0.0 ? flow(p, v, 90.0).g : 0.0;
		color = mix(color, vec3(0.62, 0.95, 1.0), clamp(foam * (0.15 + grain * 1.1), 0.0, 0.8));
		color += vec3(0.05, 0.10, 0.12) * smoothstep(300.0, 1500.0, speed);
		glow = smoothstep(0.02, 0.5, amount) * 0.12;
	}
	vec3 halo = lava ? vec3(0.85, 0.24, 0.03) : vec3(0.05, 0.5, 0.65);
	float cover = body * (lava ? 1.0 : 0.94);
	COLOR = vec4(color * cover + halo * glow * (1.0 - body), cover) * opacity;
}
