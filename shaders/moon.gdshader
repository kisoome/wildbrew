shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// The moon, off its hook. No haze gets in front of it.
varying vec3 wn;
void vertex() { wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float l = dot(normalize(wn), normalize(vec3(.70, .52, .45)));
	float rim = pow(1. - max(dot(NORMAL, VIEW), 0.), 3.);
	ALBEDO = COLOR.rgb * mix(vec3(.62, .68, .95), vec3(1.18, 1.17, 1.12), band(l, -.05, .04)) + vec3(.35, .45, .9) * band(rim, .45, .06) * .6;
}
