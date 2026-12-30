uniform float width = .0035;
uniform float max_w = .05;
uniform float thin = 0.;      // small busy things: the line is gone at this distance, or it would be all line
uniform vec4 col : source_color = vec4(.10, .06, .16, 1.);
uniform float dissolve = 0.0;
varying float vis;
#ifdef CUT
uniform vec4 clip;
varying vec3 cwp;
#endif
#ifdef MELT
#include "res://shaders/melt.gdshaderinc"
#endif
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
#ifdef MELT
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec3 wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	run_down(wp, wn);
	v = VIEW_MATRIX * vec4(wp, 1.);
	n = (VIEW_MATRIX * vec4(wn, 0.)).xyz;
#endif
	float d = -v.z;
	v.xyz += n * min(width * d, max_w) * (thin > 0. ? smoothstep(thin, thin * .35, d) : 1.);
	vis = length(v.xyz);
#ifdef CUT
	cwp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
#endif
	POSITION = d > (thin > 0. ? thin : 70.) ? vec4(0., 0., -2., 1.) : PROJECTION_MATRIX * v;
}
void fragment() {
#ifdef CUT
	if (dot(clip.xyz, cwp) < clip.w) discard;
#endif
	if (dissolve > .02 || vis > 70. || vis < 1.1) discard; // never show a hull from the inside
	ALBEDO = col.rgb;
}