shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_add, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// Glowing gas with new stars in it.
uniform vec4 a : source_color = vec4(1., .4, .75, 1.);
uniform vec4 b : source_color = vec4(.2, .75, 1., 1.);
uniform vec4 c : source_color = vec4(1., .7, .3, 1.);
uniform float amt = 1.0;
uniform float seed = 0.0;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 q = (UV - .5) * 2.;
	float d = length(q);
	float tw = d * 1.6 + seed;
	q = mat2(vec2(cos(tw), sin(tw)), vec2(-sin(tw), cos(tw))) * q;
	vec2 w = vec2(texture(noise_tex, q * .16 + seed).r, texture(noise_tex, q * .16 - seed + .4).r) - .5;
	float n = texture(noise_tex, q * .22 + w * .35 + fx_time * .002).r;
	float n2 = texture(noise_tex, q * .55 + w * .5 - fx_time * .003).r;
	float n3 = texture(noise_tex, q * 1.3 + w).r;
	float v = n * .55 + n2 * .3 + n3 * .15;
	float shell = exp(-pow((d - .52) * 3.4, 2.)) + .35 * exp(-d * d * 7.);
	float g = smoothstep(.34, .72, v) * shell;
	vec3 k = mix(a.rgb, b.rgb, smoothstep(.40, .60, n2)) ;
	k = mix(k, c.rgb, smoothstep(.55, .85, 1. - d) * .8);
	vec3 o = k * g * 1.5 + vec3(1.) * band(g, .62, .10) * .35;
	vec2 cell = floor((UV - .5) * 46.);
	float h = h21(cell + seed * 9.);
	vec2 fp = fract((UV - .5) * 46.) - .5;
	o += vec3(1.3) * step(.93, h) * smoothstep(.22, .02, length(fp)) * smoothstep(1., .5, d) * (.6 + .4 * sin(fx_time * 3. + h * 90.));
	ALBEDO = o * amt * smoothstep(1., .80, d);
}