shader_type canvas_item;
render_mode unshaded;
// An eye that opens across the screen, drawn with ink, and then you are looking out of it.
uniform float open = 1.0;      // the lids
uniform float strip = 1.0;     // how much of the dark band it opens in is there
uniform float deep = 0.0;      // 0 in front of it, 1 through the pupil and gone
uniform float turn = 0.0;
uniform float kind = 0.0;      // 0 three commas, 1 a pinwheel
uniform float amt = 1.0;
uniform float edge = 0.0;      // what stays while it is open: red at the rim of the picture
uniform float asp = 1.777;
float aa(float d, float w) { return 1. - smoothstep(-w, w, d); }
float h11(float n) { return fract(sin(n * 91.7) * 43758.5); }
vec4 mark(vec2 q, float r, float w) {      // the iris: colour, and how much of it there is
	float a = atan(q.y, q.x) + turn;
	vec3 red = mix(vec3(.95, .06, .05), vec3(.42, .0, .02), smoothstep(.45, 1., r));
	red = mix(red, vec3(1., .34, .20), smoothstep(.62, .15, abs(r - .30)) * .22);
	red *= .88 + .12 * sin(a * 34. + sin(a * 9.) * 3.);
	float ink = aa(.93 - r, w);
	if (kind < .5) {
		ink = max(ink, aa(r - .19, w));
		ink = max(ink, aa(abs(r - .56) - .012, w) * .8);
		for (int i = 0; i < 3; i++) {
			float b = a - float(i) * 2.0944;
			b = mod(b + 3.14159, 6.28318) - 3.14159;
			vec2 p = vec2(cos(b), sin(b)) * r;
			ink = max(ink, aa(length(p - vec2(.56, 0.)) - .115, w));
			float u = clamp(b / .62, 0., 1.);      // and its tail, curling out
			ink = max(ink, aa(abs(r - (.56 + .075 + u * u * .13)) - .062 * (1. - u), w) * step(0., b) * step(b, .62));
		}
	} else {
		float b = a + r * 1.55;
		float k = abs(mod(b * 3. / 6.28318, 1.) - .5) * 2.;      // three blades, curved, wide in the middle and sharp at the rim
		float blade = .62 * (1. - smoothstep(.22, .90, r)) + .02;
		ink = max(ink, aa((k - blade) * r, w * 1.4) * step(r, .92));
		ink = max(ink, aa(r - .24, w));
		ink *= 1. - aa(r - .085, w);
	}
	return vec4(mix(red, vec3(.02, .0, .01), ink), aa(r - 1., w));
}
void fragment() {
	vec2 p = (UV - .5) * vec2(asp, 1.) * 2.;
	vec2 s = p / (1. + deep * 9.);
	s.y += s.x * .05;
	float w = fwidth(p.y) * 1.4 / (1. + deep * 9.);
	vec4 c = vec4(0.);
	// the band, torn at its edges like a brush stroke
	float tear = (h11(floor(s.x * 38.)) - .5) * .018 + sin(s.x * 7.) * .012;
	float hgt = .43 * strip * (1. - .25 * s.x * s.x / (asp * asp));
	float bandy = aa(abs(s.y) - hgt - tear, w);
	vec3 skin = mix(vec3(.045, .012, .025), vec3(.13, .02, .04), smoothstep(.45, .0, abs(s.y)));
	skin += vec3(.22, .015, .02) * smoothstep(.75, .2, length(s * vec2(.8, 1.6))) * open;
	c = vec4(skin, bandy);
	// lids
	float x = s.x / .80;
	float in_ = step(abs(x), 1.);
	float up = -(.300 * pow(max(1. - x * x, 0.), .62) + .035 * x) * open;
	float dn = (.205 * pow(max(1. - x * x, 0.), .85) - .030 * x) * open;
	float eye_ = min(aa(up - s.y, w), aa(s.y - dn, w)) * in_;
	vec3 white = mix(vec3(.93, .90, .92), vec3(.52, .40, .47), smoothstep(.10, -.02, s.y - up));
	white = mix(white, vec3(.80, .42, .42), smoothstep(.45, .8, abs(s.x)) * .6);
	vec2 q = (s - vec2(0., -.018)) / .235;
	vec4 m = mark(q, length(q), w / .235);
	white = mix(white, m.rgb, m.a);
	white += vec3(1.) * aa(length(q - vec2(-.38, -.42)) - .12, w / .235) * .9;
	white *= 1. - .45 * smoothstep(.075, .0, s.y - up);
	c.rgb = mix(c.rgb, white, eye_);
	c.a = max(c.a, eye_);
	// the upper lid is a thick stroke, with lashes; the lower a thin one
	float lash = aa(abs(s.y - up + .012) - (.022 + .020 * (x + .4) * step(-.4, x)), w) * step(abs(x), 1.03);
	float low = aa(abs(s.y - dn) - .006, w) * in_ * .8;
	float fold = aa(abs(s.y - up * 1.22 + .045) - .005, w) * step(abs(x), .86) * .7 * open;
	c.rgb = mix(c.rgb, vec3(.01, .0, .005), max(max(lash, low), fold) * step(.01, open));
	c.a = max(c.a, lash * bandy);
	// thin enough to see what is coming: the band a shadow, the white a haze, the iris stained glass; only the ink is ink
	float line_ = max(max(lash, low), fold);
	float see = mix(mix(.26, .22, eye_), mix(.42, .70, step(dot(m.rgb, vec3(1.)), .12)), eye_ * m.a);
	c.a *= max(see, line_ * .62);
	c.a *= amt * (1. - smoothstep(.10, .75, deep));
	float rim = smoothstep(.62, 1.25, length(p / vec2(asp, 1.)) + .03 * sin(atan(p.y, p.x) * 9. + TIME * .7));
	vec4 r = vec4(.62, .0, .03, rim * edge * .38);
	COLOR = vec4(mix(r.rgb, c.rgb, c.a), max(c.a, r.a * (1. - c.a)));
}
