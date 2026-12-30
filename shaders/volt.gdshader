shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_add, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// Lightning that has taken the shape of something: a skin of it over whatever it is, restless, spitting at the edges.
uniform vec4 hot : source_color = vec4(.93, .98, 1., 1.);
uniform vec4 col : source_color = vec4(.30, .52, 1., 1.);
uniform float grow = .03;
uniform float amt = 1.0;
uniform float fine = 5.0;
varying vec3 op;
void vertex() {
	float k = floor(fx_time * 20.);
	op = VERTEX;
	float spike = pow(h21(floor(VERTEX.xy * 22.) + k), 9.);
	VERTEX += NORMAL * grow * (.45 + 1.6 * spike) * amt;
}
void fragment() {
	float k = floor(fx_time * 18.) * .37;
	float f = 1. - abs(dot(NORMAL, VIEW));
	float a = texture(noise_tex, op.xy * fine * .11 + vec2(k, -k * .7)).r;
	float b = texture(noise_tex, op.zy * fine * .13 + vec2(-k * .6, k)).r;
	float wire = 1. - smoothstep(.012, .030, abs(a - .5) * .8 + abs(b - .5) * .10);
	float wire2 = 1. - smoothstep(.010, .022, abs(b - .47));
	float w = max(wire, wire2 * .7);
	ALBEDO = (col.rgb * (.10 + pow(f, 2.6) * .55) + hot.rgb * w * .75) * amt;
}
