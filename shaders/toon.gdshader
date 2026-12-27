shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#define SPEC
#include "res://shaders/common.gdshaderinc"
uniform float spec_amt = 0.0;
uniform float spec_pow = 40.0;
uniform float rim = .35;
uniform float emit = 0.0;
uniform float pulse = 0.0;
uniform vec4 tint : source_color = vec4(1., 1., 1., 0.);
uniform vec4 flash : source_color = vec4(1., 1., 1., 0.);
uniform float frozen = 0.0;
uniform float dissolve = 0.0;
uniform vec4 dissolve_col : source_color = vec4(1., .6, .2, 1.);
uniform float wobble = 0.0;
uniform vec4 dye = vec4(1., 1., 1., 0.);   // wardrobe colours, linear
uniform float dye_ref = .3;
varying vec3 op;
void vertex() {
	op = VERTEX;
	if (wobble > 0.) VERTEX += NORMAL * wobble * sin(fx_time * 5. + VERTEX.y * 9. + VERTEX.x * 5.);
}
void fragment() {
	vec3 c = COLOR.rgb;
	if (dye.a > 0.) c = dye.rgb * (dot(c, vec3(.2126, .7152, .0722)) / dye_ref);
	c = mix(c, tint.rgb * (dot(c, vec3(.4)) + .35), tint.a);
	float n = texture(noise_tex, op.xy * .8 + op.zz * .37).r;
	if (frozen > 0.) {
		float f = band(n + frozen * 1.3 - 1., .1, .04);
		c = mix(c, mix(vec3(.28, .62, .95), vec3(.85, .97, 1.), band(n, .5, .03)), f * .85);
	}
	float fr = 1. - max(dot(NORMAL, VIEW), 0.);
	float r = smoothstep(.62, .72, fr) * rim;
	ALBEDO = c;
	vec3 amb = mix(vec3(.40, .42, .66), vec3(.24, .26, .52), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y;
	EMISSION = c * amb * (1. + .22 * up) + r * c * mix(vec3(1.1, 1., .8), vec3(.4, .5, .9), night);
	EMISSION += c * emit * (1. + pulse * sin(fx_time * 4.));
	EMISSION = mix(EMISSION, flash.rgb * 1.6, flash.a);
	ALBEDO *= 1. - flash.a;
	if (dissolve > 0.) {
		float d = n - dissolve * 1.1 + .05;
		if (d < 0.) discard;
		EMISSION = mix(dissolve_col.rgb * 3., EMISSION, band(d, .05, .01));
	}
	ROUGHNESS = 1.;
}
#include "res://shaders/toonlight.gdshaderinc"