// the surface of whatever runs over the land, taken straight from the simulation
uniform float step_ = 1.0;
varying vec3 wp;
varying float bare;      // 1: no water anywhere near, so nothing to draw towards
float top_(ivec2 c, out float d) {
	c = clamp(c, ivec2(0), ivec2(2047));
	d = texelFetch(FLUID, c, 0).a;
	return texelFetch(bedmap, c, 0).r + d;
}
// how deep it is here and how it runs. Next to the wall of a tunnel the ground leaps up to the mountain top: such a column has no say in it
void wet_(vec3 w, inout vec4 fl, inout float d) {
	if (d > -.4) return;
	vec2 g = w.xz + WS * .5;
	ivec2 b = ivec2(floor(g));
	vec2 f = fract(g);
	float n = 0., bed = 0.;
	vec4 q = vec4(0.);
	for (int i = 0; i < 4; i++) {
		ivec2 o = ivec2(i & 1, i >> 1), c = clamp(b + o, ivec2(0), ivec2(2047));
		float h = texelFetch(bedmap, c, 0).r;
		if (h > w.y + 3.) continue;
		float k = mix(1. - f.x, f.x, float(o.x)) * mix(1. - f.y, f.y, float(o.y)) + 1e-4;
		n += k; bed += h * k; q += texelFetch(FLUID, c, 0) * k;
	}
	if (n > 0.) { fl = q / n; d = w.y - bed / n; }
}
void vertex() {
	bare = 0.;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	ivec2 c = ivec2(round(w.xz + WS * .5));
	int s = int(step_);
	float d, y = top_(c, d);
	float a, b, e, f;
	float ya = top_(c + ivec2(s, 0), a), yb = top_(c - ivec2(s, 0), b), ye = top_(c + ivec2(0, s), e), yf = top_(c - ivec2(0, s), f);
	float wet = step(.03 + .05 * step(1.5, step_), d);
	vec4 k = step(vec4(.03), vec4(a, b, e, f));
	if (wet < .5) {        // dry: carry the neighbours' level on into the bank, so that the shore is where the ground says
		float n = dot(k, vec4(1.));
		vec4 l4 = mix(vec4(999.), vec4(ya, yb, ye, yf), k);
		float lv = min(min(l4.x, l4.y), min(l4.z, l4.w));
		if (n < .5)          // round a corner? A sheet up to the top of the mountain is no shore
			for (int i = 0; i < 4; i++) {
				float q, yq = top_(c + s * ivec2(i < 2 ? 1 : -1, (i & 1) * 2 - 1), q);
				if (q >= .03) { lv = min(lv, yq); n += 1.; }
			}
		bare = n > 0. ? 0. : 1.;
		y = n > 0. ? min(y - .04, lv) : y - 1.2;
	}
	ya = mix(y, ya, k.x * wet); yb = mix(y, yb, k.y * wet); ye = mix(y, ye, k.z * wet); yf = mix(y, yf, k.w * wet);
	vec4 t = step(vec4(.3), vec4(a, b, e, f)) * step(.3, d);        // trickles keep to themselves
	if (wet > .5) y = mix(y, dot(mix(vec4(y), vec4(ya, yb, ye, yf), t), vec4(.25)), .55);      // no zigzags along a steep front
	NORMAL = normalize(vec3(yb - ya, 2. * step_, yf - ye));
#ifdef LAVA
	y += (sin(w.x * .22 + fx_time * .5) + sin(w.z * .27 + fx_time * .4)) * .07 * clamp(d * .4, 0., 1.);
#else
	float ice = textureLod(pmap, wuv(w.xz), 0.).g;
	y += (sin(w.x * .35 + fx_time * 1.3) * .07 + sin(w.z * .5 + fx_time * 1.7) * .06) * clamp(d * .5, 0., 1.) * (1. - ice);
#endif
	w.y = y;
	wp = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
}
