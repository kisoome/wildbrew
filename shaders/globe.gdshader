shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The whole world, from so high up that it is round.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/ball.gdshaderinc"
uniform float seen = 1.;       // it takes over from the real one
uniform float up = 1.;         // 0: just above the clouds, 1: out in space
uniform vec3 lamp = vec3(.4, .7, .5);     // where the sun is, seen from its middle
uniform vec4 spark[6];
uniform float rise = 1.;       // mountains are drawn a little taller than they are
float ground(vec2 p) { return textureLod(hfar, (p + 4097.5) / 8192., 0.).r; }
void vertex() {
	gp = lattice(VERTEX.xz);
	float out_ = step(4090., max(abs(gp.x), abs(gp.y)));
	float h = mix(max(ground(gp), level(gp)), 0., out_);
	vec3 upw;
	vw = (MODEL_MATRIX * vec4(bend(gp, max(h, 0.) * rise, upw), 1.)).xyz;
	vup = normalize(mat3(MODEL_MATRIX) * upw);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(vw, 1.));
	POSITION.z = max(POSITION.z, POSITION.w * 1e-7);
}
float fbm(vec2 p) { return textureLod(noise_tex, p, 0.).r * .55 + textureLod(noise_tex, p * 2.7 + .3, 0.).r * .28 + textureLod(noise_tex, p * 6.9 + .7, 0.).r * .17; }
void fragment() {
	if (finer()) discard;
	if (seen < 1. && texelFetch(noise_tex, ivec2(FRAGCOORD.xy) & ivec2(255), 0).r * .6 + .2 > seen) discard;
	float px = max(length(dFdx(gp)), length(dFdy(gp)));
	bool map = max(abs(gp.x), abs(gp.y)) < 4090.;
	float e = max(4., px * 1.2);
	float h = map ? ground(gp) : -16.;
	float lv = map ? textureLod(lvlmap, cuv(gp), 0.).r : 0.;
	lv = lv < -900. ? 0. : lv;
	vec3 n = vec3(0., 1., 0.);
	vec3 c;
	float n1 = texture(noise_tex, gp * .0011).r;
	float n2 = texture(noise_tex, gp * .009).r;
	if (h > lv + .1) {
		n = normalize(vec3(ground(gp - vec2(e, 0.)) - ground(gp + vec2(e, 0.)), 2. * e, ground(gp - vec2(0., e)) - ground(gp + vec2(0., e))));
		vec4 g = texture(cmap, cuv(gp));
		vec3 cliff = texture(kmap, cuv(gp)).rgb;
		c = mix(cliff * .85, g.rgb * mix(.88, 1.06, band(n1, .5, .1)), band(n.y + (n2 - .5) * .10, .74, .03));
		float woods = smoothstep(.25, .8, g.a) * smoothstep(.10, .02, g.r - g.g * .75);
		c *= 1. - .22 * band(n2, .52, .05) * woods;
		float sn = smoothstep(.62, .78, min(c.r, min(c.g, c.b)));
		c = mix(c, c * vec3(.70, .78, .92), sn);
		c = mix(vec3(.80, .62, .36), c, smoothstep(.2, 2.2, h - lv + (n2 - .5)));
	} else {
		float deep = clamp((lv - h) / 9., 0., 1.);
		c = mix(vec3(.10, .52, .62), vec3(.012, .13, .36), smoothstep(.0, .8, deep + (n2 - .5) * .2));
		c = mix(c, vec3(.03, .20, .46), band(n1 + (n2 - .5) * .3, .56, .03) * .5 * deep);
		c = mix(c, vec3(.80, .92, .95), (1. - smoothstep(.0, .10, deep)) * .55);
	}
	// a sun of its own: day on one side, the lamps of the towns on the other
	vec3 round_ = vup;
	float day_ = dot(round_, lamp);
	float lit = smoothstep(-.08, .10, day_);
	float shade = smoothstep(.02, .16, dot(normalize(n + vec3(0., .35, 0.)), normalize(vec3(sun_vec.x, max(sun_vec.y, .35), sun_vec.z))));
	vec3 v = normalize(cam_pos - vw);
	float face_ = max(dot(v, round_), 0.);
	// clouds, painted, that wander
	vec2 cp = gp * .000135 + fx_time * vec2(.00042, .00020);
	float warp = textureLod(noise_tex, gp * .00005 + .4, 0.).r;
	float cl = fbm(cp + (warp - .5) * .5);
	float cover = smoothstep(.545, .565, cl);
	float cl2 = fbm(cp + (warp - .5) * .5 + normalize(sun_vec.xz + .001) * .012);
	vec3 puff = mix(vec3(.74, .80, .93), vec3(1.06, 1.05, 1.03), smoothstep(-.012, .012, cl - cl2 + .004 + (cl - .58) * .2));
	float shadow = smoothstep(.545, .60, fbm(cp + (warp - .5) * .5 + normalize(sun_vec.xz + .001) * .004));
	c *= mix(1., .55, max(1. - shade, shadow * .7) * smoothstep(-.02, .1, day_));
	vec3 dayc = mix(c, puff, cover * smoothstep(.0, .35, up));
	vec3 nightc = mix(c * vec3(.045, .06, .13), vec3(.05, .055, .10), cover * .8);
	c = mix(nightc, dayc * 1.06, lit);
	c = mix(c, c * vec3(1.15, .72, .50), exp(-pow(day_ / .09, 2.)) * .6 * lit);
	// air: thicker towards the edge, blue on the day side
	float air = pow(1. - face_, 2.6);
	vec3 sky_c = mix(vec3(.05, .09, .26), vec3(.42, .72, 1.12), lit);
	c = mix(c, sky_c, clamp(air * mix(1.2, .95, up), 0., 1.));
	float dist = length(vw - cam_pos);
	c = mix(c, haze.rgb, (1. - exp(-dist * .00010)) * (1. - smoothstep(0., .45, up)) * .9);
	for (int i = 0; i < 6; i++) {
		if (spark[i].w <= 0.) continue;
		float q = length(gp - spark[i].xy) / spark[i].z;
		c += mix(vec3(1.3, .42, .10), vec3(1.6, 1.35, 1.), smoothstep(1., .2, q)) * exp(-q * q * 1.4) * spark[i].w;
	}
	ALBEDO = c;
}
