shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#define SPEC
#include "res://shaders/common.gdshaderinc"
uniform float spec_amt = 1.0;
uniform float spec_pow = 30.0;
uniform vec4 tint : source_color = vec4(1., 1., 1., 0.);
uniform float emit = .35;
uniform vec4 dye = vec4(1., 1., 1., 0.);
uniform float dye_ref = .3;
uniform float jelly = 0.0;
uniform vec4 flash : source_color = vec4(1., 1., 1., 0.);
uniform float dissolve = 0.0;
uniform float frozen = 0.0;
varying vec3 op;
void vertex() {
	op = VERTEX;
	VERTEX += NORMAL * jelly * .025 * sin(fx_time * 4. + VERTEX.y * 8. + VERTEX.x * 6.);
}
void fragment() {
	vec3 paint = dye.a > 0. ? dye.rgb * (dot(COLOR.rgb, vec3(.2126, .7152, .0722)) / dye_ref) : COLOR.rgb;
	vec3 c = mix(paint, tint.rgb * (dot(COLOR.rgb, vec3(.4)) + .3), tint.a);
	c = mix(c, vec3(.6, .85, 1.), frozen * .7);
	float f = 1. - max(dot(NORMAL, VIEW), 0.);
	float facet = band(texture(noise_tex, op.xz * .5 + op.y * .8).r, .5, .02);
	vec3 deep = c * mix(.55, .8, jelly);
	vec3 hot = min(c * 1.5 + .15, vec3(1.4));
	ALBEDO = mix(deep, c, band(f, .30, .05)) * mix(1. + .25 * facet, 1., jelly);
	EMISSION = ALBEDO * (vec3(.42, .44, .66) + emit) + hot * band(f, .72, .05) * .55;
	EMISSION = mix(EMISSION, flash.rgb * 1.6, flash.a);
	if (dissolve > 0. && texture(noise_tex, op.xy * .8 + op.zz * .37).r < dissolve * 1.1 - .05) discard;
}
#include "res://shaders/toonlight.gdshaderinc"