shader_type canvas_item;
#include "res://shaders/rune.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float grey = 0.0;      // time stop, 0..1 spreads from the centre
uniform float hurt = 0.0;
uniform vec4 flash : source_color = vec4(1., 1., 1., 0.);
uniform float speed = 0.0;
uniform float aberr = 0.0;
uniform vec2 center = vec2(.5);
uniform float wave = 0.0;      // time stop: a sphere of wrong colours rushes out and back
uniform float ripple = 0.0;    // 0..1 progress of a screen shock ring
uniform vec4 tone = vec4(1., 1., 1., 0.);   // the light of a very big spell on everything that is not the spell
uniform int ink = 0;           // comic frames: 0 off, 1 lines on paper, 2 cut-out silhouettes, 3 colour and a star, 4 a seal in the dark
uniform vec4 paper : source_color = vec4(1.);
uniform vec4 pen : source_color = vec4(0., 0., 0., 1.);
uniform vec2 ink_at = vec2(.5);
uniform float ink_n = 0.0;     // a new drawing every time it changes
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
	if (speed > 0.) {
		float a = atan(d.y, d.x);
		float l = fract(sin(floor(a * 42.) * 12.98 + floor(TIME * 18.)) * 43758.5);
		c = mix(c, vec3(1.), step(.88, l) * smoothstep(.45, .95, r) * .45 * speed);
	}
	float v = smoothstep(.45, 1.15, r);
	c = mix(c, c * vec3(.62, .55, .72), v * .45);
	c = mix(c, vec3(.75, .04, .10), v * hurt);
	if (ink > 0) c = comic(u, SCREEN_PIXEL_SIZE, asp);
	c = mix(c, flash.rgb, flash.a);
	COLOR = vec4(c, 1.);
}
