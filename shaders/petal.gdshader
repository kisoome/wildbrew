shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// One petal of a very large flower made of light. UV.x across, UV.y from the heart to the tip.
uniform vec4 col : source_color = vec4(1., .42, .72, 1.);
uniform vec4 hot : source_color = vec4(1., .86, .96, 1.);
uniform float open = 1.0;
uniform float gone = 0.0;
uniform float hit = 9.0;     // seconds since something struck it
void fragment() {
	float x = abs(UV.x - .5) * 2., y = UV.y;
	float vein = 1. - smoothstep(.0, .09, abs(fract(x * 2.6 + y * 1.3) - .5));
	float rim = smoothstep(.74, .97, max(x, smoothstep(.80, 1.0, y)));
	float n = texture(noise_tex, UV * vec2(.8, .6) + fx_time * .03).r;
	float a = .20 + .22 * y + rim * .62 + vein * .12 + (1. - smoothstep(0., .10, x)) * .22;
	vec3 c = mix(col.rgb, hot.rgb * 1.35, clamp(rim + vein * .35 + (1. - smoothstep(0., .06, x)) * .5, 0., 1.));
	float w = (1. - smoothstep(0., .16, abs(y - hit * 2.6))) * (1. - smoothstep(.25, .6, hit));
	c = mix(c, vec3(1.7), w);
	a = max(a, w * .9);
	if (y > open * 1.05) discard;
	if (n < gone * 1.1 - .1) discard;
	ALBEDO = c;
	ALPHA = clamp(a, 0., 1.) * (1. - gone * .5);
}
