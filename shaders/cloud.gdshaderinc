// Solid cartoon cumulus you can fly through. Edges fray, bellies are shaded, sun side is crisp.
uniform float gone = 0.0;
uniform float tile = 5200.;   // the same clouds again after so many metres,
uniform float roam = 1.;      // or, at 0, only where they are
uniform float dens = 1.;      // how many of them there are: INSTANCE_CUSTOM.x says who comes first
uniform float sky_t = 0.;     // each has its own time to gather and to thin out again: INSTANCE_CUSTOM.y says when
uniform float lumps = .26;
uniform float reach = 0.;     // further away than this it is only haze
instance uniform vec4 state = vec4(1., 0., 0., 0.);   // of a rain cloud: how much of it has formed, how heavy it is, lightning in it, soot
uniform float dim = 0.;       // full of rain
uniform float fray = 9.;      // so close by, it is only air
uniform vec4 paint = vec4(0.);
uniform float foot = -1e5;    // sand is darkest where it is thickest
uniform vec3 fair = vec3(0., 0., -1000.);   // somebody has blown a hole into the weather: where, how wide by now
uniform vec3 punch = vec3(0., 1., 0.);   // see sky.gdshader
uniform float punch_r = 0.;
uniform float misty = 0.;     // 1: a cloud one can be in. Close by its skin turns into what is inside
uniform vec2 dense = vec2(.016, .66);     // how much of it there is in a metre, and how much it ever hides
uniform vec3 mid = vec3(0., .3, 0.);     // the room it takes up
uniform vec3 half_ = vec3(.6);
global uniform vec4 in_cloud;  // how deep the eye is in one, and whether it is in one at all
varying flat float within;     // 1: this very one
varying flat vec3 eye;         // where the eye is, and what one looks at, if the cloud were a ball of 1
varying vec3 ball;
varying flat float gap_;       // how many metres it is to the whole of it
varying vec3 wn;
varying vec3 op;
varying vec3 wp;
varying float form;
varying float crown;
float rough(vec3 to) {     // no blast is perfectly round
	vec3 q = normalize(to - punch * dot(to, punch) + 1e-5);
	return 1. + (textureLod(noise_tex, q.xy * .13 + q.zz * .09, 3.).r - .5) * .55;
}
// a pattern that lies on it the same way whichever side one looks at
float on_it(vec3 p, vec3 b, vec2 off) {
	return texture(noise_tex, p.zy + off).r * b.x + texture(noise_tex, p.xz + off).r * b.y + texture(noise_tex, p.xy + off).r * b.z;
}
// what it is like in there: white that comes and goes as one moves through it. [colour, how thick]
vec4 mist(vec3 ro, vec3 rd, float dark) {
	dark = mix(dark, in_cloud.z, in_cloud.y);      // the same all round, whichever lump it is
	float n = 0.;
	for (int i = 0; i < 4; i++) {
		vec3 p = ro + rd * (6. + float(i * i) * 9.);
		n += textureLod(noise_tex, p.xz * vec2(.011, .013) + p.yy * vec2(.017, -.009) + fx_time * .004, 1.).r * .25;
	}
	n = smoothstep(.36, .64, n);
	float dusk = smoothstep(.45, .05, abs(sun_vec.y)) * (1. - night);
	vec3 c = mix(vec3(.85, .885, .94), mix(vec3(.14, .16, .30), vec3(.31, .33, .56), roam), night);      // (the white ones stay white under the moon)
	c = mix(c, vec3(.92, .68, .60), dusk * .6);
	c *= mix(1., .46, dark) * (1. + .09 * rd.y) * mix(.92, 1.06, n);
	c += vec3(.26, .18, .06) * pow(max(dot(rd, normalize(sun_vec)), 0.), 8.) * (1. - night) * (1. - dark);
	c = mix(c, vec3(.26, .22, .24) * mix(1., .4, night), state.w * .7);
	return vec4(c + vec3(.5, .55, .8) * weather.w, n);
}
void vertex() {
	float n = textureLod(noise_tex, VERTEX.xy * .16 + VERTEX.zz * .21 + fx_time * .006, 0.).r;
	VERTEX += NORMAL * (n - .45) * lumps;
	op = VERTEX;
	vec2 o = MODEL_MATRIX[3].xz;
	crown = INSTANCE_CUSTOM.z;
	form = smoothstep(INSTANCE_CUSTOM.x * .62, INSTANCE_CUSTOM.x * .62 + .38, state.x);
	vec3 along = round(vec3(cam_pos.x - o.x, 0., cam_pos.z - o.y) / tile) * tile * roam;      // the same clouds over every land
	if (roam > .5) {
		float life = fract(sky_t + INSTANCE_CUSTOM.y);
		form = smoothstep(0., .14, life) * smoothstep(1., .84, life) * smoothstep(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.x + .25, dens * 1.25);
		form *= smoothstep(tile * .498, tile * .40, max(abs(o.x + along.x - cam_pos.x), abs(o.y + along.z - cam_pos.z)));
	}
	form *= smoothstep(fair.z - 60., fair.z + 160., distance(o + along.xz, fair.xy));
	vec3 piled = vec3(mix(.80, 1., form), mix(.42, 1., form), mix(.80, 1., form));
	ball = (VERTEX - mid) / half_;
	VERTEX *= step(.004, form) * piled;      // it begins thin and flat, and piles up
	MODELVIEW_MATRIX[3] += VIEW_MATRIX * vec4(along, 0.);
	eye = ((inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD - along, 1.)).xyz / piled - mid) / half_;
	within = smoothstep(1.30, 1.0, length(eye));
	gap_ = length(mat3(MODEL_MATRIX) * (eye * half_ * piled)) * (1. - 1. / max(length(eye), 1.));
	mat3 mm = mat3(MODEL_MATRIX);
	wn = normalize(mm * (NORMAL / max(vec3(dot(mm[0], mm[0]), dot(mm[1], mm[1]), dot(mm[2], mm[2])), 1e-9)));      // (squashed ones too)
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz + along;
	vec3 to = wp - CAMERA_POSITION_WORLD;
	float far = length(to), r = punch_r * smoothstep(60., 220., far);
	if (r > .001) {      // it slides aside, round the hole
		to /= far;
		r *= rough(to);
		float a = acos(clamp(dot(to, punch), -1., 1.)), b = sqrt(a * a + r * r);
		wp = CAMERA_POSITION_WORLD + (punch * cos(b) + normalize(to - punch * dot(to, punch) + 1e-5) * sin(b)) * far;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp - along, 1.)).xyz;
	}
