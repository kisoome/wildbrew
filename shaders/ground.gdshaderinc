varying vec3 wp;
varying float hewn;      // cut by a spell, whatever the paint says
#ifdef SLAB
// a piece of mountain on the move. It keeps the look of the place it was cut from until it has a new one
uniform vec3 org;
uniform float moved = 0.;
uniform float only = 0.;     // nothing but the glowing line of the cut
uniform float glow : hint_range(0., 2.) = 0.;
varying vec3 rp;
varying vec3 nl;
varying float hp;    // height over the cut it was made by
void vertex() {
	wp = VERTEX + org;
	rp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	nl = NORMAL;
	hewn = COLOR.r;
	hp = UV.x;
	if (only > .5) VERTEX += NORMAL * .12;
}
#elif defined(CAVE)
instance uniform vec4 den = vec4(0.);     // what it looks like down here: a colour, and .5 for living rock, 1 for laid stone
void vertex() {
	wp = round((MODEL_MATRIX * vec4(VERTEX, 1.)).xyz * 512.) / 512.;
	hewn = COLOR.r;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(wp, 1.));      // straight from where it is in the world, as below
}
#else
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	w.y = land(w.xz) + VERTEX.y; // skirts carry a negative Y
	wp = w;
	hewn = 0.;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
	NORMAL = land_n(w.xz, 1.);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.));      // not by way of the tile: two of them would round the same corner differently, and the sky shine through between them
}
#endif
#ifndef SLAB
// where a blade went through and nothing slid: a stroke on a screen, carried outwards from the eye (line.gd)
uniform vec4 seam_a[24];     // the eye, and w while it still glows
uniform vec4 seam_n[24];     // across it, and how far it bends at most
uniform vec4 seam_c[24];     // its middle, and half its angle
uniform vec4 seam_d[24];     // middle and reach on the map, and how far from the eye it starts
uniform float seam_k[24];
uniform sampler2D seam_t : filter_linear, repeat_disable;
uniform vec4 unmade = vec4(0., 0., 0., -1.);
// how far q is from the middle of cut i, straight across it. u: where along it, from -1 to 1
float slit(int i, vec3 q, out float u) {
	vec3 sd = q - seam_a[i].xyz;
	float sx = dot(sd, seam_c[i].xyz);
	float sy = dot(sd, cross(seam_n[i].xyz, seam_c[i].xyz));
	u = atan(sy, sx) / seam_c[i].w;
	vec2 off = textureLod(seam_t, vec2(((clamp(u, -1., 1.) * .5 + .5) * 32. + .5) / 33., (float(i) + .5) / 24.), 0.).rg;
	return dot(sd, seam_n[i].xyz) - length(vec2(sx, sy)) * off.r - off.g;
}
uniform int seams = 0;
#endif
// the streets of the capital: rings and four avenues of round cobbles. x how much street, y stone or gap, z which stone
vec3 street(vec2 p) {
	vec2 d = p - vec2(620., 1180.);
	float r = length(d), hb = length(d - vec2(0., 128.));
	if (r > 118. && hb > 30.) return vec3(0.);
	float cr = min(abs(d.x), abs(d.y));
	float e = max(max(max(4.2 - abs(r - 57.), 3.5 - abs(r - 73.5)), max(3.0 - abs(r - 90.5), 45. - r)), max(min(5.0 - cr, 112. - r), 26. - hb));
	if (e < -.4) return vec3(0.);
	bool ring_ = r < 45. || cr > 5.0 || r > 112.;
	vec2 g = ring_ ? vec2(r / .62, 0.) : (abs(d.x) < abs(d.y) ? vec2(d.y, d.x) : d) / .62;
	float row = floor(g.x);
	if (ring_) { float n_ = max(6., floor(6.2832 * row * .62 / .78)); g.y = atan(d.y, d.x) / 6.2832 * n_; }
	else g.y = g.y * .8;
	g.y += mod(row, 2.) * .5;
	vec2 f = abs(fract(g) - .5);
	float w = max(fwidth(r) / .62, .02);
	float gap = smoothstep(.36, .47, max(f.x, f.y) + dot(f, f) * .22) * (1. - smoothstep(.25, .8, w));
	return vec3(smoothstep(-.12, .12, e + (h21(vec2(floor(g.y), row)) - .5) * .5), gap, h21(vec2(floor(g.y), row + 7.)) * (1. - smoothstep(.3, .9, w)) + .5 * smoothstep(.3, .9, w));
}
void fragment() {
#ifdef SLAB
	if (only > .5 && (glow < .03 || hewn > .02 || hp > .25 + length(rp - cam_pos) * .006)) discard;
	vec3 n = normalize(nl);
	if (hewn > .02) {   // a fresh face: flat
		vec3 nr = normalize(cross(dFdy(rp), dFdx(rp)));
		n = transpose(mat3(MODEL_MATRIX)) * (dot(nr, cam_pos - rp) < 0. ? -nr : nr);
	}
#elif defined(CAVE)
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz);
#else
	bool near_ = here(wp.xz);
	if (near_ && texelFetch(holes, ivec2((wp.xz + 4096.) / 16.) & ivec2(127), 0).r > .5) {   // drawn by caves.gd instead
		// but not right from the border on: that is never the same pixel for both, and the sky showed through in between
		float lap = .02 + length(wp - cam_pos) * .0025;
		vec2 cell = mod(wp.xz + 4096., 16.);
		vec2 way = vec2(cell.x < 8. ? -1. : 1., cell.y < 8. ? -1. : 1.) * lap;
		ivec2 k0 = ivec2((wp.xz + 4096. + vec2(way.x, 0.)) / 16.) & ivec2(127), k1 = ivec2((wp.xz + 4096. + vec2(0., way.y)) / 16.) & ivec2(127), k2 = ivec2((wp.xz + 4096. + way) / 16.) & ivec2(127);
		if (min(min(texelFetch(holes, k0, 0).r, texelFetch(holes, k1, 0).r), texelFetch(holes, k2, 0).r) > .5) discard;
	}
	vec3 n = land_n(wp.xz, max(near_ ? .8 : 4., length(wp - cam_pos) * .003));
