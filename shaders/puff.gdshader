shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
// Cel-shaded explosion clouds made of melting spheres.
uniform vec4 hot : source_color = vec4(1., .95, .6, 1.);
uniform vec4 mid : source_color = vec4(1., .45, .08, 1.);
uniform vec4 smoke : source_color = vec4(.22, .17, .22, 1.);
uniform float hot_t = .16;
uniform float smoke_t = .42;
uniform float power = 2.2;
varying float life;
varying float rnd;
varying vec3 op;
varying vec3 wn;
varying float fq;
varying float size;
void vertex() {
	life = INSTANCE_CUSTOM.y;
	rnd = fract(float(INSTANCE_ID) * .618);
	op = VERTEX + rnd * 7.;
	float n = textureLod(noise_tex, op.xy * .22 + op.zz * .17 + life * .12, 0.).r;
	size = max(length(MODEL_MATRIX[0].xyz) - 1.2, .01);
	fq = clamp(length(MODEL_MATRIX[0].xyz) * .45, 1., 3.4);   // big clouds get more folds, not bigger ones
	float m = textureLod(noise_tex, op.xy * .22 * fq + op.zz * .17 * fq, 0.).r;
	VERTEX *= 1. + (n - .45) * .62 + (m - .45) * .22;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	float n = texture(noise_tex, (op.xy * .30 + op.zz * .21) * mix(1., fq, .7)).r;
	float n2 = texture(noise_tex, (op.xy * .7 + op.zz * .5) * fq).r;
	// a big cloud opens up in front of your eyes instead of filling them
	if (n * .6 + n2 * .4 < 1. - smoothstep(size * .7, size * 2.1, length(VERTEX))) discard;
	float l = life + (n - .5) * .22;
	if (n * .65 + n2 * .35 < smoothstep(.45, 1., life) * .95) discard;
	float lit = band(dot(normalize(wn + (n - .5) * .5), normalize(sun_vec + vec3(0., .4, 0.))), .15, .05);
	float under = band(dot(wn, vec3(0., -1., 0.)) + (n - .5), .35, .08);
	vec3 sm = smoke.rgb * mix(.62, 1.25, lit);
	sm = mix(sm, mid.rgb, under * (1. - smoothstep(smoke_t, smoke_t + .4, life)) * .8);
	vec3 c = mix(hot.rgb * min(power, 1.22), mix(mid.rgb, hot.rgb, .18 * lit) * min(power, 1.1), band(l + (n2 - .5) * .22, hot_t * .75, .03));
	c = mix(c, mid.rgb * vec3(.80, .52, .62), band(l, mix(hot_t, smoke_t, .6), .03));
	c = mix(c, sm, band(l, smoke_t, .04));
	ALBEDO = c * COLOR.rgb;
}