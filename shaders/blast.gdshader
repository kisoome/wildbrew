shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_add, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// The skin of an explosion the size of a county.
uniform vec4 hot : source_color = vec4(1.);
uniform vec4 col : source_color = vec4(.4, .6, 1., 1.);
uniform float amt = 1.0;
uniform float pw = 2.6;
varying vec3 op;
void vertex() { op = normalize(VERTEX); }
void fragment() {
	float f = 1. - abs(dot(normalize(NORMAL), VIEW));
	float n = texture(noise_tex, vec2(atan(op.z, op.x) * .955, op.y * .4 - fx_time * .02)).r;
	float n2 = texture(noise_tex, vec2(atan(op.z, op.x) * 2.546, op.y * .9 + .3)).r;
	float v = pow(f, pw) * (.55 + n * .6 + n2 * .35);
	vec3 c = col.rgb * v * 1.3 + hot.rgb * band(v, .62, .12) * .9;
	ALBEDO = c * amt;
}