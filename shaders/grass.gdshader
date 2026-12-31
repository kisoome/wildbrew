shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://shaders/common.gdshaderinc"
uniform float inner = 0.0;
uniform float outer = 34.0;
uniform float tall = 1.0;
uniform float flower = 0.0;
uniform float fern = 0.0;
varying vec3 gc;
varying float tip;
varying float heat;
void vertex() {
	vec2 w = MODEL_MATRIX[3].xz;
	float dist = length(w - player_pos.xz);
	if (dist > outer || dist < inner - 3.) VERTEX = vec3(0., -9999., 0.);
	else {
	float rnd = h21(w * 3.17);
	vec2 u = wuv(w);
	vec4 g = textureLod(cmap, cuv(w), 0.);
	vec4 p = textureLod(pmap, u, 0.);
	float y = land(w);
	vec3 nn = land_n(w, 1.);
	float patchy = textureLod(noise_tex, w * .021, 0.).r;
	if (fern > 0.) g.a = textureLod(kmap, cuv(w), 0.).a * smoothstep(.36, .52, textureLod(noise_tex, w * .05 + 2.1, 0.).r);
	float s = band(g.a, rnd * .85 + .08, .05) * smoothstep(.56, .72, nn.y) * step(.55, y);
	s *= 1. - smoothstep(outer * .82, outer, dist);
	s *= smoothstep(inner - 3., inner, dist + .01) ;
	float dead = clamp(max(p.b, max(p.a, p.r * 1.1)) * 1.6 - rnd * .3, 0., 1.);
	s *= 1. - dead;
	s *= 1. - step(.04, textureLod(lavamap, u, 0.).a);
	s *= 1. - smoothstep(.12, .42, lane(w));
	s *= smoothstep(1.3, 4.4, length(vec3(w.x, y, w.y) - CAMERA_POSITION_WORLD));
	s *= mix(.55, 1.3, patchy) * mix(.75, 1.25, rnd) * tall;
	if (flower > 0.) s *= step(.60, textureLod(noise_tex, w * .034 + 7.3, 0.).r + rnd * .12);
	vec3 v = mat3(MODEL_MATRIX) * VERTEX * s;
	tip = UV.y;
	float bend = tip * tip * s;
	vec2 gust = vec2(textureLod(noise_tex, w * .013 - fx_time * vec2(.05, .03), 0.).r, textureLod(noise_tex, w * .05 + fx_time * .09, 0.).r) - vec2(.42, .5);
	v.xz += vec2(1., .55) * (gust.x * .95 + gust.y * .25) * bend * wind_amt * (1. - p.g);
	vec2 away = w - player_pos.xz;
	float push = (1. - smoothstep(.2, 1.15, length(away))) * (1. - smoothstep(.8, 2., abs(player_pos.y - y)));
	v.xz += normalize(away + .001) * push * bend * .8;
	v.y -= push * bend * .5;
	float over = smoothstep(.86, .60, nn.y);   // turf spills over a cliff's lip
	v += (vec3(nn.x, 0., nn.z) * 1.1 - vec3(0., .75, 0.)) * bend * over;
	vec3 fin = vec3(w.x, y - .03, w.y) + v;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(fin, 1.)).xyz;
	NORMAL = nn;
	float shade = band(textureLod(noise_tex, w * .013, 0.).r, .5, .10);
	vec3 root = g.rgb * mix(.82, 1.14, shade);
	vec3 top = root * vec3(1.18, 1.16, 1.0) + vec3(.02, .03, .0) + max(gust.x, 0.) * vec3(.22, .26, .05);
	gc = mix(root * .92, top, tip);
	if (fern > 0.) gc = mix(root * vec3(.42, .55, .5), root * vec3(.75, .98, .62) + vec3(.01, .05, .0), tip) * mix(.8, 1.15, fract(rnd * 7.));
	gc = mix(gc, mix(vec3(.34, .56, .80), vec3(.72, .86, .97), tip), band(p.g, .35, .1));
	gc = mix(gc, vec3(.03, .02, .02), band(p.r, .22, .12) * .9);
	if (flower > 0.) {
		vec3 pc = rnd < .35 ? vec3(1., .96, .98) : (rnd < .6 ? vec3(.25, .36, 1.) : (rnd < .82 ? vec3(1., .72, .12) : vec3(1., .25, .5)));
		gc = COLOR.g > .5 && COLOR.b < .3 ? COLOR.rgb : mix(gc, pc * COLOR.rgb, step(.5, tip));
	}
	if (s < .06) VERTEX = vec3(0., -9999., 0.);
	}
}
void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(NORMAL * .0 + vec3(0., 1., 0.)), 0.)).xyz);
	ALBEDO = gc;
	vec3 amb = mix(vec3(.40, .43, .60), vec3(.22, .25, .5), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	EMISSION = gc * amb;
	float thru = pow(max(dot(-VIEW, normalize((VIEW_MATRIX * vec4(sun_vec, 0.)).xyz)), 0.), 4.);
	EMISSION += gc * thru * tip * .45 * (1. - night);
}
#include "res://shaders/toonlight.gdshaderinc"