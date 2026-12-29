shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, depth_draw_always;
#include "res://shaders/common.gdshaderinc"
// Something huge that is not entirely there: bright at the edges, thin in the middle, fading away below.
uniform vec4 col : source_color = vec4(.5, .6, 1., 1.);
uniform vec4 hot : source_color = vec4(1., 1., .85, 1.);
uniform float amt = 1.0;
uniform float foot = 0.0;    // model height where it dissolves
uniform float soft = 1.0;
uniform float power = 1.6;
uniform float see = 0.0;     // your own: thin wherever you would look through it
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	float f = 1. - max(dot(NORMAL, VIEW), 0.);
	float n = texture(noise_tex, op.xy * .21 + vec2(0., -fx_time * .18)).r;
	float n2 = texture(noise_tex, op.zy * .33 + vec2(fx_time * .1, -fx_time * .3)).r;
	float v = f * 1.15 + (n - .5) * .7 + (n2 - .5) * .35;
	float lit = band(dot(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz), normalize(vec3(.35, .8, .2))) + (n - .5) * .3, .28, .05);
	vec3 c = mix(col.rgb * .30, col.rgb * .80, lit);
	c = mix(c, col.rgb * 1.35, band(v, .52, .05) * (.4 + .6 * lit));
	c = mix(c, hot.rgb * power, band(v, .92, .06));
	ALBEDO = c;
	ALPHA = clamp(amt * smoothstep(foot, foot + soft, op.y + (n - .5) * soft) * (.90 + .10 * band(v, .4, .2)) * mix(1., mix(.44, .92, smoothstep(.25, .75, f)), see), 0., 1.);
}