#endif
	vec3 bare_n = n;
	vec2 u = cuv(wp.xz);
	vec4 g = texture(cmap, u);
	vec4 p = here(wp.xz) ? textureLod(pmap, wuv(wp.xz), 0.) : vec4(0.);
#ifdef SLAB
	p = vec4(0.);
	g = mix(g, texture(cmap, cuv(rp.xz)), moved);
#endif
#ifdef SLAB
	p.b *= 1. - .9 * step(.02, hewn) * step(hewn, .5);
#endif
	p.b = max(p.b, smoothstep(.25, .6, hewn));      // (in a cave it is on its way from 0 to 1 there: undoing the dirt drew pale lines)
	vec3 cliff = texture(kmap, u).rgb;
#ifdef SLAB
	cliff = mix(cliff, texture(kmap, cuv(rp.xz)).rgb, moved);
#endif
	float n1 = texture(noise_tex, wp.xz * .013).r;
	float n2 = texture(noise_tex, wp.xz * .09).r;
	float n3 = texture(noise_tex, wp.xz * .33 + wp.y * .1).r;
#ifdef SLAB
	float dist = length(rp - cam_pos);
#else
	float dist = length(wp - cam_pos);
#endif
	float far = smoothstep(50., 170., dist);
	float mes = (1. - smoothstep(.40, .52, cliff.g / max(cliff.r, .01))) * step(.3, cliff.r);   // the striped mesa
	float dune = smoothstep(.40, .50, cliff.g / max(cliff.r, .01)) * smoothstep(.30, .45, cliff.r - cliff.b);
	vec3 grass = g.rgb * mix(.84, 1.12, band(n1, .5, .10)) * mix(.92, 1.07, band(n2, .52, .05));
	// bare ground: pebbles and dry cracks up close, ripples where the wind works the sand
	vec4 gd = texture(rock_tex, wp.xz * .16);
	float bare = (1. - smoothstep(.2, .6, g.a)) * (1. - far);
	grass *= 1. + bare * ((gd.b - .5) * .55 - gd.a * mix(.07, .03, dune));
	grass *= 1. - dune * bare * .13 * band(sin((wp.x * .83 + wp.z * .55) * 2.6 + n2 * 14. + n1 * 20.), .35, .3);
	// stone: facets that catch the sun one by one, larger ones further away
	vec3 rn = n;
	vec2 s1 = stone(wp, rn, mix(.062, .019, step(.5, far)), .85);
	if (far > 0. && far < 1.) { vec3 r2n = n; vec2 s2 = stone(wp, r2n, .019, .85); vec3 r1n = n; s1 = mix(stone(wp, r1n, .062, .85), s2, far); rn = normalize(mix(r1n, r2n, far)); }
	vec3 lay = cliff * mix(.95, 1.05, band(fract(wp.y * .11 + n1 * 1.1 + s1.x * .25), .5, .08));
	lay = mix(lay, mesa(wp.y, (n1 - .5) * 5. + (s1.x - .5) * .5, fwidth(wp.y) * .95), mes);
	vec3 rock = lay * (.70 + s1.x * .62) * (1. - s1.y * mix(.13, .34, far));
	// where grass meets stone: a ragged turf lip, a dark undercut below it, and tufts on every ledge
	float edge = n.y + (s1.x - .5) * .30 + (n2 - .5) * .10;
	float at_ = mix(.70, .80, max(mes, dune * .6));
	float steep = band(edge, at_, .018);
	rock *= mix(1., .58, band(edge, at_ - .10, .05) * step(.3, g.a));
	float ledge = band(rn.y + (n2 - .5) * .2, .72, .03) * band(n.y, .34, .10) * smoothstep(.15, .5, g.a) * (1. - mes);
	vec3 c = mix(mix(rock, g.rgb * .78, ledge), grass, steep);
	n = normalize(mix(rn, n, max(steep, ledge * .8)));
