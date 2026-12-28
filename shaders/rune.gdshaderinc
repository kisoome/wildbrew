// letters nobody can read, drawn from a few strokes each
float rh(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / max(dot(d, d), .0001), 0., 1.)); }
float glyph(vec2 p, float id) {   // p in 0..1
	float d = 9.;
	vec2 a = vec2(.5, .05);
	for (int i = 0; i < 4; i++) {
		float k = float(i);
		vec2 b = floor(vec2(rh(vec2(id, k + 1.3)) * 2.99, rh(vec2(id + 3.1, k + 5.7)) * 3.99)) * vec2(.32, .30) + vec2(.18, .05);
		d = min(d, seg(p, a, b));
		a = i == 1 ? vec2(.5, .95) : b;
	}
	return d;
}
// a round seal, radius 1. returns how much ink
float seal(vec2 q, float spin, float n, float w) {
	float r = length(q), t = atan(q.y, q.x) + spin;
	float a = 1. - smoothstep(w, w * 1.5, abs(r - .97));
	a = max(a, 1. - smoothstep(w * .6, w, abs(r - .915)));
	a = max(a, 1. - smoothstep(w * .7, w * 1.2, abs(r - .68)));
	float c = t / 6.28318 * n, id = mod(floor(c), n);
	vec2 g = vec2((fract(c) - .5) * 6.28318 * r / n / .15 + .5, (r - .725) / .145);
	if (g.x > 0. && g.x < 1. && g.y > 0. && g.y < 1.) a = max(a, 1. - smoothstep(.055, .085, glyph(g, id + 7.)));
	float c2 = fract((t - spin * 2.3) / 6.28318 * 40.);
	a = max(a, (1. - smoothstep(w * .6, w, abs(r - .62))) * step(.35, c2));
	a = max(a, step(.90, fract(c * 5.)) * step(.885, r) * step(r, .915));
	return a;
}
