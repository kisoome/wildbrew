#include "res://shaders/common.gdshaderinc"
#ifdef CUT
#include "res://shaders/clip.gdshaderinc"
#endif
// Trees, rocks and house pieces. lod > 0: the detailed copy, gone beyond that distance. lod < 0: the light copy, only seen beyond it.
// INSTANCE_CUSTOM: x = how charred, y = how hot the embers are.
uniform float lod = 0.0;
uniform float leafy = 0.0;
uniform float emit = 0.0;
uniform float rim = .35;
uniform float rocky = 0.0;   // 1 boulder, 2 mesa rock
uniform float till = 820.0;  // from here on flat.gdshader has it
uniform float bake = 0.0;    // 1: holding still for its picture, 2: and which way everything faces (flats.gd)
uniform float plain = 0.0;
uniform float snowed = -1.0;
#ifdef CUT
uniform mat4 home;           // where it stood, so that its pattern does not swim
uniform float ash = 0.;
#endif
varying vec3 op;
varying vec4 cu;
varying float rnd;
varying vec3 wp;
varying vec2 io2;
varying float white;         // stands in the snow: some of it lies on top
#ifdef TOWN
varying flat vec3 on_;
varying flat vec3 si;
uniform float slim = 0.;
#endif
void vertex() {
	op = VERTEX;
	cu = INSTANCE_CUSTOM;
#ifdef ROW
	float piece_ = floor((CUSTOM1.w + .5) / 8.);
	float far_ = INSTANCE_CUSTOM.w;
	op = CUSTOM1.xyz;
	cu = vec4(0., 0., CUSTOM0.w, 1.);
	int sd_ = int(mod(CUSTOM1.w + .5, 8.));
	float sg_ = (sd_ & 1) == 1 ? -1. : 1.;
	on_ = vec3(sd_ < 2 ? sg_ : 0., sd_ == 2 || sd_ == 3 ? sg_ : 0., sd_ > 3 ? sg_ : 0.);
	si = CUSTOM0.xyz;
	VERTEX -= NORMAL * slim;
#endif
#if defined(TOWN) && !defined(ROW)
	on_ = NORMAL;
	si = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	if (dot(abs(NORMAL), si) < min(si.x, min(si.y, si.z)) * 1.02) VERTEX -= NORMAL * min(vec3(slim) / si, vec3(.42));   // only thinner: no gaps between them
#endif
	vec3 io = MODEL_MATRIX[3].xyz;
#ifdef CUT
	cu.x = max(cu.x, ash);
	cwp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	if (rocky > .5) io = home[3].xyz;
#endif
	rnd = h21(floor(io.xz * 1.7));
#ifdef ROW
	rnd = h21(vec2(piece_, floor(io.x + io.z)));
#endif
	io2 = io.xz;
	white = 0.;
	if (abs(lod) < .5 && rocky < .5) {
		vec3 gw = textureLod(cmap, cuv(io.xz), 0.).rgb;
		white = smoothstep(.50, .66, min(gw.r, min(gw.g, gw.b)));
	}
	if (bake > .5) white = max(snowed, 0.);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
#ifdef CUT
	if (rocky > .5) wp = (home * vec4(VERTEX, 1.)).xyz;
#endif
	float d = distance(io, cam_pos);      // as the crow flies: from high up everything below is far
	if (lod < 0. && cu.x > 0.) VERTEX.xz *= mix(1., .35, cu.x);
#ifndef TOWN
	if (lod < 0. && cu.w > 1.5 && d > till) VERTEX = vec3(0.);
#endif
#ifdef ROW
	if (far_ > 1. && d > far_) VERTEX = vec3(0.);
#endif
	if ((lod > 0. && d > lod) || (lod < 0. && d < -lod)) VERTEX = vec3(0.);
}
void fragment() {
#ifdef CUT
	if (dot(clip.xyz, cwp) < clip.w) discard;
#endif
	if (leafy > .5 && length(VERTEX) < 3.4 - texture(noise_tex, op.xy * .55 + op.zz * .43).r * 1.6) discard;
	vec3 c = COLOR.rgb * mix(1., mix(.86, 1.13, rnd), step(.5, abs(lod)));
	float glow = 0.;
#ifdef TOWN
	float glow_ = 0.;
#endif
	if (rocky > 2.5) {       // the great walls: poured, and then a hundred years of rain
		vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz;
		float al = dot(wp.xz, normalize(vec2(-n.z, n.x) + 1e-4)), wall_ = 1. - smoothstep(.3, .6, abs(n.y));
		float rain_ = texture(noise_tex, vec2(al * .031, wp.y * .0042)).r, blot = texture(noise_tex, vec2(al, wp.y) * .011).r;
		c *= 1. - wall_ * (.24 * smoothstep(.50, .74, rain_) + .15 * smoothstep(.45, .7, blot));
		c = mix(c, vec3(.17, .20, .10), wall_ * smoothstep(11., 2., wp.y - 4. + blot * 9.) * .45);
		vec2 jo = abs(fract(vec2(al / 7. , wp.y / 5.)) - .5) * vec2(7., 5.);
		float fw = fwidth(wp.y);
		c *= 1. - .17 * wall_ * (1. - smoothstep(.05, .05 + fw, 2.5 - jo.y)) * (1. - smoothstep(.1, .5, fw));
		if (wall_ < .5) c = vec3(.716, .624, .479) * (.9 + .2 * texture(noise_tex, wp.xz * .09).r);      // where two pieces lie in the same plane they have to look the same
	} else if (rocky > .5) {
		vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz;
		bool moss = COLOR.g > COLOR.r * 1.12 && COLOR.g > COLOR.b * 1.12;
		vec4 gr = texture(cmap, cuv(io2));
		vec3 kc = plain > .5 ? vec3(.5) : texture(kmap, cuv(io2)).rgb;
		vec3 n0 = n;
		vec2 s = stone(wp, n, .11, .55);
		if (rocky > 1.5) c = mesa(wp.y, (texture(noise_tex, wp.xz * .013).r - .5) * 5., fwidth(wp.y));
		else c = kc * mix(.92, 1.12, rnd);
		c *= (.74 + s.x * .54) * (1. - s.y * .14);
		if (rocky < 1.5 && plain < .5 && (moss || n0.y > .80 + (s.x - .5) * .5) && gr.a > .25) { c = gr.rgb * (.8 + s.x * .3); n = n0; }
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	}
#ifdef TOWN
	{	// a piece of a house as a plain box, with what it is painted on. cu.z says what
		int kd = int(cu.z + .5);
		vec3 an = abs(on_);
		vec2 q = an.z > .5 ? op.xy : (an.y > .5 ? op.xz : op.zy);      // -.5 to .5 across this side
		vec2 m = q * (an.z > .5 ? si.xy : (an.y > .5 ? si.xz : si.zy));   // the same in metres
		vec2 ed = (.5 - abs(q)) * (an.z > .5 ? si.xy : si.xz);
		vec3 wood = vec3(.155, .068, .038);
		float face = step(.5, on_.z);
		if (kd == 1 || kd == 2) {       // timber and plaster, with or without a window
			float fr = 1. - smoothstep(.13, .17, min(ed.x, ed.y));
			float br = kd == 1 ? 1. - smoothstep(.06, .10, abs(q.y - q.x) * 1.2) : 0.;
			c = mix(c, wood * cu.w, max(fr, br) * step(.5, an.z));
			if (kd == 2 && face > .5) {
				vec2 w = abs(m - vec2(0., .06));
				c = mix(c, vec3(.075, .27, .245), step(w.x, .80) * step(w.y, .44));
				c = mix(c, wood, step(w.x, .43) * step(w.y, .55));
				float gl = step(w.x, .35) * step(w.y, .45) * step(.025, w.x) * step(.025, abs(m.y - .10));
				c = mix(c, vec3(1., .74, .30), gl); glow_ = gl;
				c = mix(c, vec3(.12, .36, .09), step(abs(m.x), .43) * step(abs(m.y + .43), .07));
			}
		} else if (kd == 3) {           // cut stone
			float r = floor(m.y / .375 + .001);
			vec2 b = vec2(fract(m.x / .5 + mod(r, 2.) * .5), fract(m.y / .375));
			c *= mix(.62, 1., step(.07, b.x) * step(.09, b.y)) * mix(.92, 1.06, h21(vec2(floor(m.x / .5 + mod(r, 2.) * .5), r) + floor(io2)));
		} else if (kd == 4) {           // tiles
			float r = floor(m.y / .42);
			float x = fract(m.x / .4 + mod(r, 2.) * .5), y = fract(m.y / .42);
			if (an.y > .5) c *= mix(.60, 1.06, smoothstep(.02, .22, 1. - y + abs(x - .5) * -.35)) * mix(.95, 1.05, h21(vec2(floor(m.x / .4 + mod(r, 2.) * .5), r)));
		} else if (kd == 5) {           // logs and planks lying down
			c *= mix(.55, 1.08, smoothstep(0., .4, .5 - abs(fract(m.y / .3) - .5)));
		} else if (kd == 6) {           // planks and canes standing up
			c *= mix(.62, 1.06, smoothstep(0., .25, .5 - abs(fract(m.x / .25) - .5)));
		} else if (kd == 7 && face > .5) {      // a hole in a clay wall, with light in it
			vec2 w = abs(m);
			float gl = step(w.x, .25) * step(w.y, .38);
			c = mix(c, vec3(1., .62, .22), gl); glow_ = gl;
			c = mix(c, wood, step(abs(m.y - .64), .05) * step(abs(fract(m.x * 2. + .5) - .5), .11));
		} else if (kd == 8 && face > .5) {      // a window in a wooden wall
			vec2 w = abs(m - vec2(0., .03));
			c *= mix(.6, 1.06, smoothstep(0., .4, .5 - abs(fract(m.y / .3) - .5)));
			c = mix(c, wood, step(max(w.x, w.y), .50));
			float gl = step(max(w.x, w.y), .40) * step(.025, min(w.x, w.y));
			c = mix(c, vec3(1., .74, .30), gl); glow_ = gl;
		} else if (kd >= 9 && an.z > .5) {      // under the roof
			float up_ = 1. - 2. * abs(q.x) - (q.y + .5);
			if (up_ < 0.) discard;
			if (kd == 9) c = mix(c, wood, max(step(up_ * si.y, .24), max(step(ed.y, .17), step(abs(m.y + si.y * .10), .08))));
			else c *= mix(.62, 1.06, smoothstep(0., .25, .5 - abs(fract(m.x / .5) - .5)));
		} else if (kd >= 9) discard;
	}
#endif
	if (white > .01 && emit < .01) {
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz;
		float lies = band(wn.y + (texture(noise_tex, wp.xz * .21 + wp.y * .07).r - .5) * .42, .66, .05) * white * (1. - cu.x);
		c = mix(c, vec3(.72, .79, .92), lies);
#ifdef TOWN
		glow_ *= 1. - lies;
#endif
	}
	if (cu.x > .001) {
		float n = texture(noise_tex, op.xy * .55 + op.zz * .43 + rnd).r;
		float n2 = texture(noise_tex, op.xz * .8 + op.y * .9 + rnd * 3.).r;
		float ch = cu.x * 1.25 - n * .55;
		if (leafy > .5 && n < cu.x * 1.25 - .12) discard;
		float k = band(ch, .16, .05);
		float cr = 1. - band(abs(n2 - .5) + abs(n - .5) * .25, .035, .02);
		c = mix(c, vec3(.030, .022, .026) * mix(.6, 1.7, band(n2, .56, .03)), k);
		float front = band(ch, .08, .04) * (1. - band(ch, .24, .05));
		glow = cu.y * max(front, k * cr * (.65 + .35 * sin(fx_time * 2.6 + n * 25. + rnd * 9.)));
	}
	ALBEDO = c;
	vec3 amb = mix(vec3(.40, .42, .66), vec3(.24, .26, .52), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y;
	float r = smoothstep(.62, .72, 1. - max(dot(NORMAL, VIEW), 0.)) * rim;
	EMISSION = c * amb * (1. + .22 * up) + r * c * mix(vec3(1.1, 1., .8), vec3(.4, .5, .9), night);
#ifdef TOWN
	EMISSION += c * 1.7 * glow_;
#endif
	EMISSION += c * emit + vec3(2.0, .62, .09) * glow;
	ROUGHNESS = 1.;
	if (bake > .5) {
		ALBEDO = vec3(0.);
#ifdef TOWN
		EMISSION = bake < 1.5 ? c : vec3(NORMAL.xy * .5 + .5, glow_);
#else
		EMISSION = bake < 1.5 ? c : vec3(NORMAL.xy * .5 + .5, min(emit, 1.));
#endif
	}
#ifdef CUT
	EMISSION += vec3(1.6, 1.9, 2.6) * hot * (1. - smoothstep(.02, .10, dot(clip.xyz, cwp) - clip.w));
	if (!FRONT_FACING && !IN_SHADOW_PASS) {
		vec3 q;
		if (cap(INV_VIEW_MATRIX[3].xyz, q)) {
			vec3 ic = inside(q, COLOR.rgb);
			NORMAL = normalize((VIEW_MATRIX * vec4(-clip.xyz, 0.)).xyz);
			ALBEDO = ic;
			EMISSION = ic * amb * (1. - .22 * clip.y) + vec3(1.1, 1.4, 2.) * hot * .6;
		}
	}
#endif
}
#include "res://shaders/toonlight.gdshaderinc"
