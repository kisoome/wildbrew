#define SPEC
#include "res://shaders/common.gdshaderinc"
#ifdef CUT
#include "res://shaders/clip.gdshaderinc"
#endif
#ifdef MELT
#include "res://shaders/melt.gdshaderinc"
uniform vec4 goo : source_color = vec4(.4, 1., .5, 1.);
varying float wet;
#endif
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
uniform float dye_red = 0.0;   // 1: only what was painted red takes the dye
varying vec3 op;
void vertex() {
	op = VERTEX;
#ifdef CUT
	cwp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
#endif
	if (wobble > 0.) VERTEX += NORMAL * wobble * sin(fx_time * 5. + VERTEX.y * 9. + VERTEX.x * 5.);
#ifdef MELT
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec3 wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	wet = run_down(wp, wn);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.)).xyz;
	NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * wn);
#endif
}
void fragment() {
#ifdef CUT
	if (dot(clip.xyz, cwp) < clip.w) discard;
#endif
	vec3 c = COLOR.rgb;
	if (dye.a > 0.) {
		vec3 dc = dye.rgb * (dot(c, vec3(.2126, .7152, .0722)) / dye_ref);
		c = mix(c, dc, mix(1., smoothstep(.69, .75, (c.r - c.g) / max(c.r, .001)) * step(c.b, c.r), dye_red));
	}
	float tl = dot(c, vec3(.4));      // a coat of another colour leaves eyes and noses dark
	c = mix(c, tint.rgb * (tl + .35), tint.a * (tint.a > .65 && tint.a < .95 ? smoothstep(.012, .034, tl) : 1.));
#ifdef MELT
	c = mix(c, goo.rgb, smoothstep(.25, .75, wet + .25 * texture(noise_tex, op.xy * .8 + op.zz * .37).r - .12));
#endif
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
#ifdef CUT
	EMISSION += vec3(1.6, 1.9, 2.6) * hot * (1. - smoothstep(.02, .10, dot(clip.xyz, cwp) - clip.w));
	if (!FRONT_FACING && !IN_SHADOW_PASS) {
		vec3 q;
		if (cap(INV_VIEW_MATRIX[3].xyz, q)) {
			vec3 ic = inside(q, COLOR.rgb);
			NORMAL = normalize((VIEW_MATRIX * vec4(-clip.xyz, 0.)).xyz);
			ALBEDO = ic;
			EMISSION = ic * amb * (1. - .22 * clip.y) + vec3(1.1, 1.4, 2.) * hot * .6;
		}
	}
#endif
}
#include "res://shaders/toonlight.gdshaderinc"
