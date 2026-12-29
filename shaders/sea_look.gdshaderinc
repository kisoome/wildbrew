uniform vec4 deep : source_color = vec4(.07, .30, .62, 1.);
uniform vec4 shallow : source_color = vec4(.22, .74, .80, 1.);
void fragment() {
#ifdef POOL
	float out_w = 0.;
	if (bare > .02) discard;
	if (step_ > 1.5 && max(abs(wp.x - pool_at.x), abs(wp.z - pool_at.z)) < 86.) discard;
	vec4 fl = texture(flowmap, wuv(wp.xz));
	float d = wp.y - texture(bedmap, wuv(wp.xz)).r;
	wet_(wp, fl, d);
	if (fl.a < .015 || d < -.4 || d > fl.a + .3 + .1 * step_ + length(fl.xy) * .5 * smoothstep(.4, 1.6, fl.a)) discard;   // a triangle hung between a trickle on a wall and the lake below it
	d = max(d, fl.a * .7);
	float rush = clamp(fl.b, 0., 1.);
#else
	float out_w = step(1020., max(abs(wp.x), abs(wp.z)));
	if (out_w < .5) {
		if (max(abs(wp.x - pool_at.x), abs(wp.z - pool_at.z)) < 232.) discard;
		if (texture(flowmap, wuv(wp.xz)).a < .03) discard;
	}
	float d = mix(-land(wp.xz), 8., out_w);
#endif
	vec2 q = wp.xz;
	float n1 = texture(noise_tex, q * .05 + fx_time * vec2(.012, .018)).r;
	float n2 = texture(noise_tex, q * .07 - fx_time * vec2(.016, .009) + n1 * .12).r;
	float caust = 1. - band(abs(n1 - n2), .035, .012);
	float dd = d + (n1 - .5) * .7;
	vec3 c = mix(shallow.rgb, mix(shallow.rgb, deep.rgb, .5), band(dd, 1.1, .1));
	c = mix(c, deep.rgb, band(dd, 3.0, .2));
	float foam = 1. - band(d + (n2 - .5) * .35 + sin(fx_time * 1.2 + n1 * 9.) * .07, .22, .03);
	float ring = band(sin(d * 9. - fx_time * 1.6 + n1 * 5.), .86, .05) * (1. - smoothstep(.3, 1.5, d));
	float fr = 1. - max(dot(NORMAL, VIEW), 0.);
	c = mix(c, vec3(.62, .85, 1.), pow(fr, 3.) * .55 * (1. - night * .6));
	c += caust * .16;
#ifdef POOL
	float puddle = smoothstep(.1, .3, abs(wp.y));     // away from river and sea only the very rim is white
	foam = mix(foam, (1. - band(fl.a + (n2 - .5) * .05, .045, .015)) * .7, puddle);
	ring *= 1. - puddle;
	// broken water: patches of foam that ride the current. Two copies take turns, so nothing ever stretches
	float p0 = fract(fx_time * .7), p1 = fract(fx_time * .7 + .5);
	vec2 ride = clamp(fl.xy, vec2(-7.), vec2(7.)) * .9;
	float w0 = texture(noise_tex, (wp.xz - ride * p0) * .085).r * .7 + texture(noise_tex, (wp.xz - ride * p0) * .31).r * .3;
	float w1 = texture(noise_tex, (wp.xz - ride * p1) * .085 + .37).r * .7 + texture(noise_tex, (wp.xz - ride * p1) * .31 + .37).r * .3;
	float white = mix(w0, w1, abs(p0 * 2. - 1.));
	foam = max(foam * smoothstep(3., .5, length(fl.xy)) * .9, band(white + rush * .22, .72, .02) * step(.03, rush));
	c = mix(c, vec3(.55, .88, .95), band(white + rush * .26, .62, .02) * step(.03, rush) * .5);
#endif
	c = mix(c, vec3(.96, 1., 1.), max(foam, ring * .7));
	float ice = band(texture(pmap, wuv(q)).g * (1. - out_w) + (n2 - .5) * .3, .40, .03);
	float crack = 1. - band(abs(texture(noise_tex, q * .06).r - .5), .012, .006);
	vec3 icec = mix(vec3(.58, .83, .97), vec3(.90, .98, 1.), max(crack, band(texture(noise_tex, q * .03).r, .55, .05)));
	c = mix(c, icec, ice);
	vec3 sd = normalize((VIEW_MATRIX * vec4(sun_vec, 0.)).xyz);
	vec3 wn = normalize(vec3((n1 - .5) * .7, 1., (n2 - .5) * .7));
	float gl = band(pow(max(dot(reflect(-VIEW, normalize((VIEW_MATRIX * vec4(wn, 0.)).xyz)), sd), 0.), 60.), .5, .1);
	ALBEDO = c * .55;
	vec3 amb = mix(vec3(.55), vec3(.15, .2, .42), night);
	amb = mix(amb, mood.rgb + .08, mood.a * .6);
	EMISSION = c * amb + gl * vec3(1.6, 1.4, 1.) * (1. - night * .7) * (1. - ice);
}
