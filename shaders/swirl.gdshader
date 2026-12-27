shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
// Ribbon bands: tornadoes, shockwaves, trails, beams, slashes. UV.x around, UV.y along.
uniform vec4 hot : source_color = vec4(1., .95, .6, 1.);
uniform vec4 mid : source_color = vec4(1., .5, .1, 1.);
uniform vec4 edge : source_color = vec4(.7, .08, .05, 1.);
uniform vec2 rep = vec2(2., 1.);
uniform vec2 scroll = vec2(1., .5);
uniform float twist = 1.0;
uniform float cut = .42;
uniform float fade_a = .06;
uniform float fade_b = .06;
uniform float side = 0.0;
uniform float power = 1.8;
uniform float prog = 0.0;
uniform float wob = 0.0;
void vertex() {
	if (wob > 0.) {
		float a = VERTEX.y * 3.6 - fx_time * 1.7;   // the whole funnel snakes
		VERTEX.x += sin(a) * wob * VERTEX.y;
		VERTEX.z += cos(a * .87) * wob * VERTEX.y;
	}
}
void fragment() {
	vec2 u = vec2(UV.x * rep.x + UV.y * twist, UV.y * rep.y) + scroll * fx_time;
	float n = texture(noise_tex, u * vec2(.5, .5)).r;
	float n2 = texture(noise_tex, u * vec2(1., 1.3) + .37 - scroll * fx_time * .3).r;
	float v = n * .68 + n2 * .32;
	float e = min(smoothstep(0., fade_a + .001, UV.y), smoothstep(0., fade_b + .001, 1. - UV.y));
	if (side > 0.) e *= smoothstep(0., side, .5 - abs(UV.x - .5));
	v += .16 - (1. - e) * .75 - prog * .85;
	if (v < cut) discard;
	float k = v - cut;
	k /= max(.86 - cut, .1); // same share of dark, mid and hot whatever the cut
	vec3 c = mix(edge.rgb, mid.rgb * (1. + (power - 1.) * .16), band(k, .26, .03));
	c = mix(c, hot.rgb * (1. + (power - 1.) * .42), band(k, .74, .035));
	ALBEDO = c * COLOR.rgb;
}