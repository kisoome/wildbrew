shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
// Fire on its way from somebody's mouth to the ball. UV.x around, UV.y along it.
uniform vec4 hot : source_color = vec4(1., .95, .62, 1.);
uniform vec4 mid : source_color = vec4(1., .72, .14, 1.);
uniform vec4 low : source_color = vec4(1., .42, .05, 1.);
uniform vec4 edge : source_color = vec4(.80, .13, .03, 1.);
uniform float len = 4.0;
uniform float gone = 0.0;
void vertex() {
	float n = textureLod(noise_tex, vec2(UV.x * 1.0, UV.y * len * .16 - fx_time * 1.5), 0.).r - .45;
	VERTEX += NORMAL * n * COLOR.r * 1.1;
}
void fragment() {
	float f = abs(dot(NORMAL, VIEW));
	float n = texture(noise_tex, vec2(UV.x * 2., UV.y * len * .12 - fx_time * 1.9)).r;
	float n2 = texture(noise_tex, vec2(UV.x * 4. + .3, UV.y * len * .25 - fx_time * 2.7)).r;
	float v = f * .85 + (n - .5) * 1.2 + (n2 - .5) * .6 - gone + .10 * (1. - UV.y);
	if (v < .06) discard;
	vec3 c = mix(edge.rgb, low.rgb, band(v, .22, .03));
	c = mix(c, mid.rgb, band(v, .46, .03));
	ALBEDO = mix(c, hot.rgb * 1.08, band(v, .74, .03));
}
