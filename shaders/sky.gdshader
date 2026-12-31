shader_type sky;
global uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform float fx_time;
global uniform vec4 mood;
global uniform vec3 sun_vec;
global uniform float night;
global uniform vec4 weather;
global uniform vec4 haze;
uniform float eclipse = 0.;
uniform float clear = 0.;
uniform float moon_gone = 0.;
uniform vec3 punch = vec3(0., 1., 0.);   // where something went through the clouds
uniform float punch_r = 0.;              // how far it has pushed them aside, as an angle
uniform vec2 ring = vec2(0.);            // the wave that runs ahead of them: how far out, how strong
float fb(vec2 p) {
	return textureLod(noise_tex, p, 0.).r * .50 + textureLod(noise_tex, p * 2.3 + 3.1, 0.).r * .26 + textureLod(noise_tex, p * 5.1 + 1.7, 0.).r * .15 + textureLod(noise_tex, p * 12.7 + 4.3, 0.).r * .09;
}
void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.);
	float dusk = smoothstep(.45, .05, abs(sun_vec.y)) ;
	vec3 zen = mix(vec3(.07, .30, .78), vec3(.018, .022, .10), night);
	vec3 mid = mix(vec3(.28, .62, .95), vec3(.05, .06, .22), night);
	vec3 hor = mix(vec3(.82, .90, .95), vec3(.13, .12, .34), night);
	mid = mix(mid, vec3(.80, .42, .55), dusk * .55);
	hor = mix(hor, vec3(1.15, .52, .25), dusk * .75);
	vec3 c = mix(hor, mid, smoothstep(.0, .22, y));
	c = mix(c, zen, smoothstep(.18, .85, y));
	float gray = weather.x;
	vec3 lead = mix(mix(vec3(.50, .57, .65), vec3(.30, .35, .43), smoothstep(0., .5, y)), vec3(.055, .06, .13), night);
	c = mix(c, lead, gray * .86);
	// sun & moon
	float sd = dot(d, normalize(sun_vec));
	c += vec3(1., .75, .4) * pow(max(sd, 0.), 6.) * .28 * (1. - night) * (1. - gray * .8);
	c = mix(c, vec3(2.4, 2.1, 1.5), smoothstep(.9982, .9986, sd) * (1. - night) * (1. - smoothstep(.3, .8, max(gray, weather.z))));
	vec3 mdv = normalize(vec3(-.35, .55, -.6));
	float md = dot(d, mdv);
	float crater = step(.55, textureLod(noise_tex, d.xy * 3., 0.).r);
	c = mix(c, vec3(1.25, 1.2, 1.05) * (1. - crater * .12), smoothstep(.9966, .9972, md) * night * (1. - moon_gone) * (1. - smoothstep(.3, .9, gray)));
	c += vec3(.25, .3, .6) * pow(max(md, 0.), 18.) * night * .5 * (1. - moon_gone);
	// stars
	vec2 sp = d.xz / (d.y + .35) * 26.;
	vec2 id = floor(sp);
	float r = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 o = fract(sp) - .5 - (vec2(fract(r * 91.), fract(r * 57.)) - .5) * .6;
	float star = step(.86, r) * smoothstep(.09, .02, abs(o.x) * abs(o.y) * 22. + length(o) * .5) * (.6 + .4 * sin(TIME * 2. + r * 90.));
	float seen = 1. - smoothstep(.1, .7, gray);
	c += star * night * seen * vec3(1.2, 1.2, 1.5) * smoothstep(.02, .2, d.y);
	// a river of stars, seen properly only when the clouds are gone
	float mw = d.x * .62 + d.y * .25 - d.z * .74;
	float mn = fb(d.xz / (d.y + .6) * .35 + 5.);
	float riv = exp(-pow((mw + (mn - .5) * .5) * 3.6, 2.)) * smoothstep(.0, .25, d.y) * night * (.30 + .9 * clear) * seen;
	c += mix(vec3(.16, .10, .42), vec3(.55, .42, .85), smoothstep(.4, .72, mn)) * riv * .75;
	for (int i = 0; i < 2; i++) {
		vec2 q = d.xz / (d.y + .35) * (54. + float(i) * 47.);
		vec2 qi = floor(q);
		float qr = fract(sin(dot(qi, vec2(41.37, 17.93 + float(i)))) * 24634.63);
		vec2 qo = fract(q) - .5 - (vec2(fract(qr * 71.), fract(qr * 37.)) - .5) * .7;
		c += step(.90 - riv * .35 - clear * .10, qr) * smoothstep(.10, .03, length(qo)) * night * seen * (.35 + .65 * clear + riv) * mix(vec3(1.1, .95, .8), vec3(.8, .95, 1.4), fract(qr * 13.)) * smoothstep(.02, .2, d.y);
	}
	// aurora
	float au = textureLod(noise_tex, vec2(d.x / (d.y + .4) * .12 + fx_time * .004, fx_time * .006), 0.).r;
	float cur = smoothstep(.06, .0, abs(d.z / (d.y + .4) * .25 + au - .6)) ;
	c += mix(vec3(.1, .9, .6), vec3(.6, .2, .9), smoothstep(.3, .9, d.y)) * cur * night * seen * .35 * smoothstep(.15, .4, d.y);
	// painterly cumulus: hard edges, two tones, fluffy rims
	float ca = acos(clamp(dot(d, punch), -1., 1.));
	vec3 around = normalize(d - punch * dot(d, punch) + 1e-5);
	float pr = punch_r * (1. + (textureLod(noise_tex, around.xy * .13 + around.zz * .09, 3.).r - .5) * .55);     // no blast is perfectly round
	if (d.y > -.02 && ca > pr) {
		vec3 e = d;
		if (pr > .001) {      // what was here has moved outward: nothing is lost, it only makes room
			float was = sqrt(ca * ca - pr * pr);
			e = punch * cos(was) + around * sin(was);
			e.y = max(e.y, 0.);
		}
		vec2 p = e.xz / (e.y + .22) * .12;
		p += fx_time * vec2(.0011, .0005);
		float packed = smoothstep(.02, .3, punch_r) * exp(-pow((ca - pr) / (.05 + punch_r * .22), 2.));     // they pile up round the hole
		float cover = mix(.60, .36, mood.a) + clear * .5 - packed * .12 - gray * .30 * (1. - clear);
		float n = fb(p);
		float shape = smoothstep(cover, cover + .014, n);
		float lit = fb(p + normalize(sun_vec.xz + .001) * .012);
		float body = smoothstep(-.01, .05, n - lit + .012);
		float core = smoothstep(cover + .05, cover + .16, n);
		vec3 lc = mix(vec3(1.05, 1.02, 1.0), vec3(.30, .32, .58), night);
		vec3 sc = mix(vec3(.72, .74, .92), vec3(.10, .11, .30), night);
		lc = mix(lc, vec3(1.25, .82, .62), dusk * .7 * (1. - night));
		sc = mix(sc, vec3(.70, .38, .55), dusk * .6 * (1. - night));
		lc = mix(lc, mix(vec3(.60, .65, .72), vec3(.10, .11, .20), night), gray * .85);
		sc = mix(sc, mix(vec3(.34, .39, .47), vec3(.045, .05, .11), night), gray * .85);
		vec3 cc = mix(lc, sc, core * .75 * (1. - body * .5));
		c = mix(c, cc, shape * smoothstep(.0, .14, d.y) * .96);
	}
	if (ring.y > .001) {
		float rn = textureLod(noise_tex, d.xz * 1.3 + d.y * .7, 0.).r;
		float x = (ca - ring.x) / (.022 + ring.x * .05);
		float front = exp(-x * x) + .45 * smoothstep(-5., 0., x) * step(x, 0.);
		c += mix(vec3(.55, .70, 1.1), vec3(1.2, 1.05, .85), front) * front * ring.y * smoothstep(.15, .5, rn + .15) * smoothstep(-.02, .12, d.y);
	}
	c = mix(c, haze.rgb, max(weather.z * mix(1., .62, smoothstep(.1, .8, y)), gray * .35 * (1. - smoothstep(0., .16, y))));
	c += vec3(.50, .56, .85) * weather.w * (.35 + .65 * smoothstep(.3, .7, fb(d.xz / (y + .4) * .2 + 2.))) * .9;
	// spells stain the whole sky
	float sw = textureLod(noise_tex, d.xz / (abs(d.y) + .25) * .12 + fx_time * .006, 0.).r;
	vec3 mc = mood.rgb * (.45 + .75 * smoothstep(.35, .7, sw)) * mix(1.25, .55, smoothstep(0., .8, y));
	c = mix(c, mc, mood.a * .88);
	COLOR = c;
}