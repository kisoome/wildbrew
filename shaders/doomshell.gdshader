shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, cull_disabled, blend_mix;
#include "res://shaders/common.gdshaderinc"
// The air that burns round a falling moon: a bubble of fire you can look through, with soot and embers streaming back from the nose of it.
uniform vec3 nose = vec3(0., -1., 0.);
uniform float heat = 0.;
uniform float inside = 0.;     // the eye is in there as well
varying vec3 wn;
varying vec3 wp;
void vertex() {
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() {
	if (!FRONT_FACING && inside < .5) discard;
	vec3 n = normalize(wn);
	float a = acos(clamp(dot(n, nose), -1., 1.));
	vec3 x = normalize(cross(nose, abs(nose.x) < .8 ? vec3(1., 0., 0.) : vec3(0., 0., 1.)));
	vec3 y = cross(nose, x);
	float f = atan(dot(n, y), dot(n, x)) / 6.2831853;
	float l = log(max(tan(min(a, 3.05) * .5), .002));       // everything flows away from the nose and grows on the way
	float t = fx_time;
	float n1 = textureLod(noise_tex, vec2(f * 3., l * .10 - t * .07), 1.).r;
	float n2 = textureLod(noise_tex, vec2(f * 11., l * .16 - t * .20), 1.).r;      // drawn out backwards, like hair in the wind
	vec2 flat_ = vec2(dot(n, x), dot(n, y));      // right at the nose there is no backwards yet: it boils
	float n3 = textureLod(noise_tex, flat_ * .42 + vec2(t * .021, -t * .017), 1.).r * .6 + textureLod(noise_tex, flat_ * 1.1 - vec2(t * .05, t * .03), 1.).r * .4;
	n2 = mix(n3, n2, smoothstep(.18, .95, a));
	n2 = mix(.5, n2, mix(.75, 1., smoothstep(.1, .8, a)));
	float hot = 1. - smoothstep(.10, 1.9, a + (n1 - .5) * .9);
	float v = hot * .80 + (n2 - .5) * .80;
	vec3 c = mix(vec3(.10, .018, .03), vec3(.62, .07, .03), smoothstep(.02, .32, v));
	c = mix(c, vec3(1.05, .30, .04), smoothstep(.26, .58, v));
	c = mix(c, vec3(1.35, .78, .12), smoothstep(.58, .90, v));
	c = mix(c, vec3(1.6, 1.28, .48), smoothstep(.95, 1.25, v));
	float rim = pow(1. - abs(dot(normalize(cam_pos - wp), n)), 2.2);
	float o = mix(.14, .29, smoothstep(0., .9, hot)) * (.30 + 1.15 * smoothstep(.30, .72, n2)) + rim * mix(.34, .72, hot);
	c = mix(c, mix(vec3(.9, .16, .03), vec3(1.5, .95, .2), smoothstep(.2, .8, hot)), band(rim, .62, .16) * .75);
	o *= 1. - smoothstep(2.0, 3.0, a) * .8;
	for (int i = 0; i < 4; i++) {
		float N = i == 0 ? 110. : i == 1 ? 170. : i == 2 ? 260. : 380.;
		vec2 q = vec2(f * N, l * N / 6.2831853 * .55 - t * (3.5 + float(i) * 2.2));
		vec2 id = floor(q);
		float h = h21(id + float(i) * 37.3);
		if (h < .74) continue;
		vec2 p = fract(q) - .5 - (vec2(h21(id + 5.1), h21(id + 9.7)) - .5) * .5;
		p.x += p.y * (h21(id + 2.2) - .5) * .5;
		float k = 1. - smoothstep(.10, .15, length(p * vec2(1.25, .55)) * (.7 + 1.1 * fract(h * 41.)));
		k *= smoothstep(.10, .35, a) * (1. - smoothstep(2.1, 2.7, a));
		c = mix(c, fract(h * 57.) < .52 ? vec3(.035, .012, .02) : vec3(1.7, 1.25, .35), k);
		o = mix(o, .96, k);
	}
	ALBEDO = c;
	ALPHA = clamp(o, 0., .97) * heat;
}
