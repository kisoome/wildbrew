shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
// What is behind the Last Door: a long stair of dark, turning, with stars at the bottom.
void fragment() {
	vec2 q = (UV - .5) * 2.;
	float d = length(q);
	float t = fx_time;
	float a = atan(q.y, q.x);
	float n0 = texture(noise_tex, vec2(cos(a), sin(a)) * .22 + d * .1 + t * .01).r;
	if (d > .93 + (n0 - .5) * .12) discard;
	float depth = 1. / (d + .12);
	float tw = a + depth * 1.1 - t * .35;
	vec2 dir = vec2(cos(tw), sin(tw));
	float n = texture(noise_tex, dir * .30 + depth * .16 - t * .05).r;
	float n2 = texture(noise_tex, dir * .62 - depth * .22 + t * .07).r;
	float v = n * .65 + n2 * .35 + (d - .5) * .38;
	vec3 c = mix(vec3(.030, .010, .085), vec3(.17, .05, .42), band(v, .42, .03));
	c = mix(c, vec3(.42, .15, .86), band(v, .56, .025));
	c = mix(c, vec3(.90, .52, 1.12), band(v, .69, .025));
	vec2 cell = floor(q * 17.);
	vec2 f = fract(q * 17.) - .5;
	float h = h21(cell + 3.);
	c += vec3(1.3, 1.2, 1.6) * step(.90, h) * smoothstep(.20, .03, length(f)) * smoothstep(.62, .2, d) * (.6 + .4 * sin(t * 2.4 + h * 80.));
	c = mix(c, vec3(1.7, 1.25, 1.9), band(d + (n0 - .5) * .10, .88, .015));
	ALBEDO = c;
}
