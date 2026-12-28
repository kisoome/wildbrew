// what lava looks like: glowing where it is deep or in a hurry, a dark skin of plates where it is not, and a bright rim
vec2 h22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// plates of skin: x how far to the nearest seam, y which plate
vec2 plates(vec2 p) {
	vec2 b = floor(p), f = p - b, r1 = vec2(0.);
	float a = 9., e = 9., id = 0.;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j)), h = h22(b + g), r = g + .15 + h * .7 - f;
		float q = dot(r, r);
		if (q < a) { e = a; a = q; id = h.x; } else if (q < e) e = q;
	}
	return vec2(sqrt(e) - sqrt(a), id);
}
vec3 lava(vec3 p, vec2 v, float deep, vec3 n, vec3 look, float far) {
	float speed = length(v);
	vec2 drift = vec2(.05, .03) * fx_time;
	// it carries its skin along. Two copies take turns, so nothing ever stretches
	float a = fract(fx_time * .22), b = fract(fx_time * .22 + .5);
	vec2 ride = clamp(v, vec2(-3.), vec2(3.)) * 4.5;
	vec2 qa = p.xz - ride * (a - .5) - drift, qb = p.xz - ride * (b - .5) - drift;
	float w = abs(a * 2. - 1.);
	float big = mix(texture(noise_tex, qa * .016).r, texture(noise_tex, qb * .016).r, w);
	float fine = mix(texture(noise_tex, qa * .055).r, texture(noise_tex, qb * .055).r, w);
	vec2 pl = w < .5 ? plates(qa * .30 + (texture(noise_tex, qa * .06).rg - .5) * 1.2) : plates(qb * .30 + (texture(noise_tex, qb * .06).rg - .5) * 1.2);
	pl.x *= abs(w - .5) * 2. * step(.4, speed) + step(speed, .4);
	float heat = big * .70 + fine * .30 + smoothstep(.4, 4., speed) * .13 - (1. - smoothstep(.05, .55, deep)) * .08;
	vec3 white = vec3(1., .86, .42), gold = vec3(1., .52, .09), red = vec3(.88, .20, .035), skin = vec3(.17, .055, .055);
	vec3 c = mix(red, gold, band(heat, .52, .015));
	c = mix(c, white, band(heat, .665, .012));
	float crust = (1. - band(heat, .50, .012)) * band(pl.x, .15, .025);
	c = mix(c, skin * (.8 + pl.y * .7), crust);
	// the shape of it: slopes that face away are darker, the lip of a front glows
	float lit = band(dot(n, normalize(sun_vec + vec3(0., .9, 0.))), .70, .06);
	c *= mix(vec3(.72, .56, .55), vec3(1.), lit);
	float rim = 1. - band(deep + (fine - .5) * .08, .09, .02);
	c = mix(c, white, rim * .85);
	// slow bubbles
	vec2 cell = floor(p.xz / 3.4), h = h22(cell);
	float t = fract(fx_time * (.10 + h.x * .10) + h.y);
	float r = length(p.xz - (cell + .3 + h * .4) * 3.4), size = .75 * smoothstep(.0, .75, t);
	if (h.y > .45 && deep > .7 && speed < 1.5 && far < 90.) {
		if (t < .8) {
			c = mix(c, mix(red, gold, band(1. - r / max(size, .01), .35, .05)), step(r, size));
			c = mix(c, skin, band(size - abs(r - size) * 6., size * .72, .05) * step(.2, size));
		} else c = mix(c, white, (1. - band(abs(r - size - (t - .8) * 5.), .10, .03)) * (1. - (t - .8) * 5.));
	}
	return c * 1.18;
}
