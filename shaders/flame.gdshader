shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
// One tongue of cartoon fire. INSTANCE_CUSTOM: x = phase, y = strength.
uniform vec4 hot : source_color = vec4(1., .96, .62, 1.);
uniform vec4 mid : source_color = vec4(1., .54, .10, 1.);
uniform vec4 edge : source_color = vec4(.84, .15, .06, 1.);
varying vec2 cu;
void vertex() {
	cu = INSTANCE_CUSTOM.xy;
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[1].xyz) * cu.y;
	vec3 rt = normalize(cross(vec3(0., 1., 0.), CAMERA_POSITION_WORLD - o));
	float fl = 1. + .16 * sin(fx_time * 9. + cu.x * 40.);
	vec3 w = o + rt * VERTEX.x * s + vec3(0., 1., 0.) * (VERTEX.y + .5) * s * 1.7 * fl;
	w.xz += vec2(.22, .12) * wind_amt * (VERTEX.y + .5) * (VERTEX.y + .5) * s;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
}
void fragment() {
	float y = 1. - UV.y;
	float x = (UV.x - .5) * 2.;
	x += (texture(noise_tex, vec2(cu.x * 7.3, y * .30 - fx_time * .55 + cu.x)).r - .47) * y * 2.0;
	float w = mix(.86, .03, pow(y, .85)) * smoothstep(-.04, .16, y);
	float n = texture(noise_tex, vec2(x * .24 + cu.x * 3.1, y * .30 - fx_time * .75 + cu.x * 5.)).r;
	float v = 1. - abs(x) / max(w, .001) - (n - .30) * (.45 + y * 1.6);
	if (v < .04) discard;
	vec3 c = mix(edge.rgb, mid.rgb * 1.12, band(v, .22, .03));
	ALBEDO = mix(c, hot.rgb * 1.22, band(v, .52, .04));
}