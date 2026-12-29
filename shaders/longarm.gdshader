shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, world_vertex_coords;
#include "res://shaders/longarm.gdshaderinc"
#define SPEC
#include "res://shaders/common.gdshaderinc"
// An arm that goes a very long way: skin where it leaves the sleeve, black where it has stopped being polite.
uniform float spec_amt = 0.0;
uniform float spec_pow = 20.0;
uniform vec4 skin : source_color = vec4(.96, .79, .63, 1.);
uniform vec4 iron : source_color = vec4(.10, .07, .13, 1.);
uniform float turn = 2.0;      // from here on out it is black
uniform float emit = 0.0;
varying float along;
void vertex() { along = UV.y; bend(VERTEX, NORMAL, UV.x * TAU, UV.y, 0.); }
void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 2., along * 3.)).r;
	float k = band(along + (n - .5) * .16, turn, .012);
	vec3 c = mix(skin.rgb, iron.rgb, k);
	float fr = 1. - max(dot(NORMAL, VIEW), 0.);
	ALBEDO = c;
	vec3 amb = mix(vec3(.40, .42, .66), vec3(.24, .26, .52), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y;
	EMISSION = c * amb * (1. + .22 * up) + smoothstep(.62, .72, fr) * mix(.35, 2.2, k) * c * vec3(1.1, 1., .8);
	ROUGHNESS = 1.;
}
#include "res://shaders/toonlight.gdshaderinc"
