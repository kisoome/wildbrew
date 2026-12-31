shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// Hugs the ground: rune circles, burning rings, cracks, shock ripples.
uniform int pat = 0;
uniform vec4 col : source_color = vec4(1., .6, .2, 1.);
uniform vec4 col2 : source_color = vec4(1., .95, .7, 1.);
uniform float thin = .11;
uniform float prog = 0.0; // 0..1 lifetime
uniform float grow = 1.0;
uniform float power = 2.0;
varying vec2 lp;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	lp = VERTEX.xz;
	vec4 pool = here(w.xz) ? textureLod(flowmap, wuv(w.xz), 0.) : vec4(0.);
	float far = step(230., max(abs(w.x - pool_at.x), abs(w.z - pool_at.z)));      // out there the sea is flat
	w.y = max(land(w.xz) + pool.a * step(.03, pool.a), mix(-99., level(w.xz) + .03, far)) + .07;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
}
float ln(float d, float w) { return 1. - smoothstep(w, w + .008, abs(d)); }
void fragment() {
	float r = length(lp), t = atan(lp.y, lp.x);
	float a = 0., w = 0.;
	float n = texture(noise_tex, lp * .45 + .2).r;
	float n2 = texture(noise_tex, lp * 1.1 + fx_time * .05).r;
	if (pat == 0) {
		float g = grow; float rr = r / max(g, .001);
		float s = fx_time * .5;
		a = max(ln(rr - .96, .012), ln(rr - .74, .008));
		float k = fract((t + s) / 6.28318 * 12.) - .5;
		float gl = step(abs(rr - .85), .055) * step(abs(k), .28) * step(.35, h21(floor(vec2((t + s) / 6.28318 * 36., rr * 28.))));
		a = max(a, gl);
		for (int i = 0; i < 2; i++) {
			float o = s * (i == 0 ? -1. : 1.) * .7;
			float q = abs(mod(t + o + float(i) * 1.0472, 2.0944) - 1.0472);
			a = max(a, ln(rr * cos(q) - .37, .010) * step(rr, .745));
		}
		a = max(a, ln(rr - .33, .008));
		a = max(a, (1. - rr) * .22 * step(rr, 1.));
		w = a * .5;
	} else if (pat == 1) {
		float c = sqrt(prog); float e = r - c * .95 + (n - .5) * .06;
		a = band(e, -thin * (1. - prog), .01) * (1. - band(e, 0., .008)); w = band(e, -thin * .28, .008);
	} else if (pat == 2) {
		float c = .45 + .5 * smoothstep(0., .8, prog); float e = abs(r - c + (n - .5) * .22);
		a = 1. - band(e, .05 * (1. - prog * .5) + n2 * .05, .012); w = 1. - band(e, .02, .01);
		a = max(a, band(n2 * (1. - r), .42 + prog * .3, .02) * step(r, c));
	} else if (pat == 3) {
		float q = abs(fract(t / 1.0472 + n * .15) - .5); float s = r / max(grow, .01);
		a = (1. - band(s + (n - .5) * .5 + q * .5, .92, .03)) * mix(.45, 1., band(n2, .55, .03)); w = band(n2, .62, .02);
	} else if (pat == 4) {
		a = pow(max(1. - r, 0.), 1.5) * .8; w = 0.;
	} else if (pat == 5) {
		float k = abs(texture(noise_tex, lp * .32 + .13).r - .5) + abs(texture(noise_tex, lp * .8 + .7).r - .5) * .25;
		a = (1. - band(k, .045 * (1.1 - r), .008)) * step(r, grow); w = 1. - band(k, .018 * (1.1 - r), .006);
	} else if (pat == 6) {
		a = max(ln(r - .95, .015), ln(r - .88, .006));
		float k = abs(fract(t / 6.28318 * 12.) - .5) ; a = max(a, step(.47, k) * step(.76, r) * step(r, .88));
		float h1 = abs(sin(t - fx_time * 6.)) * r, h2 = abs(sin(t - fx_time * .8)) * r;
		a = max(a, max(step(h1, .015) * step(r, .8) * step(0., cos(t - fx_time * 6.)), step(h2, .025) * step(r, .5) * step(0., cos(t - fx_time * .8)))); w = a;
	} else {
		float v = texture(noise_tex, vec2(t / 6.28318 * 2. + r * 1.4 - fx_time * .35, r * .8 + fx_time * .25)).r;
		a = band(v + (1. - r) * .25, .58, .02) * step(r, 1.) * smoothstep(1., .8, r); w = band(v, .62, .03);
	}
	float f = (pat == 0 || pat == 3 || pat == 5) ? 1. - smoothstep(.75, 1., prog) : 1. - smoothstep(.6, 1., prog);
	a *= f * step(r, 1.);
	if (a < .02) discard;
	ALBEDO = mix(col.rgb * (1. + (power - 1.) * .15), col2.rgb * (1. + (power - 1.) * .4), w);
	ALPHA = clamp(a, 0., 1.);
}