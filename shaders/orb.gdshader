shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
// Living blobs of element: fire, water, energy, shadow. Tail streams along +Z.
uniform vec4 hot : source_color = vec4(1., .95, .6, 1.);
uniform vec4 mid : source_color = vec4(1., .5, .1, 1.);
uniform vec4 edge : source_color = vec4(.7, .08, .05, 1.);
uniform float tail = 1.0;
uniform float rough = .25;
uniform float speed = 1.5;
uniform float power = 2.0;
uniform float gloss = 0.0;
uniform float prog = 0.0;
varying vec3 op;
void vertex() {
	op = VERTEX;
	float t = smoothstep(-.2, 1., VERTEX.z);
	float n = textureLod(noise_tex, vec2(atan(VERTEX.y, VERTEX.x) * .159, VERTEX.z * .3 - fx_time * speed * .5), 0.).r - .45;
	VERTEX += NORMAL * n * rough * (1. + t * 2.5);
	VERTEX.xy *= 1. - t * .45 * min(tail, 1.);
	VERTEX.z += t * t * tail * (1. + n * 1.2);
}
void fragment() {
	float f = max(dot(NORMAL, VIEW), 0.);
	float n = texture(noise_tex, vec2(atan(op.y, op.x) * .318, op.z * .35 - fx_time * speed * .6)).r;
	float n2 = texture(noise_tex, vec2(atan(op.y, op.x) * .477 + .3, op.z * .6 - fx_time * speed)).r;
	float v = f + (n - .5) * .9 + (n2 - .5) * .4 - max(op.z, 0.) * .35 * tail - prog * 1.4;
	if (v < .10) discard;
	vec3 c = mix(edge.rgb, mid.rgb * (1. + (power - 1.) * .2), band(v, .36, .03));
	c = mix(c, hot.rgb * (1. + (power - 1.) * .45), band(v, .78, .04));
	c = mix(c, vec3(1.), gloss * band(pow(max(dot(reflect(-VIEW, NORMAL), normalize(vec3(.3, .8, .5))), 0.), 12.), .5, .06));
	ALBEDO = c;
}