#ifdef INSIDE
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	if (within > .01) POSITION.z = POSITION.w * .99999;      // whoever is in it has it in front of everything; how much, the depth says
#endif
}
#ifdef INSIDE
// The far side of a cloud, seen from within or through a gap in the near side: never a wall, always the air between
void fragment() {
	vec3 rd = wp - CAMERA_POSITION_WORLD;
	float D = length(rd);
	rd /= D;
	float z = textureLod(depth_tex, SCREEN_UV, 0.).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., max(z, 1e-7), 1.);
	vec3 q = ball - eye;      // the air before it does not count
	float qa = dot(q, q), qb = dot(eye, q), qd = qb * qb - qa * (dot(eye, eye) - 1.32);
	float begin = qd > 0. ? clamp((-qb - sqrt(qd)) / qa, 0., 1.) : 1.;
	float t = max(min(D, length(v.xyz / v.w)) - D * begin, 0.);
#ifdef ONCE
	float big = mix(.85, 1.05, smoothstep(20., 110., gap_));
	qd = qb * qb - qa * (dot(eye, eye) - big);      // drawn but once wherever it is, so all of it counts: as thick as a ball would be
	t = qd > 0. ? max(min((-qb + sqrt(qd)) / qa * D, length(v.xyz / v.w)) - max((-qb - sqrt(qd)) / qa, 0.) * D, 0.) : 0.;
#endif
	if (t * dense.x < .01 || gone > .99) discard;      // nothing of it here: cheaper to know at once
	vec4 m = mist(CAMERA_POSITION_WORLD, rd, state.y * (1. - .85 * crown));
	float f = abs(dot(normalize(wn), rd));
	float a = 1. - exp(-t * dense.x * mix(1., 2., state.y) * mix(.60, 1.40, m.w));
#ifdef ONCE
	f = 1.;
	a *= smoothstep(big, big * .25, dot(eye, eye) - qb * qb / qa);      // no rim to it: less and less towards the edge
