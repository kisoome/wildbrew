shader_type spatial;
render_mode unshaded, shadows_disabled, cull_front, depth_draw_never, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// Everything there is to know, all at once: a black sky, a bright ring round a hole, and torn white paint across it.
uniform float amt = 1.0;
uniform float deck = 0.0;
varying vec3 op;
float n3(vec3 p) { return texture(noise_tex, p.xy).r * .5 + texture(noise_tex, p.zy + .37).r * .5; }
float cell(vec2 p, float dens) {
	vec2 i = floor(p), f = fract(p) - .5;
	vec2 r = fract(sin(vec2(dot(i, vec2(127.1, 311.7)), dot(i, vec2(269.5, 183.3)))) * 43758.5);
	float d = length(f - (r - .5) * .7);
	return step(r.x, dens) * smoothstep(.09 * r.y + .02, .0, d);
}
void vertex() { op = VERTEX; }
void fragment() {
	vec3 n = normalize(op);
	float a = atan(n.x, n.z), e = asin(clamp(n.y, -1., 1.));
	vec3 col = vec3(.008, .012, .035);
	float neb = n3(n * .28 + vec3(fx_time * .004)) + .5 * n3(n * .75 - fx_time * .003);
	col += vec3(.05, .13, .36) * smoothstep(.70, 1.05, neb) + vec3(.22, .10, .34) * smoothstep(.86, 1.15, neb);
	vec2 uv = vec2(a * 4., e * 5.);
	col += vec3(1.2, 1.3, 1.5) * (cell(uv * 3., .35) + cell(uv * 7. + 3., .30) * .7);
	// the hole, and what goes round it
	vec3 at = normalize(vec3(0., .34, -1.));
	float d = acos(clamp(dot(n, at), -1., 1.));
	float ang = atan(dot(n, normalize(cross(at, vec3(0., 1., 0.)))), n.y - at.y * dot(n, at));
	float w = n3(vec3(cos(ang), sin(ang), 1.) * .35 + vec3(d * 1.2 - fx_time * .05));
	float ring = smoothstep(.40, .43, d) * (1. - smoothstep(.45, .74 + w * .3, d));
	col = mix(col, mix(vec3(.30, .55, 1.3), vec3(1.7, 1.65, 1.5), smoothstep(.62, .43, d)), ring * (.55 + .45 * step(.46, w)));
	col *= smoothstep(.385, .405, d);
	// white, thrown at it
	float p = n3(vec3(a * .16, e * .42, .3) + vec3(0., fx_time * .006, 0.)) + .30 * n3(n * 2.1);
	float band_ = 1. - smoothstep(.10, .62, abs(e + .16 + .10 * sin(a * 2. + 1.)));
	float paint = band(p * .77 + band_ * .30, .72, .008) * smoothstep(.50, .62, d);
	float rim = band(p * .77 + band_ * .30, .69, .008) * smoothstep(.50, .62, d);
	col = mix(col, vec3(.10, .30, .85), rim * .8);
	col = mix(col, vec3(1.25, 1.3, 1.4), paint);
	ALBEDO = col;
	ALPHA = clamp(amt * 1.4, 0., 1.);
}
