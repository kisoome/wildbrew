shader_type canvas_item;
#include "res://shaders/rune.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float grey = 0.0;      // time stop, 0..1 spreads from the centre
uniform float hurt = 0.0;
uniform vec4 flash : source_color = vec4(1., 1., 1., 0.);
uniform float dazed = 0.0;     // blinded: 1 is nothing but white, then it all comes back, badly at first
uniform vec2 burnt = vec2(.5); // and what did it stays where it was in the eye
uniform float flare = 0.0;     // the sun in the lens
uniform vec2 sun_at = vec2(.5);
uniform float sun_r = .03;
uniform vec3 sun_c = vec3(1., .9, .7);
uniform float wide = 1.7778;
varying flat float shine;
uniform float speed = 0.0;
uniform float aberr = 0.0;
uniform vec2 center = vec2(.5);
uniform float wave = 0.0;      // time stop: a sphere of wrong colours rushes out and back
uniform float ripple = 0.0;    // 0..1 progress of a screen shock ring
uniform vec4 tone = vec4(1., 1., 1., 0.);   // the light of a very big spell on everything that is not the spell
uniform float sea = 0.0;       // under water everything sways a little
uniform int ink = 0;           // comic frames: 0 off, 1 lines on paper, 2 cut-out silhouettes, 3 colour and a star, 4 a seal in the dark
uniform vec4 paper : source_color = vec4(1.);
uniform vec4 pen : source_color = vec4(0., 0., 0., 1.);
uniform vec2 ink_at = vec2(.5);
uniform float ink_n = 0.0;     // a new drawing every time it changes
void vertex() {
	shine = 0.;
	if (flare > .001) {      // how much of it is really to be seen: leaves, people and far hills stand before it
		for (int i = 0; i < 24; i++) {
			float a = float(i) * 2.39996, q = sqrt((float(i) + .5) / 24.) * .85;
			vec3 s = textureLod(screen, clamp(sun_at + vec2(cos(a) / wide, sin(a)) * q * sun_r, vec2(.002), vec2(.998)), 0.).rgb;
			shine += smoothstep(.94, .985, min(s.r, min(s.g, s.b)));
		}
		shine *= flare / 24.;
	}
}
// soft, warm and round: a glow, a few long beams, and the sun's pale ghosts on the far side of the middle
vec3 lens_(vec2 u, float asp) {
	vec2 k = vec2(asp, 1.);
	vec2 d = (u - sun_at) * k;
	float r = length(d), a = atan(d.y, d.x);
	vec2 ax = (vec2(.5) - sun_at) * k;
	float mid = 1. - smoothstep(.1, 1.0, length(ax));      // stronger the straighter you look into it
	vec3 f = sun_c * (exp(-r * 2.6) * .20 + exp(-r * 8.) * .34) * (.55 + .45 * mid);
	float turn = a + (sun_at.x - sun_at.y) * 1.3;
	float beam = pow(abs(cos(turn * 3.)), 26.) * .55 + pow(abs(cos(turn * 4. + .9)), 44.) * .35 + pow(abs(cos(turn * 7. + 2.1)), 20.) * .16;
	f += sun_c * beam * exp(-r * 4.2) * smoothstep(0., .05, r) * .42;
	f += sun_c * vec3(.8, .9, 1.1) * exp(-abs(d.y) * 90.) * exp(-abs(d.x) * 2.4) * .16;
	float hr = (r - .40) / .030;      // a ring of colours, hardly there
	f += vec3(exp(-pow(hr - 1., 2.)), exp(-hr * hr), exp(-pow(hr + 1., 2.))) * .065 * (.4 + .6 * smoothstep(-.4, 1., dot(d, ax) / max(r * length(ax), .001)));
	for (int i = 0; i < 6; i++) {
		float t = i == 0 ? .45 : i == 1 ? .78 : i == 2 ? 1.28 : i == 3 ? 1.52 : i == 4 ? 1.95 : 2.45;
		float s = i == 0 ? .030 : i == 1 ? .014 : i == 2 ? .048 : i == 3 ? .022 : i == 4 ? .085 : .040;
		vec3 h = i == 0 ? vec3(1., .72, .38) : i == 1 ? vec3(.55, 1., .70) : i == 2 ? vec3(.42, .78, 1.) : i == 3 ? vec3(1., .55, .62) : i == 4 ? vec3(.62, .52, 1.) : vec3(1., .82, .45);
		vec2 g = d - ax * t;
		float q = length(g) / s;
		f += h * (1. - smoothstep(.86, 1.04, q)) * (.060 + .095 * smoothstep(.2, 1., q)) * smoothstep(.04, .22, length(ax));
	}
	return f;
}
float lum(vec2 u) { return dot(textureLod(screen, u, 0.).rgb, vec3(.3, .59, .11)); }
float rays(float a, float r, float n, float s, float r0, float w) {
	float x = a / 6.28318 * n, id = floor(x);
	float h = rh(vec2(id + s * 3.1, s + 1.7));
	float start = r0 + h * h * .55;
	float half_ = w * (.35 + .65 * rh(vec2(id, s * 5.3))) * clamp((r - start) / .55, 0., 1.);
	return step(abs(fract(x) - .5), half_) * step(start, r);
}
vec3 comic(vec2 u, vec2 px, float asp) {
	vec2 d = u - ink_at;
	d.x *= asp;
	float r = length(d), a = atan(d.y, d.x) + 3.14159;
	vec3 src = textureLod(screen, u, 0.).rgb;
	float l = dot(src, vec3(.3, .59, .11));
	float e = abs(lum(u + vec2(px.x, 0.) * 1.5) - lum(u - vec2(px.x, 0.) * 1.5)) + abs(lum(u + vec2(0., px.y) * 1.5) - lum(u - vec2(0., px.y) * 1.5));
	float edge = step(.10, e);
	float ln = max(rays(a, r, 74., ink_n, .20, .5), rays(a, r, 160., ink_n + 9., .34, .42));
	if (ink == 1) {
		float ring = 1. - smoothstep(.004, .007, abs(r - .255 - .02 * rh(vec2(ink_n))));
		float k = max(max(edge * step(.19, r), ln), ring);
		return mix(paper.rgb, pen.rgb, k);
	}
	if (ink == 2) {
		float k = max(step(.56, l) * step(.05, r), ln);
		k = mix(k, 1. - k, step(.985, 1. - r * 2.));
		return mix(paper.rgb, pen.rgb, k);
	}
	if (ink == 3) {
		vec3 c = mix(paper.rgb * .45, paper.rgb, step(.30, l + (rh(floor(u * vec2(asp, 1.) * 90.)) - .5) * .05));
		c = mix(c, pen.rgb * .25, rays(a, r, 74., ink_n, .24, .42));
		c = mix(c, vec3(1.), rays(a, r, 60., ink_n + 4., .22, .30));
		float sp = .17 + .11 * abs(fract(a / 6.28318 * 23. + rh(vec2(ink_n))) - .5) * (.4 + 1.6 * rh(vec2(floor(a / 6.28318 * 23.), ink_n)));
		return mix(c, vec3(1., 1., .97), step(r, sp));
	}
	vec3 c = paper.rgb + pen.rgb * smoothstep(.45, 1., l) * .75;
	vec2 q = u - .5;
	q.x *= asp;
	c = mix(c, pen.rgb * 1.1, seal(q / .39, ink_n * .13, 22., .012));
	float cut = rays(a, r, 48., ink_n, .02, .16) * step(r, .6 * rh(vec2(floor(a / 6.28318 * 48.), ink_n)) + .15);
	return mix(c, mix(pen.rgb, vec3(1.), .55), cut);
}
void fragment() {
	vec2 u = SCREEN_UV;
	vec2 d = u - center;
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	d.x *= asp;
	float r = length(d);
	if (ripple > 0.) {
		float k = r - ripple * 1.6;
		u += normalize(d + .0001) * .035 * exp(-k * k * 260.) * (1. - ripple);
	}
	if (sea > 0.) u += sea * .0016 * vec2(sin(u.y * 21. + TIME * 1.7) + sin(u.y * 9. - TIME * 1.1), sin(u.x * 24. + TIME * 1.4)) * smoothstep(0., .06, min(min(u.x, 1. - u.x), min(u.y, 1. - u.y)));
	vec3 c = vec3(texture(screen, u + d * .012 * aberr).r, texture(screen, u).g, texture(screen, u - d * .012 * aberr).b);
	float g = dot(c, vec3(.3, .59, .11));
	if (tone.a > 0.) {
		float lit = smoothstep(.80, .98, max(c.r, max(c.g, c.b))) * smoothstep(.55, .80, g);
		c = mix(c, mix(c, vec3(g) * 1.25, .45) * tone.rgb, tone.a * (1. - lit));
	}
	float m = 1. - smoothstep(grey * 1.7 - .06, grey * 1.7, r);
	vec3 inv = vec3(g) * vec3(.72, .84, 1.06) + .02;
	c = mix(c, inv, m * step(.001, grey) * .92);
	if (wave > 0.) {
		float wr = wave * 1.25;
		float in_ = 1. - smoothstep(wr - .01, wr + .01, r + sin(atan(d.y, d.x) * 9. + TIME * 14.) * .012);
		vec3 neg = vec3(1.) - c;
		float q = r * 5. - TIME * 6.;
		neg = mix(neg, neg.gbr, .5 + .5 * sin(q)) * vec3(1.05, .85, 1.15);
		c = mix(c, neg, in_);
		c += (1. - smoothstep(0., .035, abs(r - wr))) * vec3(1., .95, .6);
	}
	float e = abs(r - grey * 1.7);
	c += (1. - smoothstep(0., .03, e)) * vec3(.6, .9, 1.) * step(.001, grey) * step(grey, .99);
	if (shine > .002 && ink == 0) {
		vec3 f = clamp(lens_(u, asp) * shine * (1. - grey), vec3(0.), vec3(1.));
		c = 1. - (1. - min(c, vec3(1.))) * (1. - f);
	}
	if (speed > 0.) {
		float a = atan(d.y, d.x);
		float l = fract(sin(floor(a * 42.) * 12.98 + floor(TIME * 18.)) * 43758.5);
		c = mix(c, vec3(1.), step(.88, l) * smoothstep(.45, .95, r) * .45 * speed);
	}
	float v = smoothstep(.45, 1.15, r);
	c = mix(c, c * vec3(.62, .55, .72), v * .45);
	c = mix(c, vec3(.75, .04, .10), v * hurt);
	if (ink > 0) c = comic(u, SCREEN_PIXEL_SIZE, asp);
	if (dazed > 0.) {
		vec2 px = vec2(1. / asp, 1.) * .055 * smoothstep(0., .7, dazed);
		vec3 far = vec3(0.);
		for (int i = 0; i < 14; i++) {
			float a = float(i) * 2.39996, q = sqrt((float(i) + .5) / 14.);
			far += textureLod(screen, clamp(u + vec2(cos(a), sin(a)) * q * px, vec2(.001), vec2(.999)), 0.).rgb;
		}
		c = mix(c, far / 14., smoothstep(0., .12, dazed));
		c = c * (1. + 2.6 * dazed) + dazed * .25;
		vec2 b = (u - burnt) * vec2(asp, 1.);
		float an = atan(b.y, b.x);
		float k = length(b) * (1. + .16 * sin(an * 7.) + .10 * sin(an * 13. + 2.));
		float spot = 1. - smoothstep(.10, .17, k);
		c = mix(c, vec3(1., 1., .97), smoothstep(.30, .62, dazed));
		float stay = smoothstep(.0, .22, dazed) * (1. - smoothstep(.50, .66, dazed));      // the hole it burnt: violet, with a green rim
		c = mix(c, mix(vec3(.30, .62, .34), vec3(.30, .16, .42), spot), (1. - smoothstep(.15, .23, k)) * stay * .8);
	}
	c = mix(c, flash.rgb, flash.a);
	COLOR = vec4(c, 1.);
}
