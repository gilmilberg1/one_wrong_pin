shader_type canvas_item;
render_mode unshaded;
// One cartoon eye. Everything is in pixels of the painted source, centre at 0.

uniform vec2 box = vec2(48.0, 48.0);
uniform vec2 radius = vec2(10.5, 10.0);
uniform vec2 pupil = vec2(4.0, -5.0);
uniform float pupil_radius = 4.6;
uniform float iris_radius = 0.0;
uniform vec4 iris : source_color = vec4(0.85, 0.42, 0.05, 1.0);
uniform vec4 lid_color : source_color = vec4(0.86, 0.50, 0.36, 1.0);
uniform vec4 line_color : source_color = vec4(0.16, 0.07, 0.05, 1.0);
uniform float lid = 0.0;      // 0 open, 1 closed
uniform float lid_slope = 0.0;
uniform float bend = 0.0;     // closed line curves up (happy) or down
uniform float under = 0.0;    // lower lid pushed up by a smile
uniform float outline = 1.3;
uniform float shade = 1.0;

float disc(vec2 p, vec2 r) {
	float e = length(p / r);
	return (1.0 - e) * min(r.x, r.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * box;
	float px = max(fwidth(p.x), 0.001);
	float inside = clamp(disc(p, radius) / px + 0.5, 0.0, 1.0);
	float around = clamp(disc(p, radius + outline) / px + 0.5, 0.0, 1.0);
	vec3 white = mix(vec3(0.99, 0.96, 0.93), vec3(0.78, 0.72, 0.74), smoothstep(0.1, 1.0, length((p + vec2(1.0, 2.0)) / radius) * 0.8));
	vec3 c = white;
	if (iris_radius > 0.0) {
		float ring = clamp(disc(p - pupil, vec2(iris_radius)) / px + 0.5, 0.0, 1.0);
		c = mix(c, iris.rgb * (0.75 + 0.45 * smoothstep(-iris_radius, iris_radius, p.y - pupil.y)), ring);
	}
	float dark = clamp(disc(p - pupil, vec2(pupil_radius)) / px + 0.5, 0.0, 1.0);
	c = mix(c, vec3(0.07, 0.04, 0.04), dark);
	float dot_ = clamp(disc(p - pupil + vec2(1.3, 1.5), vec2(max(pupil_radius * 0.30, 0.9))) / px + 0.5, 0.0, 1.0);
	c = mix(c, vec3(1.0), dot_);
	float curve = bend * (1.0 - p.x * p.x / (radius.x * radius.x)) * radius.y * 0.55;
	float top = mix(-radius.y * 1.3, radius.y * 0.35, lid) + lid_slope * p.x - curve * lid;
	float low = mix(radius.y * 1.4, radius.y * 0.15, under) - curve * under;
	float covered = max(clamp((top - p.y) / px + 0.5, 0.0, 1.0), clamp((p.y - low) / px + 0.5, 0.0, 1.0));
	covered = max(covered, smoothstep(0.86, 0.98, lid));
	vec3 skin = lid_color.rgb * (0.94 + 0.10 * (p.y / radius.y));
	c = mix(c, skin, covered);
	float lash = clamp((1.15 - abs(p.y - top)) / px + 0.5, 0.0, 1.0) * step(0.02, lid);
	lash = max(lash, clamp((0.7 - abs(p.y - low)) / px + 0.5, 0.0, 1.0) * step(0.02, under) * 0.8);
	c = mix(c, line_color.rgb, lash);
	c = mix(mix(line_color.rgb, lid_color.rgb, smoothstep(0.75, 1.0, lid) * 0.9), c, inside);
	COLOR = vec4(c * shade, around);
}