#endif
	a *= mix(dense.y, .93, state.y) * mix(smoothstep(.0, .75, f), 1., within * in_cloud.y) * form * form * (1. - gone);
	if (reach > 0.) a *= smoothstep(reach, reach * .7, D);
	if (punch_r > .001) a *= smoothstep(0., .1, acos(clamp(dot(rd, punch), -1., 1.)) - punch_r);
	a *= 1. - smoothstep(1500., 2600., D);
	if (a < .004) discard;
	ALBEDO = mix(m.rgb, mood.rgb * .8, mood.a * .8);
	ALPHA = a;
}
#else
void fragment() {
	vec3 side = pow(abs(normalize(wn)), vec3(3.));
	side /= side.x + side.y + side.z;
	float n = on_it(op * .55, side, vec2(fx_time * .004));
	float n2 = on_it(op * 1.5, side, vec2(.3));
	vec3 nn = normalize(wn + (vec3(n, n2, 1. - n) - .5) * mix(.30, .55, roam));
	float soft = mix(.24, .05, roam);      // a mountain of a cloud has no hard edges between light and shade
	float f = max(dot(normalize(wn), normalize(CAMERA_POSITION_WORLD - wp)), 0.);
	float dist = distance(CAMERA_POSITION_WORLD, wp);
	float under = smoothstep(-.35, -.8, normalize(wn).y) * step(paint.a, .5);      // the flat side is closed however one looks along it
	under = max(under, step(.9, paint.a));      // (and sand is thick all round)
	float a = max(f, under * .8) * 1.6 + (n * .6 + n2 * .4 - .5) * 1.1 - .24;
	a -= gone * 2.4;
	a = min(a, (acos(clamp(dot(normalize(wp - CAMERA_POSITION_WORLD), punch), -1., 1.)) - punch_r * rough(normalize(wp - CAMERA_POSITION_WORLD)) * .97) * 30. + step(punch_r, .001) + step(dist, 220.) * 9.);
	if (misty < .5) a = min(a, (dist - fray - n * 14.) * .1);
	// what is not there yet, or going: wisps first, then more and more between them
	float w = texture(noise_tex, op.xy * vec2(.34, 1.1) + op.zz * vec2(.30, .2) + fx_time * .002).r * .65 + n2 * .35;
	float less = 1. - form;
	a -= less * (1.75 + 2.1 * smoothstep(.25, .75, w));
	if (reach > 0.) a -= smoothstep(reach * .78, reach, dist) * 2.6;
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(.06711056, .00583715)))) - .5;
	if (a + grain * mix(.05, .55, smoothstep(0., .5, less)) < .0) discard;
	float skin = smoothstep(fray + 12., 150., dist + (n - .5) * 40.);      // it does not end at once, and at its rims first
	if (roam > .5) skin = smoothstep(15., 120., gap_ + (n - .5) * 50.);      // (a small one all of it alike)
	skin *= mix(smoothstep(.0, .6, f), 1., skin);
	if (misty > .5 && skin < grain + .5) discard;
	float dusk = smoothstep(.45, .05, abs(sun_vec.y)) * (1. - night);
	float l = dot(nn, normalize(sun_vec + vec3(0., .35, 0.)));
	vec3 lit = mix(vec3(1.10, 1.08, 1.04), vec3(.33, .36, .62), night);
	vec3 md = mix(vec3(.86, .90, 1.0), vec3(.20, .22, .46), night);
	vec3 sh = mix(vec3(.62, .70, .90), vec3(.11, .12, .31), night);
	lit = mix(lit, vec3(1.25, .84, .60), dusk * .75);
	md = mix(md, vec3(.98, .60, .58), dusk * .7);
	sh = mix(sh, vec3(.58, .38, .60), dusk * .7);
	vec3 c = mix(sh, md, band(l, -.02, soft));
	c = mix(c, lit, band(l, .36, soft));
	c = mix(c, lit * 1.05, (1. - smoothstep(.16, .34, f)) * .5 * (1. - under));
	c *= mix(1., mix(.70, 1.18, smoothstep(.36, .64, n * .6 + n2 * .4)), under * step(.02, state.y));
	vec3 hor = mix(mix(vec3(.80, .88, .98), vec3(.12, .13, .36), night), vec3(1.05, .62, .42), dusk * .6);
	c = mix(c, hor, mix(smoothstep(900., 4200., dist) * .80, smoothstep(500., 1900., dist) * .72 + smoothstep(1900., 3400., dist) * .2, roam));
	c = mix(c, md, less * .35);
	c *= mix(vec3(1.), vec3(.46, .50, .60), weather.x * .9 * roam);
	c = mix(c, c * vec3(.28, .33, .44), max(dim, state.y) * (1. - .85 * crown) * (1. - .62 * smoothstep(-.05, .75, nn.y)));      // black below, and still white on top
	float l2 = dot(normalize(wn + (n - .5) * .22), normalize(sun_vec + vec3(0., .35, 0.)));      // sand has soft edges
	c = mix(c, paint.rgb * mix(mix(vec3(.62, .56, .54), vec3(.98), smoothstep(-.18, .24, l2)), vec3(1.24, 1.20, 1.10), smoothstep(.34, .74, l2)) * mix(.66, 1.05, smoothstep(0., 190., wp.y - foot + (n - .5) * 60.)) * mix(1., .34, night), paint.a);
	c = mix(c, vec3(.24, .20, .22) * mix(.55, 1.25, band(l, .2, .1)) * mix(1., .4, night), state.w * .7);
	c = mix(c, haze.rgb, weather.z * smoothstep(60., 420., dist));
	c += vec3(.35, .40, .62) * weather.w * (1. - .7 * smoothstep(400., 1800., dist));
	c += vec3(.75, .80, 1.10) * state.z * smoothstep(.30, .70, n * .6 + n2 * .4);
	if (misty > .5) {      // near by there is no skin: only the beginning of it
		vec4 m = mist(CAMERA_POSITION_WORLD, normalize(wp - CAMERA_POSITION_WORLD), state.y * (1. - .85 * crown));
		c = mix(c, m.rgb, max(smoothstep(190., 60., mix(dist, gap_ + 40., roam)), in_cloud.x * smoothstep(900., 300., dist)));
	}
	c = mix(c, mood.rgb * mix(.5, 1.1, band(l, .2, .1)), mood.a * .8);
	ALBEDO = c;
}
#endif