#ifdef SLAB
	vec3 sy = street(rp.xz);
#else
	vec3 sy = street(wp.xz);
#endif
	if (sy.x > 0.) c = mix(c, mix(vec3(.44, .385, .34), vec3(.62, .56, .49), sy.z) * mix(1., .52, sy.y) * mix(.93, 1.06, band(n1, .5, .1)), sy.x * step(.8, bare_n.y));
	// lanes: bare earth in the grass, flat stones in the snow, hard pale ground in the sand
#ifdef SLAB
	float ln = lane(rp.xz);
#else
	float ln = lane(wp.xz);
#endif
	if (ln > .02) {
		float lw = band(ln + (n2 - .5) * .55 + (n3 - .5) * .22, .40, .07) * smoothstep(.62, .78, bare_n.y);
		float white = smoothstep(.50, .66, min(g.r, min(g.g, g.b)));
		vec3 dirt = mix(vec3(.50, .345, .20), g.rgb * vec3(.70, .60, .52), max(dune, mes)) * mix(.86, 1.08, band(n1 * .5 + n2 * .5, .5, .05)) * (1. - gd.a * .10);
		vec2 cq = wp.xz * 1.15;      // stones: whichever middle is nearest, and how near the next one is
		vec2 ci = floor(cq);
		float d1 = 9., d2 = 9., id = 0.;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 k = ci + vec2(float(x), float(y));
			vec2 o = k + .5 + (vec2(h21(k), h21(k + 17.)) - .5) * .62 - cq;
			float dq = dot(o, o);
			if (dq < d1) { d2 = d1; d1 = dq; id = h21(k + 5.); } else d2 = min(d2, dq);
		}
		float gap = (1. - smoothstep(.05, .13, sqrt(d2) - sqrt(d1))) * (1. - far);
		vec3 slabs = mix(vec3(.27, .27, .33), vec3(.43, .41, .45), mix(id, .5, far)) * (.88 + s1.x * .24);
		float drift = max(gap, band(n2 * .7 + n3 * .3 + (.55 - ln) * .35, .60, .04));      // snow lies between them and creeps over
		vec3 path_ = mix(dirt, mix(slabs, vec3(.66, .72, .84), drift), white);
		c = mix(c, path_, lw);
	}
	float r1 = s1.x;	// dug earth
	float dn = p.b + (n2 - .5) * .45 * step(.02, p.b);
	// layers that wander, only where a layer is thicker than a pixel, over the same chiselled faces as the rock
	float ds = fract(wp.y * .21 + n1 * 1.3 + n2 * .35);
	float thin = 1. - smoothstep(.10, .45, fwidth(wp.y));
	vec3 soil = mix(vec3(.27, .14, .078), mix(vec3(.21, .10, .058), vec3(.35, .185, .10), band(ds, .5, .10)), thin) * (.72 + s1.x * .56) * (1. - s1.y * .25);
	soil = mix(soil, cliff * .55, band(s1.x + (n3 - .5) * .5, .74, .04) * .45);
	// on a wall there is no soil, only rock torn open: warm, ribbed downwards, with ledges where a bed was harder
	vec3 an = abs(n);
	float along = an.x > an.z ? wp.z : wp.x;
	float rib = texture(noise_tex, vec2(along * .045, wp.y * .006 + .3)).r;
	float rib2 = texture(noise_tex, vec2(along * .16 + 4., wp.y * .018)).r;
	vec3 torn = mix(vec3(.50, .33, .22), cliff * 1.05 + vec3(.06, .03, .0), .45);
	torn *= mix(.52, 1.12, band(rib * .6 + rib2 * .4 + (s1.x - .5) * .22, .5, .05));
	torn *= mix(1., .80, band(rib2 + (n3 - .5) * .3, .58, .03)) * (.74 + s1.x * .5) * (1. - s1.y * .3);
	torn *= mix(.93, 1.07, band(fract(wp.y * .055 + n1 * .8), .5, .04));
	soil = mix(torn, soil, band(abs(n.y) + (s1.x - .5) * .2, .70, .05));
	c = mix(c, soil, band(dn, .42, .05));
