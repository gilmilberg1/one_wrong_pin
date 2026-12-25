shader_type canvas_item;
render_mode unshaded;
// Chars the painted bridge up to a share of its length. The sprite is the
// backdrop once more. Lengths are pixels of the painting.

global uniform float board_time;
uniform vec2 from = vec2(120.0, 536.0);
uniform vec2 to = vec2(697.0, 941.0);
uniform float sag = 27.0;
uniform float front = 0.0;

const vec2 SIZE = vec2(756.0, 1844.0);

void fragment() {
	vec2 p = UV * SIZE - vec2(0.0, 230.0);
	float t = board_time;
	vec2 way = to - from;
	float along = dot(p - from, way) / dot(way, way);
	vec2 mid = from + way * along + vec2(0.0, sag * sin(3.14159 * clamp(along, 0.0, 1.0)));
	float off = abs(dot(p - mid, normalize(vec2(-way.y, way.x))));
	vec4 c = texture(TEXTURE, UV);
	// Only wood burns, not the rock between the planks.
	float wood = smoothstep(0.10, 0.24, c.r - c.b) * (1.0 - smoothstep(44.0, 50.0, off)) * smoothstep(-0.05, -0.02, along);
	float rough = (sin(p.x * 0.31 + p.y * 0.17) + sin(p.y * 0.43 - p.x * 0.11)) * 0.008;
	float d = (front - along + rough) * length(way);
	float v = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 coal = vec3(v) * vec3(0.30, 0.24, 0.24);
	float pulse = 0.5 + 0.5 * sin(t * 5.0 + p.x * 0.21 + p.y * 0.13);
	coal += vec3(1.0, 0.30, 0.04) * smoothstep(0.35, 0.75, v) * (0.25 + 0.55 * pulse) * exp(-max(d, 0.0) / 60.0);
	coal = mix(vec3(1.0, 0.70, 0.16), coal, smoothstep(0.0, 16.0, d));
	COLOR = vec4(coal, wood * smoothstep(-3.0, 3.0, d)) * COLOR.a;
}
