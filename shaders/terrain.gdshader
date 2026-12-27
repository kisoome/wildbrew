shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/common.gdshaderinc"
varying vec3 wp;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	w.y = land(w.xz) + VERTEX.y; // skirts carry a negative Y
	wp = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
	NORMAL = land_n(w.xz, 1.);
}
void fragment() {
	vec3 n = land_n(wp.xz, .8);
	vec2 u = wuv(wp.xz);
	vec4 g = texture(cmap, u);
	vec4 p = texture(pmap, u);
	vec3 cliff = texture(kmap, u).rgb;
	float n1 = texture(noise_tex, wp.xz * .013).r;
	float n2 = texture(noise_tex, wp.xz * .09).r;
	float n3 = texture(noise_tex, wp.xz * .33 + wp.y * .1).r;
	vec3 grass = g.rgb * mix(.82, 1.14, band(n1, .5, .10)) * mix(.93, 1.06, band(n2, .52, .05));
	// layered rock bands for cliffs
	float sat = clamp((cliff.r - cliff.b) * 2.6, 0., 1.); // only the red canyon is layered
	vec3 bw = abs(n); bw.y = 0.; bw = pow(bw, vec3(4.)); bw /= bw.x + bw.z + .0001;
	// chiselled facets projected from the side, so steep walls never smear
	float r1 = texture(noise_tex, vec2(wp.z, wp.y * .55) * vec2(.034, .034)).r * bw.x + texture(noise_tex, vec2(wp.x, wp.y * .55) * .034 + .4).r * bw.z;
	float r2 = texture(noise_tex, vec2(wp.z, wp.y * .6) * .11).r * bw.x + texture(noise_tex, vec2(wp.x, wp.y * .6) * .11 + .7).r * bw.z;
	float ly = wp.y * .42 + n1 * 3.0 + r2 * .8;
	float st = fract(ly);
	vec3 rock = cliff * mix(.80 + .20 * band(r1, .47, .025) + .16 * band(r1 + (r2 - .5) * .35, .60, .02), .80 + .30 * band(st, .45, .04) + .12 * band(st, .85, .03), sat) * mix(.90, 1.08, band(r2, .52, .03));
	float steep = band(n.y + (n2 - .5) * .14, .76, .03);
	vec3 c = mix(rock, grass, steep);
	// dug earth
	float dn = p.b + (n2 - .5) * .45 * step(.02, p.b);
	float ds = fract(wp.y * .9 + n2 * .6);
	vec3 soil = mix(vec3(.20, .095, .055), vec3(.36, .19, .10), band(ds, .5, .05)) * mix(.85, 1.15, band(n3, .55, .05));
	soil = mix(soil, cliff * .8, band(ds, .86, .03) * .6);
	c = mix(c, soil, band(dn, .42, .05));
	// shoreline
	float wet = 1. - band(wp.y + n2 * .35, .55, .05);
	c = mix(c, mix(vec3(.80, .62, .36), c, mix(.85, .35, smoothstep(.12, .30, g.g))), wet * steep * (1. - band(p.b, .4, .05)));
	c *= mix(1., .62, 1. - smoothstep(-1.2, .12, wp.y));
	// blight
	float bl = band(p.a + (n2 - .5) * .5 * step(.02, p.a), .42, .04);
	c = mix(c, mix(vec3(.10, .035, .15), vec3(.24, .06, .28), band(n3 + n1 * .2, .6, .04)), bl);
	// volcanic ground: dark basalt with molten veins that breathe
	float vol = (1. - smoothstep(.07, .12, max(cliff.r, max(cliff.g, cliff.b)))) * (1. - band(p.g, .3, .1));
	float vn = abs(mix(texture(noise_tex, wp.xz * .021 + .31).r, r1, 1. - steep) - .5) + abs(n2 - .5) * .10 + (1. - smoothstep(.50, .62, texture(noise_tex, wp.xz * .0047 + .2).r)) * .06;
	float hotv = vol * (1. - smoothstep(.009, .012, vn));
	float warm = vol * (1. - smoothstep(.019, .024, vn));
	c = mix(c, c * mix(.62, 1.05, band(n2, .5, .03)), vol);
	c = mix(c, vec3(.42, .05, .02), warm);
	// scorch
	float sc = p.r + (n2 - .5) * .6 * step(.02, p.r);
	c = mix(c, c * .28 + vec3(.02, .012, .015), band(sc, .30, .06) * .75);
	c = mix(c, vec3(.025, .018, .024), band(sc, .60, .05));
	// snow keeps some blue in it, with wind-drawn drifts, so it never burns out to paper white
	float sn = smoothstep(.62, .78, min(c.r, min(c.g, c.b)));
	c = mix(c, c * mix(vec3(.47, .58, .80), vec3(.60, .69, .84), band(n1 + (n2 - .5) * .25, .48, .05)), sn);
	// frost
	float fr = p.g + (n2 - .5) * .55 * step(.02, p.g);
	float sp = band(n3, .60, .02);
	c = mix(c, mix(vec3(.38, .60, .84), vec3(.66, .80, .93), max(sp, band(fr, .75, .05))), band(fr, .36, .04));
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	vec3 amb = mix(vec3(.40, .43, .66), vec3(.22, .25, .52), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	EMISSION = c * amb * (.85 + .25 * n.y);
	EMISSION += vec3(.9, .1, .75) * bl * band(texture(noise_tex, wp.xz * .16 + vec2(fx_time * .01, 0.)).r, .66, .012) * (1.2 + sin(fx_time * 2. + n1 * 20.));
	EMISSION += (vec3(.55, .07, .02) * (warm - hotv) + vec3(1.25, .50, .09) * hotv) * (.85 + .3 * sin(fx_time * 1.3 + n1 * 30.));
	ROUGHNESS = 1.;
}
#include "res://shaders/toonlight.gdshaderinc"