#ifdef CAVE
	if (den.a > 0.) {
		float lu = dot(c, vec3(.4, .4, .2)) * 5.;
		vec3 dc = den.rgb * clamp(mix(.62, 1.12, smoothstep(.55, 1.35, lu)), .5, 1.2) * mix(.88, 1.08, band(n1, .5, .08));
		if (den.a > .75) {
			vec2 q = abs(bare_n.y) > .62 ? wp.xz * .42 : vec2(along * .40, wp.y * .78);
			q.x += abs(bare_n.y) > .62 ? 0. : floor(q.y) * .5;
			vec2 fr = abs(fract(q) - .5);
			float id = texture(noise_tex, floor(q) * .137 + .21).r;
			float px = fwidth(q.x) + fwidth(q.y);
			dc = den.rgb * mix(.74, 1.16, smoothstep(.3, .7, id)) * (.86 + s1.x * .26);
			dc *= mix(.42, 1., smoothstep(0., .02 + px * .6, .5 - max(fr.x, fr.y) - .018));
		}
		c = mix(c, dc, .92 * smoothstep(.30, .62, hewn));
	}
#endif
	// shoreline
	float wet = 1. - band(wp.y + n2 * .35, .55, .05);
	c = mix(c, mix(vec3(.80, .62, .36), c, mix(.85, .35, smoothstep(.12, .30, g.g))), wet * steep * (1. - band(p.b, .4, .05)));
	c *= mix(1., .62, 1. - smoothstep(-1.2, .12, wp.y));
	// blight
	float bl = band(p.a + (n2 - .5) * .5 * step(.02, p.a), .42, .04);
	// (withered ground first, then the violet of it, in wide soft pools)
	vec3 sick = mix(vec3(dot(c, vec3(.33))) * vec3(.62, .50, .60), vec3(.115, .070, .150), .62) * mix(.86, 1.12, smoothstep(.35, .65, n1));
	sick += vec3(.075, .012, .085) * smoothstep(.52, .70, n2) * .7;
	c = mix(c, sick, bl);
	// volcanic ground: dark basalt with molten veins that breathe
	float vol = (1. - smoothstep(.07, .12, max(cliff.r, max(cliff.g, cliff.b)))) * (1. - band(p.g, .3, .1));
	float vn = abs(mix(texture(noise_tex, wp.xz * .021 + .31).r, r1, 1. - steep) - .5) + abs(n2 - .5) * .10 + (1. - smoothstep(.50, .62, texture(noise_tex, wp.xz * .0047 + .2).r)) * .06;
	float hotv = vol * (1. - smoothstep(.009, .012, vn));
	float warm = vol * (1. - smoothstep(.019, .024, vn));
	c = mix(c, c * mix(.62, 1.05, band(n2, .5, .03)), vol);
	c = mix(c, vec3(.42, .05, .02), warm);
	// scorch
	float sc = p.r + (n2 - .5) * .6 * step(.02, p.r);
	c = mix(c, c * .28 + vec3(.02, .012, .015), band(sc, .30, .06) * .75);
	c = mix(c, vec3(.025, .018, .024), band(sc, .60, .05));
	// snow keeps some blue in it, with wind-drawn drifts, so it never burns out to paper white
	float sn = smoothstep(.62, .78, min(c.r, min(c.g, c.b)));
	c = mix(c, c * mix(vec3(.47, .58, .80), vec3(.60, .69, .84), band(n1 + (n2 - .5) * .25, .48, .05)), sn);
#ifndef CAVE
	// rain: darker, and in the hollows of it a bit of sky
	if (weather.y > .01) {
		float wk = weather.y * (1. - sn) * (1. - vol * .5);
		c *= mix(1., mix(.70, .60, steep), wk);
		float pud = wk * band(n1 * .55 + n2 * .45, .625, .015) * smoothstep(.985, .997, bare_n.y) * (1. - smoothstep(60., 140., dist));
		float rip = texture(noise_tex, wp.xz * .9 + fx_time * vec2(.35, .27)).r;
		c = mix(c, haze.rgb * mix(.42, .66, band(rip, .56, .04)), pud * .75);
	}
