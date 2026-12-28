#include "res://shaders/common.gdshaderinc"
#ifdef CUT
#include "res://shaders/clip.gdshaderinc"
#endif
// Trees, rocks and house pieces. lod > 0: the detailed copy, gone beyond that distance. lod < 0: the light copy, only seen beyond it.
// INSTANCE_CUSTOM: x = how charred, y = how hot the embers are.
uniform float lod = 0.0;
uniform float leafy = 0.0;
uniform float emit = 0.0;
uniform float rim = .35;
uniform float rocky = 0.0;   // 1 boulder, 2 mesa rock
#ifdef CUT
uniform mat4 home;           // where it stood, so that its pattern does not swim
uniform float ash = 0.;
#endif
varying vec3 op;
varying vec4 cu;
varying float rnd;
varying vec3 wp;
varying vec2 io2;
void vertex() {
	op = VERTEX;
	cu = INSTANCE_CUSTOM;
	vec3 io = MODEL_MATRIX[3].xyz;
#ifdef CUT
	cu.x = max(cu.x, ash);
	cwp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	if (rocky > .5) io = home[3].xyz;
#endif
	rnd = h21(floor(io.xz * 1.7));
	io2 = io.xz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
#ifdef CUT
	if (rocky > .5) wp = (home * vec4(VERTEX, 1.)).xyz;
#endif
	float d = distance(io.xz, cam_pos.xz);
	if (lod < 0. && cu.x > 0.) VERTEX.xz *= mix(1., .35, cu.x);
	if ((lod > 0. && d > lod) || (lod < 0. && d < -lod)) VERTEX = vec3(0.);
}
void fragment() {
#ifdef CUT
	if (dot(clip.xyz, cwp) < clip.w) discard;
#endif
	if (leafy > .5 && length(VERTEX) < 3.4 - texture(noise_tex, op.xy * .55 + op.zz * .43).r * 1.6) discard;
	vec3 c = COLOR.rgb * mix(1., mix(.86, 1.13, rnd), step(.5, abs(lod)));
	float glow = 0.;
	if (rocky > .5) {
		vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz;
		bool moss = COLOR.g > COLOR.r * 1.12 && COLOR.g > COLOR.b * 1.12;
		vec4 gr = texture(cmap, wuv(io2));
		vec3 kc = texture(kmap, wuv(io2)).rgb;
		vec3 n0 = n;
		vec2 s = stone(wp, n, .11, .55);
		if (rocky > 1.5) c = mesa(wp.y, (texture(noise_tex, wp.xz * .013).r - .5) * 5., fwidth(wp.y));
		else c = kc * mix(.92, 1.12, rnd);
		c *= (.74 + s.x * .54) * (1. - s.y * .14);
		if (rocky < 1.5 && (moss || n0.y > .80 + (s.x - .5) * .5) && gr.a > .25) { c = gr.rgb * (.8 + s.x * .3); n = n0; }
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	}
	if (cu.x > .001) {
		float n = texture(noise_tex, op.xy * .55 + op.zz * .43 + rnd).r;
		float n2 = texture(noise_tex, op.xz * .8 + op.y * .9 + rnd * 3.).r;
		float ch = cu.x * 1.25 - n * .55;
		if (leafy > .5 && n < cu.x * 1.25 - .12) discard;
		float k = band(ch, .16, .05);
		float cr = 1. - band(abs(n2 - .5) + abs(n - .5) * .25, .035, .02);
		c = mix(c, vec3(.030, .022, .026) * mix(.6, 1.7, band(n2, .56, .03)), k);
		float front = band(ch, .08, .04) * (1. - band(ch, .24, .05));
		glow = cu.y * max(front, k * cr * (.65 + .35 * sin(fx_time * 2.6 + n * 25. + rnd * 9.)));
	}
	ALBEDO = c;
	vec3 amb = mix(vec3(.40, .42, .66), vec3(.24, .26, .52), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y;
	float r = smoothstep(.62, .72, 1. - max(dot(NORMAL, VIEW), 0.)) * rim;
	EMISSION = c * amb * (1. + .22 * up) + r * c * mix(vec3(1.1, 1., .8), vec3(.4, .5, .9), night);
	EMISSION += c * emit + vec3(2.0, .62, .09) * glow;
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
