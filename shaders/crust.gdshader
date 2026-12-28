shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
// One lobe of a very large explosion: a cauliflower of round bubbles. Blinding, then boiling, then soot with fire in the seams.
uniform vec4 hot : source_color = vec4(1., .95, .55, 1.);
uniform vec4 mid : source_color = vec4(1., .45, .08, 1.);
uniform vec4 dark : source_color = vec4(.16, .10, .10, 1.);
uniform float heat = 1.0;    // 1 white hot .. 0 cold
uniform float gone = 0.0;    // 0..1 comes apart
uniform float seed = 0.0;
uniform float lump = .55;
uniform float cells = 2.1;
uniform float power = 1.35;
varying vec3 op;
varying vec3 wn;
vec3 h33(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
// nearest bubble: distance, distance to the seam, its own number; and the way it bulges
vec3 bub(vec3 p, out vec3 to) {
	vec3 b = floor(p), f = p - b;
	float a = 9., c = 9., id = 0.;
	vec3 s = sign(f - .5);   // only the eight cells on this side
	for (int i = 0; i < 8; i++) {
		vec3 g = s * vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2)), h = h33(b + g + 40.);
		vec3 r = g + .25 + h * .5 - f;
		float d = dot(r, r);
		if (d < a) { c = a; a = d; to = r; id = h.x; } else if (d < c) c = d;
	}
	return vec3(sqrt(a), sqrt(c) - sqrt(a), id);
}
vec3 space(vec3 o) { return o * cells + seed * 5. + vec3(0., -fx_time * .10, 0.); }
void vertex() {
	op = normalize(VERTEX);
	vec3 t;
	vec3 v = bub(space(op), t);
	VERTEX *= .80 + lump * (1. - v.x * v.x * 1.35) * (.75 + .5 * v.z);
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 t;
	vec3 s = space(op);
	float n = textureLod(noise_tex, op.xy * .35 + op.zz * .22 + seed, 3.).r;
	vec3 v = bub(s + (n - .5) * .25, t);
	vec2 v2 = vec2(abs(textureLod(noise_tex, op.zy * .8 + op.xx * .5 + seed, 2.).r - .5) * 1.7);
	float gone_ = max(gone, 1. - smoothstep(5., 15., length(VERTEX)));
	if (gone_ > 0. && n * .55 + v.z * .30 + (1. - v.x) * .2 < gone_ * .98) discard;
	float seam = min(v.y, v2.y * .8 + .10);
	vec3 bn = normalize(wn - mat3(MODEL_MATRIX) * normalize(t + .0001) / max(length(MODEL_MATRIX[0].xyz), .001) * min(v.x * 1.5, .9));
	float lit = band(dot(bn, normalize(sun_vec + vec3(0., .7, 0.))), .30, .04);
	float cool = 1. - heat;
	// each bubble blackens in its own time, from the top of the bulge outward
	float soot = band(cool * 1.75 - v.z * .55 - v.x * .55 + max(wn.y, 0.) * .12, .30, .02);
	vec3 fire = mix(hot.rgb, mid.rgb, band(v.x * .75 + cool * .9 - seam * .4, .62, .03) * step(.04, cool));
	fire = mix(fire, hot.rgb * 1.2, band(heat, .90, .05));
	float w = .035 + heat * .11;
	vec3 so = dark.rgb * mix(.62, 1.55, lit);
	so = mix(so, mid.rgb * mix(.45, 1.05, heat), 1. - band(seam, w, .008));
	so = mix(so, hot.rgb, (1. - band(seam, w * .42, .008)) * step(.12, heat));
	ALBEDO = mix(fire, so, soot) * mix(1., power, heat);
}