#endif
	// frost
	float fr = p.g + (n2 - .5) * .55 * step(.02, p.g);
	float sp = band(n3, .60, .02);
	c = mix(c, mix(vec3(.38, .60, .84), vec3(.66, .80, .93), max(sp, band(fr, .75, .05))), band(fr, .36, .04));
#ifdef SLAB
	n = normalize(mat3(MODEL_MATRIX) * n);
#else
	float hot = 0.;
	int many = IN_SHADOW_PASS || distance(wp, unmade.xyz) < unmade.w ? 0 : seams;
	for (int i = 0; i < many; i++) {
		vec3 sd = wp - seam_a[i].xyz;
		vec3 pn = seam_n[i].xyz;
		if (abs(dot(sd, pn)) > seam_n[i].w * length(sd) * 1.1 + seam_k[i] + .8 + dist * .004) continue;
		vec4 sq = seam_d[i];
		float ahead = dot(sd, seam_c[i].xyz) - sq.w;
		if (ahead < 0. || distance(wp.xz, sq.xy) > sq.z) continue;
		float su;
		float gap = slit(i, wp, su);
		if (abs(gap) > .5 + dist * .0036) continue;   // nothing of it reaches any further
		float s_;
		pn = normalize(vec3(slit(i, wp + vec3(.6, 0., 0.), s_), slit(i, wp + vec3(0., .6, 0.), s_), slit(i, wp + vec3(0., 0., .6), s_)) - gap);   // with every bend in it
		float lean = length(cross(pn, bare_n));
		if (abs(su) > 1. || lean < .12) continue;   // along the cut there is no line to see
		float wide = (.06 + dist * .0024) * smoothstep(0., .05, 1. - abs(su)) * smoothstep(0., 9., ahead) * smoothstep(.12, .24, lean);
		float rim = (abs(gap) - wide) / lean;
		if (rim < 0.) {   // a gap with two walls, as deep as the blade went. You look in, and where it comes out again you look through
			vec3 rd = normalize(wp - cam_pos);
			float su2;
			float go = (slit(i, wp + rd * 1.5, su2) - gap) / 1.5;
			float deep = abs(go) < .0004 ? 400. : min((wide * sign(go) - gap) / go, 400.);
			bool in_ = false;   // what is drawn lies a little before or behind the real land: first into it, only then out of it
			for (int k = 1; k <= 14; k++) {
				vec3 q = wp + rd * deep * pow(float(k) / 14., 1.8);
				float under = land(q.xz) - q.y;
				if (under > .4) in_ = true;
				else if (in_ && under < -.3) {
					slit(i, q, su2);
					if (abs(su2) < 1.) discard;
					break;
				}
			}
			c = torn * mix(.05, .62, exp(-deep * .30));
			n = -sign(go) * pn;
		} else {
			c *= mix(1., .45, 1. - smoothstep(0., .05 + dist * .0012, rim));
			c = mix(c, c * 1.4 + .03, (1. - smoothstep(.0, .10 + dist * .0012, abs(rim - .12 - dist * .0016))) * step(gap, 0.) * .5);   // the lower lip catches the light
		}
		hot = max(hot, seam_a[i].w * (1. - smoothstep(0., .25 + dist * .002, max(rim, 0.))));
	}
#endif
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	vec3 amb = mix(vec3(.40, .43, .66), vec3(.22, .25, .52), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	EMISSION = c * amb * (.85 + .25 * n.y);
	// thin threads that creep and breathe, like something growing under the skin of the ground
	float th = abs(texture(noise_tex, wp.xz * .045 + vec2(.17, .43)).r - .5) + abs(n2 - .5) * .12;
	EMISSION += vec3(.62, .10, .72) * bl * (1. - smoothstep(.008, .020, th)) * (.65 + .35 * sin(fx_time * 1.4 + n1 * 22.));
	EMISSION += (vec3(.55, .07, .02) * (warm - hotv) + vec3(1.25, .50, .09) * hotv) * (.85 + .3 * sin(fx_time * 1.3 + n1 * 30.));
#ifdef SLAB
	EMISSION += vec3(1.5, 1.9, 2.9) * glow * (1. - smoothstep(.0, .25 + dist * .006, hp));
#endif
#ifndef SLAB
	EMISSION += vec3(1.5, 1.9, 2.9) * hot;
#endif
	ROUGHNESS = 1.;
}
