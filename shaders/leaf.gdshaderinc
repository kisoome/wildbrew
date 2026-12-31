#include "res://shaders/common.gdshaderinc"
#ifdef CUT
#include "res://shaders/clip.gdshaderinc"
#endif
uniform float sway = .10;
uniform float lod = 0.0;
uniform float bake = 0.0;
varying vec4 cu;
varying vec3 op;
varying vec3 vn;
varying float br;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float g = textureLod(noise_tex, w.xz * .012 + fx_time * .035, 0.).r - .4;
	float k = sway * wind_amt * smoothstep(0., 3., VERTEX.y + 1.);
	VERTEX.xz += vec2(g, g * .6) * k * 4.;
	VERTEX.y += sin(fx_time * 3.1 + w.x * 2. + w.z * 1.7) * .03 * wind_amt;
	vn = NORMAL;
	br = h21(floor(MODEL_MATRIX[3].xz));
	op = VERTEX;
#ifdef CUT
	cwp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
#endif
	cu = INSTANCE_CUSTOM;
	if (lod > 0. && distance(MODEL_MATRIX[3].xyz, cam_pos) > lod) VERTEX = vec3(0.);
}
void fragment() {
#ifdef CUT
	if (dot(clip.xyz, cwp) < clip.w) discard;
#endif
	if (length(VERTEX) < 3.4 - texture(noise_tex, op.xy * .5 + op.zz * .3).r * 1.6) discard;   // never a face full of leaves
	vec3 n = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(vn, 0.)).xyz);
	NORMAL = n;
	vec3 c = COLOR.rgb * mix(.88, 1.12, br);
	float glow = 0.;
	if (cu.x > .001) { // leaves curl up in a creeping line of embers
		float n = texture(noise_tex, op.xy * .55 + op.zz * .43 + br).r;
		float b = cu.x * 1.35 - .08;
		if (n < b - .06) discard;
		c = mix(c, vec3(.05, .03, .03), 1. - band(n, b + .10, .06));
		glow = (1. - band(n, b + .02, .03)) * cu.y;
	}
	ALBEDO = c;
	vec3 amb = mix(vec3(.42, .46, .62), vec3(.22, .26, .5), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	EMISSION = c * amb;
	// light glowing through the canopy when looking toward the sun
	float thru = pow(max(dot(-VIEW, normalize((VIEW_MATRIX * vec4(sun_vec, 0.)).xyz)), 0.), 3.);
	EMISSION += c * thru * .55 * (1. - night);
	EMISSION += vec3(2.0, .6, .08) * glow;
	if (bake > .5) {
		ALBEDO = vec3(0.);
		EMISSION = bake < 1.5 ? COLOR.rgb : vec3(n.xy * .5 + .5, 0.);
	}
}
#include "res://shaders/toonlight.gdshaderinc"
