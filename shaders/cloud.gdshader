shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_prepass_alpha;
#include "res://shaders/common.gdshaderinc"
// Solid cartoon cumulus you can fly through. Edges fray, bellies are shaded, sun side is crisp.
uniform float gone = 0.0;
varying vec3 wn;
varying vec3 op;
varying vec3 wp;
void vertex() {
	float n = textureLod(noise_tex, VERTEX.xy * .16 + VERTEX.zz * .21 + fx_time * .006, 0.).r;
	VERTEX += NORMAL * (n - .45) * .26;
	op = VERTEX;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() {
	float n = texture(noise_tex, op.xy * .55 + op.zz * .4 + fx_time * .004).r;
	float n2 = texture(noise_tex, op.xz * 1.5 + op.y * .9).r;
	vec3 nn = normalize(wn + (vec3(n, n2, 1. - n) - .5) * .55);
	float f = abs(dot(normalize(wn), normalize(CAMERA_POSITION_WORLD - wp)));
	float dist = distance(CAMERA_POSITION_WORLD, wp);
	float a = f * 1.6 + (n * .6 + n2 * .4 - .5) * 1.1 - .24;
	a -= gone * 2.4;
	a = min(a, (dist - 9. - n * 14.) * .1);
	if (a < .0) discard;
	float dusk = smoothstep(.45, .05, abs(sun_vec.y)) * (1. - night);
	float l = dot(nn, normalize(sun_vec + vec3(0., .35, 0.)));
	vec3 lit = mix(vec3(1.10, 1.08, 1.04), vec3(.33, .36, .62), night);
	vec3 md = mix(vec3(.86, .90, 1.0), vec3(.20, .22, .46), night);
	vec3 sh = mix(vec3(.62, .70, .90), vec3(.11, .12, .31), night);
	lit = mix(lit, vec3(1.25, .84, .60), dusk * .75);
	md = mix(md, vec3(.98, .60, .58), dusk * .7);
	sh = mix(sh, vec3(.58, .38, .60), dusk * .7);
	vec3 c = mix(sh, md, band(l, -.02, .05));
	c = mix(c, lit, band(l, .36, .05));
	c = mix(c, lit * 1.05, (1. - smoothstep(.16, .34, f)) * .5);
	vec3 hor = mix(mix(vec3(.80, .88, .98), vec3(.12, .13, .36), night), vec3(1.05, .62, .42), dusk * .6);
	c = mix(c, hor, smoothstep(500., 1900., dist) * .72);
	c = mix(c, mood.rgb * mix(.5, 1.1, band(l, .2, .1)), mood.a * .8);
	ALBEDO = c;
}