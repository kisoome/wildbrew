shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// A bubble of stubbornness: clear in the middle so you can see out, bright round the rim, ripples where it was hit,
// cracks as it wears down, and in the end it goes piece by piece.
uniform vec4 hot : source_color = vec4(1., .98, .88, 1.);
uniform vec4 mid : source_color = vec4(.45, .85, 1., 1.);
uniform vec4 deep : source_color = vec4(.08, .16, .42, 1.);
uniform vec4 weak : source_color = vec4(1., .42, .22, 1.);
uniform vec4 hits[4];      // where, and how long ago
uniform float left = 1.0;  // what it can still take
uniform float open = 1.0;
uniform float gone = 0.0;
uniform float seen = 0.0;  // 1 for somebody else's, which you do not have to look through
varying vec3 op;
vec3 h33(vec3 p) {
	p = fract(p * vec3(.1031, .1030, .0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}
// distance to the nearest edge between cells, and which cell this is
vec4 cells(vec3 p) {
	vec3 i = floor(p), f = fract(p), id = vec3(0.);
	float a = 9., b = 9.;
	for (int z = -1; z <= 1; z++) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec3 g = vec3(float(x), float(y), float(z));
		vec3 r = g + h33(i + g + 20.) - f;
		float d = length(r);
		if (d < a) { b = a; a = d; id = i + g; } else if (d < b) b = d;
	}
	return vec4(b - a, h33(id + 7.));
}
void vertex() { op = VERTEX; }
void fragment() {
	float rise = mix(-1.05, 1.1, open);
	if (op.y > rise) discard;
	vec4 c = cells(op * 2.6);
	if (c.y < gone) discard;
	float rim = 1. - max(dot(NORMAL, VIEW), 0.);
	float n = texture(noise_tex, op.xy * .22 + vec2(.03, -.07) * fx_time).r * .5 + texture(noise_tex, op.zy * .22 + vec2(-.05, -.05) * fx_time + .4).r * .5;
	float v = rim + (n - .5) * .55;
	float worn = 1. - left;
	vec3 body = mix(mid.rgb, weak.rgb, smoothstep(.35, .95, worn));
	vec3 col = body;
	float a = .05 + .16 * band(v, .52, .02) + .30 * band(v, .74, .02) + seen * (.26 + .20 * band(v, .40, .02));
	float shine = band(v, .90 - seen * .10, .02) * (1. - band(rim, .95, .01));
	col = mix(col, hot.rgb * 1.35, shine);
	a = max(a, shine * .92);
	float ink = band(rim, .955, .01);
	col = mix(col, deep.rgb, ink);
	a = max(a, ink * .85);
	float crack = (1. - smoothstep(.02, .055, c.x)) * band(worn * 1.2 - c.z * .9, .18, .03);
	col = mix(col, hot.rgb * 1.5, crack);
	a = max(a, crack * .85);
	for (int k = 0; k < 4; k++) {
		float age = hits[k].w;
		if (age < .7) {
			float d = acos(clamp(dot(normalize(op), hits[k].xyz), -1., 1.));
			float r = age * 3.6;
			float w = .20 * (1. - age / .7);
			float ring = band(d, r - w, .02) * (1. - band(d, r, .02));
			float spot = (1. - band(d + (n - .5) * .5, .55 * (1. - age * 3.), .03)) * step(age, .3);
			col = mix(col, hot.rgb * 1.5, max(ring, spot));
			a = max(a, max(ring * .85, spot * .8));
		}
	}
	float lip = band(op.y, rise - .10, .02) * step(open, .99);
	col = mix(col, hot.rgb * 1.6, lip);
	a = max(a, lip);
	ALBEDO = col;
	ALPHA = clamp(a, 0., 1.);
}
