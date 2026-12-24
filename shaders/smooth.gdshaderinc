// Clean edges for art drawn much smaller than it was painted. Four taps spread
// over the screen pixel, weighted by alpha, so outlines neither crawl nor fringe.
#define SMOOTH_TAP(result, at) \
	{ \
		vec2 sx = dFdx(at); \
		vec2 sy = dFdy(at); \
		vec4 a0 = texture(TEXTURE, at + sx * 0.125 + sy * 0.375); \
		vec4 a1 = texture(TEXTURE, at - sx * 0.125 - sy * 0.375); \
		vec4 a2 = texture(TEXTURE, at + sx * 0.375 - sy * 0.125); \
		vec4 a3 = texture(TEXTURE, at - sx * 0.375 + sy * 0.125); \
		float sum = a0.a + a1.a + a2.a + a3.a; \
		result.rgb = (a0.rgb * a0.a + a1.rgb * a1.a + a2.rgb * a2.a + a3.rgb * a3.a) / max(sum, 0.001); \
		result.a = sum * 0.25; \
	}
