shader_type canvas_item;
render_mode unshaded;
// The water that runs off his helmet and shoulders, all round him down to the ground. He
// stays visible behind it. power is how much there is, from 0 to 1.

uniform float power = 0.0;
uniform float head = 0.0;
uniform float tail = 0.0;
uniform float time = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 9371.7);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float v = UV.y;
	// It leaves the helmet to the sides and is bent down, like an umbrella.
	float open = mix(0.24, 0.84, pow(v, 0.42));
	float across = x / open;
	float fine = noise(vec2(across * 13.0, v * 2.6 - time * 7.5));
	float wide = noise(vec2(across * 5.0 + 3.0, v * 1.4 - time * 5.0));
	float strands = fine * 0.6 + wide * 0.4;
	// Thin in front of him, thicker where one looks along the sheet.
	float rim = smoothstep(0.35, 0.86, abs(across));
	float body = mix(0.24, 0.88, rim);
	float a = body * smoothstep(1.0 - power * 0.80, 1.18 - power * 0.62, strands + 0.18 + rim * 0.10);
	a *= smoothstep(1.08, 0.80, abs(across) + (strands - 0.5) * 0.55);
	a *= smoothstep(head, head - 0.14, v + (wide - 0.5) * 0.30);
	a *= smoothstep(tail - 0.02, tail + 0.22, v + (fine - 0.5) * 0.30 + 0.001);
	// The top is the round of the splash on the helmet.
	a *= smoothstep(0.0, 0.09, v - 0.05 * across * across + (strands - 0.5) * 0.10);
	// Its foot is the round of the ground, and it ends there in spray, not in a line.
	a *= smoothstep(1.0 - 0.12 * across * across, 0.80 - 0.12 * across * across, v + (fine - 0.5) * 0.14);
	vec3 c = mix(vec3(0.34, 0.76, 0.86), vec3(0.93, 1.0, 1.0), clamp(pow(fine, 2.0) + rim * 0.25, 0.0, 1.0));
	COLOR = vec4(c, a);
}
