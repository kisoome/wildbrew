shader_type sky;
global uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform float fx_time;
global uniform vec4 mood;
global uniform vec3 sun_vec;
global uniform float night;
global uniform vec4 weather;
global uniform vec4 haze;
uniform float space = 0.;      // how much of the air you have left behind
uniform float disc = 1.;       // the moon is drawn here, or it is a real ball
uniform vec4 moon_d = vec4(-.3951, .6209, -.6773, 12.5);      // where it is from here, and how far away, counted in its own radius
uniform vec3 sun_s = vec3(0., 1., 0.);       // where the sun is once the air is gone
uniform mat3 star_b = mat3(1.);
uniform mat3 moon_b = mat3(1.);
uniform vec2 moon_q = vec2(2560., -3584.);
uniform vec4 spark[6];
uniform sampler2D face : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float eclipse = 0.;
uniform float clear = 0.;
uniform float doom = 0.;       // the moon is coming down
uniform float moon_gone = 0.;
uniform vec3 punch = vec3(0., 1., 0.);   // where something went through the clouds
uniform float punch_r = 0.;              // how far it has pushed them aside, as an angle
uniform vec2 ring = vec2(0.);            // the wave that runs ahead of them: how far out, how strong
float fb(vec2 p) {
	return textureLod(noise_tex, p, 0.).r * .50 + textureLod(noise_tex, p * 2.3 + 3.1, 0.).r * .26 + textureLod(noise_tex, p * 5.1 + 1.7, 0.).r * .15 + textureLod(noise_tex, p * 12.7 + 4.3, 0.).r * .09;
}
// stars all round, with no up or down to them
vec3 deep(vec3 d) {
	vec3 a = abs(d);
	vec3 c = vec3(.004, .005, .014);
	vec2 uv; float f;
	if (a.x > a.y && a.x > a.z) { uv = d.yz / a.x; f = d.x > 0. ? 0. : 1.; }
	else if (a.y > a.z) { uv = d.xz / a.y; f = d.y > 0. ? 2. : 3.; }
	else { uv = d.xy / a.z; f = d.z > 0. ? 4. : 5.; }
	float mw = d.x * .62 + d.y * .25 - d.z * .74;
	float mn = fb(d.xy * .31 + d.zx * .27 + 5.);
	float riv = exp(-pow((mw + (mn - .5) * .5) * 3.2, 2.));
	c += mix(vec3(.10, .07, .30), vec3(.46, .36, .74), smoothstep(.40, .74, mn)) * riv * .42;
	for (int i = 0; i < 3; i++) {
		float s = i == 0 ? 17. : i == 1 ? 41. : 83.;
		vec2 p = (uv + f * 3.7) * s;
		vec2 id = floor(p);
		float r = fract(sin(dot(id, vec2(12.9898, 78.233) + float(i))) * 43758.5453);
		vec2 o = fract(p) - .5 - (vec2(fract(r * 91.), fract(r * 57.)) - .5) * .7;
		float big = i == 0 ? .055 : i == 1 ? .075 : .10;
		float l = length(o);
		float st = step(.80 - riv * .25, r) * smoothstep(big, big * .35, l + abs(o.x * o.y) * (i == 0 ? 6. : 0.));
		c += st * mix(vec3(1.25, 1.0, .78), vec3(.78, .95, 1.5), fract(r * 13.)) * (i == 0 ? 1.6 : i == 1 ? .95 : .5);
	}
	return c;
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
	vec3 lead = mix(mix(vec3(.46, .53, .61), vec3(.25, .30, .38), smoothstep(0., .5, y)), vec3(.055, .06, .13), night);
	c = mix(c, lead, gray * .86);
	// sun & moon
	float sd = dot(d, normalize(sun_vec));
	c += vec3(1., .75, .4) * pow(max(sd, 0.), 6.) * .28 * (1. - night) * (1. - gray * .8);
	c = mix(c, vec3(2.4, 2.1, 1.5), smoothstep(.9982, .9986, sd) * (1. - night) * (1. - smoothstep(.3, .8, max(gray, weather.z))));
	vec3 mdv = normalize(moon_d.xyz);
	float mf = max(moon_d.w, 1.05);
	float md = dot(d, mdv);
	vec3 moon_c = vec3(0.);
	float an = acos(min(md, 1.));
	float fan = length(fwidth(d));
	float moon_a = 0.;
	if (md > .5 && an < 1.3 / mf && disc > .5 && moon_gone < 1.) {      // the same ground that you can walk on, seen from here
		vec3 t = d - mdv * md;
		float si = sin(an) * mf;
		vec2 l = (transpose(moon_b) * (t / max(length(t), 1e-5))).xz * (asin(min(si, 1.)) - an) * 326.;
		vec2 g = moon_q + l;
		float lod_ = clamp(log2(fan * mf * 326. / 4.) - .3, 0., 6.);
		float f = textureLod(face, (g + .5) / 1024., lod_).r;
		moon_c = mix(vec3(.27, .29, .42), vec3(1.02, .98, .88), smoothstep(.06, .90, f));
		moon_a = 1. - smoothstep(.985 - fan * 8., 1., si);
		for (int i = 0; i < 6; i++) {
			if (spark[i].w <= 0.) continue;
			vec2 sd_ = mod(g - spark[i].xy + 512., 1024.) - 512.;
			float q = length(sd_) / (spark[i].z * 1.3);
			moon_c += mix(vec3(1.3, .42, .10), vec3(1.6, 1.35, 1.), smoothstep(1., .2, q)) * exp(-q * q * 1.4) * spark[i].w;
		}
		moon_a *= (1. - moon_gone) * (1. - smoothstep(.3, .9, gray));
	}
	float over = max(space, smoothstep(-.035, .005, d.y));      // it goes under
	moon_a *= over;
	c = mix(c, moon_c, moon_a * night);
	c += moon_c * vec3(.40, .42, .44) * moon_a * (1. - night) * (1. - dusk * .3);
	c += vec3(.25, .3, .6) * pow(max(md, 0.), 18.) * night * .5 * (1. - moon_gone) * smoothstep(-.22, .05, mdv.y);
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
		float cover = mix(.60, .36, mood.a) + clear * .5 - packed * .12 - gray * .10 * (1. - clear);
		float n = fb(p);
		float shape = smoothstep(cover, cover + .014, n);
		float lit = fb(p + normalize(sun_vec.xz + .001) * .012);
		float body = smoothstep(-.01, .05, n - lit + .012);
		float core = smoothstep(cover + .05, cover + .16, n);
		vec3 lc = mix(vec3(1.05, 1.02, 1.0), vec3(.30, .32, .58), night);
		vec3 sc = mix(vec3(.72, .74, .92), vec3(.10, .11, .30), night);
		lc = mix(lc, vec3(1.25, .82, .62), dusk * .7 * (1. - night));
		sc = mix(sc, vec3(.70, .38, .55), dusk * .6 * (1. - night));
		lc = mix(lc, mix(vec3(.50, .55, .62), vec3(.09, .10, .18), night), gray * .92);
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
	if (space > 0.) {
		float k = smoothstep(0., 1., space * 1.7 - (1. - y) * .7);
		vec3 e = star_b * EYEDIR;
		vec3 o = deep(e);
		vec3 sv = normalize(sun_s);
		float s = dot(EYEDIR, sv);
		float sa = acos(min(s, 1.));
		if (sa < 1.2) {      // nothing in between to soften it: white, with a fringe of fire round it
			vec3 sx = normalize(cross(sv, vec3(.31, .87, .38)));
			vec2 sw_ = vec2(dot(EYEDIR, sx), dot(EYEDIR, cross(sv, sx)));
			vec2 so = sw_ / max(length(sw_), 1e-5);
			float fr = textureLod(noise_tex, so * .11 + fx_time * .003, 1.).r * .6 + textureLod(noise_tex, so * .27 - fx_time * .004, 1.).r * .4;
			o += vec3(1.5, 1.25, .85) * exp(-max(sa - .048, 0.) * mix(38., 15., smoothstep(.35, .68, fr))) * 1.1;
			o += vec3(.95, .72, .42) * exp(-sa * 5.5) * .34;
		}
		o = mix(o, vec3(3.4, 3.2, 2.8), smoothstep(.99880, .99896, s));
		o = mix(o, moon_c * .80, moon_a);
		c = mix(c, o, k);
	}
	c = mix(c, haze.rgb, (1. - space) * max(weather.z * mix(1., .62, smoothstep(.1, .8, y)), gray * .35 * (1. - smoothstep(0., .16, y))));
	c += (1. - space) * vec3(.50, .56, .85) * weather.w * (.35 + .65 * smoothstep(.3, .7, fb(d.xz / (y + .4) * .2 + 2.))) * .9;
	// spells stain the whole sky. Where there is no air there is nothing to stain
	float sw = textureLod(noise_tex, d.xz / (abs(d.y) + .25) * .12 + fx_time * .006, 0.).r;
	vec3 mc = mood.rgb * (.45 + .75 * smoothstep(.35, .7, sw)) * mix(1.25, .55, smoothstep(0., .8, y));
	c = mix(c, mc, mood.a * .88 * (1. - space));
	if (doom > 0.) {      // blood red, drawn out in long wisps
		vec2 az = vec2(atan(d.z, d.x) / 6.2831853, d.y);
		float w1 = textureLod(noise_tex, vec2(az.x * 1. + fx_time * .002, az.y * .40), 2.).r;
		float w2 = textureLod(noise_tex, vec2(az.x * 1. - fx_time * .003, az.y * 2.6 + (w1 - .5) * .55), 1.).r;
		float w3 = textureLod(noise_tex, vec2(az.x * 2. - fx_time * .006, az.y * 6.5 + (w1 - .5) * 1.1), 1.).r;
		vec3 r = mix(vec3(.50, .035, .035), vec3(.055, .006, .022), smoothstep(.02, .75, y + (w1 - .5) * .30));
		r = mix(r, vec3(.13, .008, .026), smoothstep(.58, .36, w2) * .75);
		r += mix(vec3(.60, .17, .03), vec3(.34, .015, .09), smoothstep(.02, .42, y)) * smoothstep(.48, .78, w2 * .5 + w3 * .5) * (1. - .7 * smoothstep(.3, 1., y));
		r = mix(r, vec3(.075, .008, .026), smoothstep(.66, .95, y));      // (straight up all the wisps would meet in a point)
		c = mix(c, r, doom * .97 * (1. - space));
	}
	COLOR = c;
}