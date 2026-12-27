shader_type canvas_item;
render_mode unshaded;
// Night all round a hole with a golden rim.

uniform vec2 size = vec2(941.0, 2091.0);
uniform vec2 centre = vec2(470.0, 1000.0);
uniform float radius = 400.0;
uniform float rim = 7.0;

void fragment() {
	float away = distance(UV * size, centre) - radius;
	float night = smoothstep(-1.0, 1.0, away);
	float gold = smoothstep(-1.0, 1.0, away) * smoothstep(rim + 1.0, rim - 1.0, away);
	float glow = exp(-max(away - rim, 0.0) / 26.0) * 0.32 * step(1.0, radius);
	vec3 c = vec3(0.004, 0.012, 0.028) + vec3(0.95, 0.62, 0.20) * glow;
	c = mix(c, mix(vec3(1.0, 0.82, 0.42), vec3(0.72, 0.44, 0.14), away / rim), gold);
	COLOR = vec4(c, night);
}
