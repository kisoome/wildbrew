shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled;
// The moon: grey, dusty, nobody has ever tidied up.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/ball.gdshaderinc"
uniform sampler2D tone : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D face : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float own = 0.;        // seen from outside it brings its own light
uniform float crack = 0.;      // it is about to break
uniform vec2 hit = vec2(0.);
uniform float burn = 0.;       // it is falling, nose first, and the air is on fire
uniform vec3 nose = vec3(0., -1., 0.);
uniform sampler2D tracks : filter_linear_mipmap_anisotropic, repeat_disable;      // who walked about here, 72 m of it
uniform vec2 site = vec2(-9999.);
uniform vec4 spark[6];         // something goes off over there: where, how wide, how bright
void vertex() {
	gp = lattice(VERTEX.xz);
	float h = textureLod(luna, (gp + .5) / 1024., 0.).r - 6000.;
	vec3 upw;
	vw = (MODEL_MATRIX * vec4(bend(gp, h, upw), 1.)).xyz;
	vup = normalize(mat3(MODEL_MATRIX) * upw);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(vw, 1.)).xyz;      // so that shadows fall where they should
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(vw, 1.));
	POSITION.z = max(POSITION.z, POSITION.w * 1e-7);
}
float hh(vec2 p) { return textureLod(luna, (p + .5) / 1024., 0.).r; }
// small pits that nobody baked, wherever you look closely: height and rim
float pits(vec2 p, float size) {
	vec2 q = p / size, c = floor(q);
	float o = 0.;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 k = c + vec2(float(x), float(y));
		vec2 kw = mod(k, 1024. / size);
		float r = h21(kw + 3.1);
		if (r < .62) continue;
		float rad = mix(.10, .44, pow((r - .62) / .38, 2.2));
		float d = length(k + .5 + (vec2(h21(kw), h21(kw + 9.)) - .5) * 1.1 - q) / rad;
		o += rad * size * (d < 1. ? (d * d - 1.) * .30 + .07 * d * d : .07 * exp(-(d - 1.) * 5.));
	}
	return o;
}
float small(vec2 p, float n) {
	const float F = 6.2831853 / 1024.;
	vec2 w = p + vec2(sin(p.y * F * 97. + sin(p.x * F * 41.) * 2.), sin(p.x * F * 83. + sin(p.y * F * 53.) * 2.)) * .42;      // none of them is quite round
	return pits(w, 16.) * n * .8 + pits(w + 3.1, 4.) * n + pits(p + 1.7, 1.) * n * n;
}
void fragment() {
	if (finer()) discard;
	float dist = length(vw - cam_pos);
	vec2 u = (gp + .5) / 1024.;
	float px = max(length(dFdx(gp)), length(dFdy(gp)));
	float e = max(.8, px * 1.2);
	vec3 n = normalize(vec3(hh(gp - vec2(e, 0.)) - hh(gp + vec2(e, 0.)), 2. * e, hh(gp - vec2(0., e)) - hh(gp + vec2(0., e))));
	vec3 bare = n;
	vec4 p = texture(luna_p, u);
	float n1 = texture(noise_tex, gp * (13. / 1024.)).r;
	float n2 = texture(noise_tex, gp * (92. / 1024.)).r;
	float n3 = texture(noise_tex, gp * (338. / 1024.)).r;
	float near = 1. - smoothstep(25., 90., dist);
	float dug = band(p.b + (n2 - .5) * .45 * step(.02, p.b), .42, .05);
	if (near > .01) {
		float k = near * (1. - dug);
		float s0 = small(gp, k);
		n = normalize(n - vec3(small(gp + vec2(.08, 0.), k) - s0, 0., small(gp + vec2(0., .08), k) - s0) / .08 * 1.25);
	}
	float y = hh(gp);
	vec3 rn = n;
	vec2 s1 = stone(vec3(gp.x, y, gp.y), rn, mix(.0625, .03125, smoothstep(60., 200., dist)), .8);
	float pale = texture(tone, u).r;
	float t = pale * (.93 + .14 * n1) * (.97 + .06 * n2);
	vec3 dust = mix(vec3(.085, .090, .118), vec3(.44, .43, .435), smoothstep(.18, 1.05, t));
	dust *= mix(1., .96 + .08 * n3, near);
	vec3 rock = mix(vec3(.13, .13, .165), vec3(.46, .45, .47), smoothstep(.2, 1., t)) * (.66 + s1.x * .68) * (1. - s1.y * .30);
	float steep = band(bare.y + (s1.x - .5) * .22 + (n2 - .5) * .08, .76, .02);
	vec3 c = mix(rock, dust, steep);
	n = normalize(mix(rn, n, steep));
	vec2 tp = (mod(gp - site + 512., 1024.) - 512.) / 72.;
	if (max(abs(tp.x), abs(tp.y)) < .5) {
		vec2 gx = dFdx(gp) / 72., gy = dFdy(gp) / 72.;
		float v0 = textureGrad(tracks, tp + .5, gx, gy).r * 2. - 1.;
		float vx = textureGrad(tracks, tp + .5 + vec2(.0006, 0.), gx, gy).r * 2. - 1.;
		float vy = textureGrad(tracks, tp + .5 + vec2(0., .0006), gx, gy).r * 2. - 1.;
		c *= 1. + v0 * (v0 < 0. ? .62 : .42);
		n = normalize(n - vec3(vx - v0, 0., vy - v0) * .55 * near);
	}
	// torn open: darker and bluer than the dust on top, with pale grit in it
	vec3 raw = mix(vec3(.155, .158, .20), vec3(.215, .215, .27), smoothstep(.35, .65, n1 * .5 + n2 * .5)) * (.70 + s1.x * .62) * (1. - s1.y * .3);
	raw = mix(raw, vec3(.60, .60, .66), band(n3 + (s1.x - .5) * .4, .80, .05) * .22 * near);
	c = mix(c, raw, dug);
	n = normalize(mix(n, rn, dug * .7));
	float sc = p.r + (n2 - .5) * .6 * step(.02, p.r);
	c = mix(c, c * .28 + vec3(.02, .012, .015), band(sc, .30, .06) * .75);
	c = mix(c, vec3(.025, .018, .024), band(sc, .60, .05));
	float fr = p.g + (n2 - .5) * .55 * step(.02, p.g);
	c = mix(c, mix(vec3(.38, .60, .84), vec3(.66, .80, .93), max(band(n3, .60, .02), band(fr, .75, .05))), band(fr, .36, .04));
	float lit = smoothstep(.22, .34, dot(n, vec3(.594, .670, .443)));
	c *= mix(.60, 1.14, smoothstep(.20, .98, dot(n, vec3(.594, .670, .443))));
	// from far off there is less to see than there are points: the picture of it, then
	float away = smoothstep(1.6, 4., px);
	float f = texture(face, u).r;
	vec3 far_c = mix(vec3(.05, .055, .085), vec3(.74, .72, .70), smoothstep(.02, .85, f));
	vec3 amb = vec3(.15, .17, .30) * (.85 + .25 * n.y);
	vec3 sunny = vec3(1.22, 1.17, 1.06);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	if (own > .5) {
		ALBEDO = vec3(0.);
		EMISSION = mix(c * (amb + lit * sunny), far_c * 1.12, away);
	} else {
		ALBEDO = c * (1. - away);
		EMISSION = mix(c * amb, far_c * 1.12, away);
	}
	// the edge of it, against the dark
	float rim = 1. - max(dot(normalize(cam_pos - vw), vup), 0.);
	EMISSION += vec3(.16, .22, .42) * pow(rim, 5.) * .35;
	vec3 glow = vec3(0.);
	for (int i = 0; i < 6; i++) {
		if (spark[i].w <= 0.) continue;
		vec2 d = mod(gp - spark[i].xy + 512., 1024.) - 512.;
		float q = length(d) / spark[i].z;
		glow += mix(vec3(1.3, .42, .10), vec3(1.6, 1.35, 1.), smoothstep(1., .2, q)) * exp(-q * q * 1.4) * spark[i].w;
	}
	if (crack > 0.) {      // the light that comes up through it before it goes
		vec2 d = gp - hit;
		d = mod(d + 512., 1024.) - 512.;
		float r = length(d);
		float reach = crack * 700.;
		vec2 q = gp / 64.;
		vec2 id = floor(q);
		float d1 = 9., d2 = 9.;
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
			vec2 k = id + vec2(float(i), float(j));
			vec2 kw = mod(k, 16.);
			float l = length(k + .5 + (vec2(h21(kw + 1.3), h21(kw + 17.)) - .5) * .9 - q + (vec2(n2, n1) - .5) * .30);
			if (l < d1) { d2 = d1; d1 = l; } else d2 = min(d2, l);
		}
		float w = (d2 - d1) * 64.;
		float open_ = crack * 5. * smoothstep(reach, reach * .3, r) + px;
		float in_ = 1. - smoothstep(open_ * .5, open_, w);
		float hot = smoothstep(reach + 10., reach - 60., r);
		glow += mix(vec3(1.2, .28, .04), vec3(1.7, 1.25, .6), in_ * in_) * (in_ + .35 * exp(-w / (open_ + 1.5))) * hot * (.6 + crack);
	}
	if (burn > 0.) {
		float a = acos(clamp(dot(normalize(vup), nose), -1., 1.)) + (n1 - .5) * .35;
		float v = dot(c, vec3(.4, .4, .2)) * 2.1;
		vec3 red = mix(vec3(.07, .012, .025), vec3(.80, .22, .18), smoothstep(.30, .95, v));
		vec3 gold = mix(vec3(.24, .035, .02), vec3(1.25, .52, .12), smoothstep(.32, .92, v));
		vec3 k = mix(red, gold, 1. - smoothstep(.15, 1.15, a));
		float all_ = burn * (own > .5 ? 1. : 1. - smoothstep(.7, 1.5, a) * .55);
		ALBEDO *= 1. - all_ * .8;
		EMISSION = mix(EMISSION, k, all_ * .92);
	}
	EMISSION += glow;
	ROUGHNESS = 1.;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += smoothstep(.22, .34, ndl) * smoothstep(.30, .55, ATTENUATION) * LIGHT_COLOR / PI;
	} else {
		float v = ATTENUATION * clamp(ndl * .6 + .4, 0., 1.);
		float b = smoothstep(.015, .035, v) * .16 + smoothstep(.12, .15, v) * .30 + smoothstep(.40, .45, v) * .54;
		DIFFUSE_LIGHT += b * LIGHT_COLOR / PI;
	}
}
