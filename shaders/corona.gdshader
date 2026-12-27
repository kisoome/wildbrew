shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_mix;
#include "res://shaders/common.gdshaderinc"
// Flames around a star. The star itself fills the inner half of the quad.
uniform vec4 hot : source_color = vec4(1., .93, .6, 1.);
uniform vec4 mid : source_color = vec4(1., .55, .12, 1.);
uniform vec4 edge : source_color = vec4(.9, .16, .06, 1.);
uniform float power = 1.7;
uniform float amt = 1.0;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 q = (UV - .5) * 4.;
	float d = length(q);
	vec2 a = q / max(d, .001);
	float t = fx_time;
	float n = texture(noise_tex, a * .34 + vec2(t * .03, -t * .02) - a * d * .10 * 1. + a * -t * .05).r;
	float n2 = texture(noise_tex, a * .95 - vec2(t * .05, t * .04) + a * (d * .30 - t * .22)).r;
	float ray = pow(texture(noise_tex, a * .55 + t * .008).r, 2.) * 1.6;
	float h = (d - .96) / (.30 + ray * .75);
	float v = 1. - h + (n - .5) * 1.1 + (n2 - .5) * .7;
	float glow = pow(clamp(1. - (d - .9) / 1.1, 0., 1.), 2.5) * .55;
	float fl = band(v, .42, .05);
	vec3 c = mix(edge.rgb, mid.rgb, band(v, .60, .05));
	c = mix(c, hot.rgb, band(v, .84, .05));
	ALBEDO = mix(mid.rgb, c, fl) * power;
	ALPHA = clamp(max(fl, glow), 0., 1.) * amt * step(d, 2.) * smoothstep(2., 1.8, d);
}