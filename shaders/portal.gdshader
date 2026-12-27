shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// A doorway cut into the sky: turning runes around a hole full of stars.
uniform vec4 hot : source_color = vec4(1.);
uniform vec4 mid : source_color = vec4(1., .8, .3, 1.);
uniform vec4 deep : source_color = vec4(.05, .03, .20, 1.);
uniform float open = 1.0;
uniform float hole = 1.0;
uniform float spin = 1.0;
float ln(float d, float w) { return 1. - smoothstep(w, w + .008, abs(d)); }
void fragment() {
	vec2 p = (UV - .5) * 2.;
	float r = length(p) / max(open, .001);
	if (r > 1.) discard;
	float t = atan(p.y, p.x), s = fx_time * spin;
	float a = 0.;
	a = max(a, ln(r - .965, .016));
	a = max(a, ln(r - .80, .010));
	a = max(a, ln(r - .60, .014));
	float k = fract((t + s) / 6.28318 * 16.);
	a = max(a, step(abs(r - .882), .052) * step(abs(k - .5), .27) * step(.35, h21(floor(vec2((t + s) / 6.28318 * 48., r * 34.)))));
	float q = abs(mod(t - s * .7, 1.0472) - .5236);
	a = max(a, ln(r * cos(q) - .66, .012) * step(.60, r) * step(r, .80));
	float tick = step(.44, abs(fract((t - s * 1.6) / 6.28318 * 36.) - .5)) * step(.61, r) * step(r, .66);
	a = max(a, tick);
	vec3 c = mix(mid.rgb * 1.25, hot.rgb * 1.7, a);
	float al = a;
	if (hole > 0. && r < .59) {
		vec2 u = vec2(t / 6.28318 * 3. + log(r + .02) * .9 - s * .5, log(r + .02) * .7 + s * .4);
		float n = texture(noise_tex, u * vec2(.33, .6)).r;
		c = mix(deep.rgb, mid.rgb * .7, band(n, .56, .03));
		c = mix(c, hot.rgb * 1.5, band(n, .68, .02));
		vec2 sg = floor(p * 60.);
		c += step(.985, h21(sg)) * (.6 + .4 * sin(fx_time * 6. + h21(sg + 3.) * 40.)) * 1.4;
		c = mix(c, hot.rgb * 2.2, smoothstep(.34, .0, r));
		al = 1.;
	} else if (r > .59) al = max(al, .20);
	if (al < .05) discard;
	ALBEDO = c;
	ALPHA = al;
}