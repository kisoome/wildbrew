shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
// A breaker that rears up, curls over and falls on its face. UV.x across, UV.y from tail to toe.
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
	float lines = texture(noise_tex, vec2(x * .16 + fine * .12, v * .16 - fx_time * .22)).r;
	vec3 deep = vec3(.010, .070, .19), blue = vec3(.012, .24, .47), teal = vec3(.05, .55, .66), lit = vec3(.36, .92, .82);
	float k = hh * .85 + (flow - .5) * .75 + .06;
	vec3 c = mix(deep, blue, band(k, .16, .02));
	c = mix(c, teal, band(k, .46, .02));
	c = mix(c, lit, band(k, .74, .02));
	float swell = sin((v * 34. + (flow - .5) * 7. + x * .05) - fx_time * 3.2);   // long bands climbing to the crest
	c = mix(c, c * 1.45 + .025, band(swell, .80, .10) * .8 * smoothstep(.02, .12, v));
	c = mix(c, c * 1.35 + .02, band(lines, .66, .012) * .5);              // streaks drawn up the face
	float lip = smoothstep(.13, .0, abs(v - .56));
	float foam = band(fine * .55 + flow * .35 + lip * .62, .70, .02);
	foam = max(foam, band(fine * .6 + smoothstep(.84, 1., v) * .75, .66, .02));   // boiling toe
	foam = max(foam, band(fine * .7 + smoothstep(.10, .0, v) * .5, .62, .02));
	foam = max(foam, band(fine * .8 + smoothstep(.26, .42, v) * step(v, .56) * .42, .78, .02));   // lace running down from the crest
	vec3 white = mix(vec3(.62, .86, .96), vec3(1.12, 1.14, 1.12), band(fine, .50, .03));
	c = mix(c, white, foam);
	float sp = step(.986, h21(floor(vec2(x * 1.6, v * 46. - fx_time * 9.)))) * band(hh, .4, .1);
	c += sp * vec3(.9, 1., 1.);
	if (v < .03 && fine > .42) discard;
	if (v > .985 && fine > .46) discard;
	c *= mix(1., .62, night);
	ALBEDO = c;
}