shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// A river of light. White down the middle, colour at the banks, everything in it running one way.
uniform vec4 hot : source_color = vec4(1.);
uniform vec4 mid : source_color = vec4(.36, .84, 1., 1.);
uniform vec4 edge : source_color = vec4(.05, .32, 1., 1.);
uniform float len = 10.0;    // metres
uniform float noz = 4.0;     // it takes this long to reach full width
uniform float thin = .4;
uniform float veil = 0.0;    // 1: only the shine around it
uniform float amt = 1.0;
varying vec3 ax;
varying float al;
void vertex() {
	float y = VERTEX.y * VERTEX.y * VERTEX.y;   // most of the rings sit near the hands
	al = y * len;
	float r = mix(thin, 1., smoothstep(0., noz, al));
	r *= 1. + .05 * sin(al * .9 - fx_time * 38.) + .03 * sin(al * 2.3 - fx_time * 61.);
	VERTEX = vec3(VERTEX.x * r, y, VERTEX.z * r);
	ax = normalize((MODELVIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz);
}
void fragment() {
	vec3 v = normalize(VIEW - ax * dot(VIEW, ax) + 1e-5);
	vec3 n = normalize(NORMAL - ax * dot(NORMAL, ax) + 1e-5);
	float f = max(dot(n, v), 0.);
	float s = texture(noise_tex, vec2(UV.x * 2., al * .012 - fx_time * 1.9)).r - .5;
	float s2 = texture(noise_tex, vec2(UV.x * 5. + .3, al * .03 - fx_time * 3.1)).r - .5;
	float k = f + s * .7 + s2 * .4;
	vec3 c = mix(edge.rgb, mid.rgb, smoothstep(.12, .42, k));
	c = mix(c, hot.rgb * 1.5, smoothstep(.46, .66, k));
	ALBEDO = mix(c, mid.rgb, veil);
	ALPHA = amt * mix(smoothstep(.0, .30, f + s2 * .15), f * f * .42, veil);
}
