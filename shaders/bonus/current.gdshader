shader_type canvas_item;
render_mode unshaded;
// White streaks on the river that show how it pulls to the left. Board units.

global uniform float board_time;
uniform vec2 corner = vec2(0.0);
uniform vec2 size = vec2(100.0);
uniform float rush = 0.4;

void fragment() {
	vec2 p = corner + UV * size;
	float t = board_time;
	float a = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float lane = p.y / (12.0 + k * 5.0) + k * 0.37;
		float id = floor(lane);
		float h = fract(sin(id * 91.7 + k * 13.1) * 43758.5);
		float run = p.x / (260.0 + 160.0 * h) + t * (0.8 + 0.7 * h) + h * 9.0;
		float dash = smoothstep(0.62, 0.80, fract(run)) * smoothstep(1.0, 0.94, fract(run));
		a = max(a, dash * smoothstep(0.24, 0.10, abs(fract(lane) - 0.5)));
	}
	a *= smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.75, UV.y) * smoothstep(70.0, 130.0, p.x);
	COLOR = vec4(0.94, 1.0, 1.0, a * rush * 0.9) * COLOR.a;
}
