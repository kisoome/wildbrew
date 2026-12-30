shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
// The same wave, of sand: a breaker that rears up, curls over and falls on its face. UV.x across, UV.y from tail to toe.
uniform float half_w = 34.0;
uniform float tall = 13.0;
uniform float curl = .3;
uniform float seed = 0.0;
varying float hh;
varying vec2 q;
void vertex() {
	float u = UV.x * 2. - 1., v = UV.y;
	float wob = .5 + .30 * sin(u * 5.0 + seed * 9. + fx_time * .7) + .16 * sin(u * 11.0 - fx_time * 1.1 + seed * 4.);
	float edge = 1. - pow(abs(u), 3.5);
	float H = tall * edge * (.86 + .26 * wob);
	float cu = clamp(curl * (.55 + .9 * texture(noise_tex, vec2(u * .4 + 3. + seed, fx_time * .06)).r) * (.35 + .65 * edge), 0., 1.);
	float R = H * .40;
	vec2 C = vec2(0., H - R), p;           // x = forward, y = up
	float ae = mix(1.35, -1.05, cu);       // where the lip ends
	if (v < .40) {
		float s = v / .40;
		p = mix(vec2(-tall * 1.75, 0.), vec2(0., H), vec2(s, s * s * (1.9 - .9 * s)));
	} else if (v < .62) {
		float a = mix(1.5708, ae, (v - .40) / .22);
		p = C + R * vec2(cos(a) * (1.0 + .35 * cu), sin(a));
	} else if (v < .80) {
		float a = mix(ae, 3.1416, (v - .62) / .18);
		p = C + R * .82 * vec2(cos(a) * (1.0 + .30 * cu * step(a, 1.57)), sin(a));
	} else {
		float s = (v - .80) / .20;
		vec2 a = C - vec2(R * .82, 0.);
		p = mix(a, vec2(tall * .62, 0.), vec2(s * s, 1. - (1. - s) * (1. - s)));
	}
	p.y += sin(u * 38. + fx_time * 5. + v * 9.) * .16 * edge * smoothstep(0., .2, v) * smoothstep(1., .85, v);
	hh = p.y / max(tall, .01);
	q = vec2(u * half_w, v);
	vec3 w = (MODEL_MATRIX * vec4(u * half_w, 0., -p.x, 1.)).xyz;
	vec3 base = (MODEL_MATRIX * vec4(u * half_w, 0., 0., 1.)).xyz;
	float g = mix(max(land(w.xz), 0.), max(land(base.xz), 0.), clamp(p.y / 4., 0., 1.));
	w.y = g + p.y - .25;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
}
void fragment() {
	float v = q.y, x = q.x;
	float flow = texture(noise_tex, vec2(x * .030 + seed, v * .55 - fx_time * .42)).r;
	float fine = texture(noise_tex, vec2(x * .10, v * 1.1 - fx_time * .75)).r;
	float grain = texture(noise_tex, vec2(x * .85, v * 9. - fx_time * 3.4)).r;
	float lines = texture(noise_tex, vec2(x * .30 + fine * .10, v * .16 - fx_time * .30)).r;
	vec3 dark = vec3(.40, .25, .13), mid = vec3(.66, .46, .25), lit = vec3(.88, .68, .41), top = vec3(1.0, .85, .58);
	float k = hh * .80 + (flow - .5) * .85 + .10;
	vec3 c = mix(dark, mid, band(k, .20, .02));
	c = mix(c, lit, band(k, .50, .02));
	c = mix(c, top, band(k, .80, .02));
	c = mix(c, c * .74, band(lines, .60, .012) * .75);      // furrows running up the face
	c = mix(c, c * 1.18, band(1. - lines, .60, .012) * .6);
	float lip = smoothstep(.13, .0, abs(v - .56));
	float dust = band(fine * .55 + flow * .35 + lip * .50, .72, .02);
	dust = max(dust, band(fine * .6 + smoothstep(.84, 1., v) * .7, .66, .02));
	c = mix(c, mix(vec3(.90, .72, .46), vec3(1.10, .94, .68), band(fine, .50, .03)), dust);
	c *= .88 + .24 * step(.58, grain) - .10 * step(grain, .38);
	if (v < .05 && fine > .36) discard;
	if (v > .97 && fine > .40) discard;
	if (lip > .2 && grain + fine > 1.22) discard;
	c *= mix(1., .55, night);
	ALBEDO = c;
}
