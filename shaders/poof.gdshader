shader_type spatial;
render_mode unshaded, shadows_disabled, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
// Somebody was, or was not, there: a handful of round clouds, all of it worked out here. INSTANCE_CUSTOM: when, how big, which
uniform float now_ = 0.0;
varying float life;
varying vec3 op;
varying vec3 wn;
void vertex() {
	float sd = INSTANCE_CUSTOM.z;
	float rnd = fract(CUSTOM0.w + sd);
	life = (now_ - INSTANCE_CUSTOM.x) / mix(.62, .82, rnd);
	float r = INSTANCE_CUSTOM.y;
	vec3 c = MODEL_MATRIX[3].xyz;
	float a = sd * 6.283, cs = cos(a), sn = sin(a);
	vec3 d = CUSTOM0.xyz;
	d = vec3(d.x * cs + d.z * sn, d.y, d.z * cs - d.x * sn);
	op = NORMAL + rnd * 7.;
	float n = textureLod(noise_tex, op.xy * .22 + op.zz * .17 + life * .12, 0.).r;
	float s = life < .1 ? mix(.25, .85, max(life, 0.) * 10.) : life < .4 ? mix(.85, 1., (life - .1) / .3) : mix(1., .72, min(1., (life - .4) / .6));
	s *= r * mix(.26, .60, fract(rnd * 7.3));
	if (life < 0. || life > 1.) s = 0.;
	wn = NORMAL;
	VERTEX = c + d * r * (.35 + .95 * (1. - exp(-3.2 * max(life, 0.)))) + vec3(0., life * life * r * .25, 0.) + NORMAL * s * (1. + (n - .45) * .62);
}
void fragment() {
	float n = texture(noise_tex, op.xy * .30 + op.zz * .21).r;
	float n2 = texture(noise_tex, op.xy * .7 + op.zz * .5).r;
	if (n * .65 + n2 * .35 < smoothstep(.45, 1., life) * .95) discard;
	float lit = band(dot(normalize(wn + (n - .5) * .5), normalize(sun_vec + vec3(0., .4, 0.))), .15, .05);
	ALBEDO = vec3(.93, .93, .96) * mix(.70, 1.12, lit);
}
