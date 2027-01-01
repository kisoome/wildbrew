shader_type spatial;
render_mode unshaded, fog_disabled, cull_back, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
// The moon in plates. Everything follows from one number, mt, so it can also run backwards.
uniform float mt = 0.;       // seconds since it was hit
uniform vec3 hit = vec3(0., 0., 1.);
const float BURST = 2.4;
varying vec3 op;
varying vec3 wn;
varying float open_;         // how far this plate has come loose
varying float rnd;
varying float away;          // from where it was hit, 0 to 1
varying float kind;          // 1 the old surface, 0 broken rock, 2 a spark
varying float chill;
varying float edge;
vec3 turn(vec3 p, vec3 a, float w) { return mix(a * dot(a, p), p, cos(w)) + cross(a, p) * sin(w); }
void vertex() {
	vec3 c = CUSTOM0.xyz;
	rnd = CUSTOM0.w;
	op = VERTEX;
	edge = UV.x;
	away = acos(clamp(dot(c, hit), -1., 1.)) / PI;
	float b = max(mt - BURST, 0.);
	float r2 = fract(rnd * 7.31), r3 = fract(rnd * 13.7);
	float seen = smoothstep(.02, .4, night);     // like the moon itself, not by day
	chill = 1. - exp(-b * .42);
	vec3 n = NORMAL;
	if (COLOR.b > .5) {         // sparks: some fly as the cracks reach them, the rest when it goes
		kind = 2.;
		float age = mt - (rnd < .5 ? away * 1.7 + r2 * .8 : BURST + r2 * .15);
		float life = 1.6 + 3. * r3;
		float far = (1. - exp(-age * .9)) * (rnd < .5 ? .25 + .5 * r3 : .7 + 3.2 * r2 * r2);
		vec3 way = normalize(c + (vec3(r2, r3, fract(rnd * 29.)) - .5) * .7);
		float s = step(0., age) * (1. - smoothstep(life * .35, life, age));
		open_ = clamp(age / life, 0., 1.);
		VERTEX = c * .98 + way * far + turn(VERTEX, normalize(vec3(r2, .4, r3)), age * 6.) * s;
	} else {
		kind = COLOR.r;
		open_ = smoothstep(away * 1.7, away * 1.7 + .5, mt);
		float strain = smoothstep(1.3, BURST, mt);
		float stays = step(r3, .34) * step(.35, COLOR.g);     // a few big pieces take their time
		float far = (1. - exp(-b * 1.15)) * mix(1.3 + 3.4 * r2 * r2, .55 + 1.25 * r2, stays);
		vec3 way = normalize(c - hit * .30 + (vec3(r2, r3, fract(rnd * 29.)) - .5) * .5);
		float size = mix(1. - smoothstep(3.5, 9. + 6. * r2, b), (1. - .25 * chill) * (1. - smoothstep(9., 19. + 7. * r2, b)), stays) * (1. - open_ * (.035 + .05 * rnd) - strain * .05);
		vec3 a = normalize(cross(c, vec3(r3, .6, r2 - .5)) + .001);
		float w = open_ * (rnd - .5) * .10 + strain * (r2 - .5) * .14 + (1. - exp(-b * .35)) * (r3 - .5) * 9. + b * .04 * (r2 - .5);
		vec3 q = turn(VERTEX - c * .82, a, w) * size;
		n = turn(n, a, w);
		float shake = open_ * (1. - step(BURST, mt)) * .006 * (1. + strain * 2.);
		VERTEX = c * .82 * (1. + open_ * .03 * r2 + strain * .07 * (.4 + r2)) + way * far + q + sin(fx_time * vec3(61., 53., 71.) + rnd * 40.) * shake;
	}
	VERTEX *= mix(1., seen, step(BURST, mt));
	wn = normalize(mat3(MODEL_MATRIX) * n);
}
void fragment() {
	vec3 white = vec3(1.7, 1.45, .80), gold = vec3(1.5, .72, .14), red = vec3(.95, .20, .04), coal = vec3(.13, .055, .065);
	float n1 = texture(noise_tex, op.xy * .55 + op.zz * .41).r, n2 = texture(noise_tex, op.zy * 1.7 + op.xx * 1.1).r;
	vec3 c;
	if (kind > 1.5) c = mix(mix(white, gold, band(open_, .22, .05)), red, band(open_, .55, .06));
	else {
		float hot = 1. - chill;
		float lit = band(dot(normalize(wn), normalize(vec3(.70, .52, .45))), -.05, .05);
		vec3 shade = mix(vec3(.50, .54, .82), vec3(1.16, 1.15, 1.10), lit);
		if (kind > .5) {     // the face everybody knows
			vec3 pale = mix(vec3(1.02, 1., .95), vec3(.80, .81, .86), band(n1, .56, .02));
			float pit = abs(n2 - .60);
			pale *= 1. - .16 * (1. - band(pit, .018, .008));
			float a = acos(clamp(dot(normalize(op), hit), -1., 1.)) / PI;
			// it chars from the wound outward and glows at every edge
			float burn = smoothstep(a * 1.7 - .1, a * 1.7 + 1.1, mt) * hot;
			vec3 rock = mix(pale, mix(coal, vec3(.42, .13, .07), band(n1 + (n2 - .5) * .4, .55, .03)), band(burn + (n2 - .5) * .35, .55, .06));
			c = rock * shade;
			float rim = band(edge + (n2 - .5) * .16, 1. - open_ * hot * (.10 + .16 * (1. - a)), .02);
			c = mix(c, mix(red, gold, band(edge, .95, .03)), rim * open_ * step(.06, hot));
			float wound = (.34 * smoothstep(0., .7, mt) + (n1 - .5) * .10) * hot;
			c = mix(c, red, (1. - band(a, wound * .75, .015)) * step(.05, hot));
			c = mix(c, gold, (1. - band(a, wound * .55, .015)) * step(.05, hot));
			c = mix(c, white, (1. - band(a, wound * .36, .015)) * step(.05, hot));
		} else {              // and what is under it
			float h = hot * 1.25 - edge * .35 + (n2 - .5) * .5;
			c = mix(vec3(.30, .28, .36) * shade, red, band(h, .16, .03));
			c = mix(c, gold, band(h, .42, .03));
			c = mix(c, white, band(h, .85, .04));
		}
	}
	ALBEDO = c;
}
