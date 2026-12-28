varying vec3 wp;
varying float hewn;      // cut by a spell, whatever the paint says
#ifdef CAVE
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	hewn = COLOR.r;
}
#else
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	w.y = land(w.xz) + VERTEX.y; // skirts carry a negative Y
	wp = w;
	hewn = 0.;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
	NORMAL = land_n(w.xz, 1.);
}
#endif
void fragment() {
#ifdef CAVE
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz);
#else
	if (texelFetch(holes, ivec2((wp.xz + WS * .5) / 16.), 0).r > .5) discard;   // drawn by caves.gd instead
	vec3 n = land_n(wp.xz, .8);
#endif
	vec2 u = wuv(wp.xz);
	vec4 g = texture(cmap, u);
	vec4 p = texture(pmap, u);
	p.b = max(p.b * (1. - .9 * step(.02, hewn) * step(hewn, .5)), smoothstep(.25, .6, hewn));
	vec3 cliff = texture(kmap, u).rgb;
	float n1 = texture(noise_tex, wp.xz * .013).r;
	float n2 = texture(noise_tex, wp.xz * .09).r;
	float n3 = texture(noise_tex, wp.xz * .33 + wp.y * .1).r;
	float dist = length(wp - cam_pos);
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
	// frost
	float fr = p.g + (n2 - .5) * .55 * step(.02, p.g);
	float sp = band(n3, .60, .02);
	c = mix(c, mix(vec3(.38, .60, .84), vec3(.66, .80, .93), max(sp, band(fr, .75, .05))), band(fr, .36, .04));
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	vec3 amb = mix(vec3(.40, .43, .66), vec3(.22, .25, .52), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	EMISSION = c * amb * (.85 + .25 * n.y);
	// thin threads that creep and breathe, like something growing under the skin of the ground
	float th = abs(texture(noise_tex, wp.xz * .045 + vec2(.17, .43)).r - .5) + abs(n2 - .5) * .12;
	EMISSION += vec3(.62, .10, .72) * bl * (1. - smoothstep(.008, .020, th)) * (.65 + .35 * sin(fx_time * 1.4 + n1 * 22.));
	EMISSION += (vec3(.55, .07, .02) * (warm - hotv) + vec3(1.25, .50, .09) * hotv) * (.85 + .3 * sin(fx_time * 1.3 + n1 * 30.));
	ROUGHNESS = 1.;
}
