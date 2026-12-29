shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// Somebody's temper, showing: a crown of flames licking up round them, clear in the middle so you can see who it is.
// Goes on an open tube: UV.x around, UV.y from the feet to the tips.
uniform vec4 hot : source_color = vec4(1., 1., .8, 1.);
uniform vec4 col : source_color = vec4(1., .82, .2, 1.);
uniform vec4 deep : source_color = vec4(1., .5, .05, 1.);
uniform float amt = 1.0;
uniform float pace = 1.0;
uniform float seed = 0.0;
uniform float tongues = 9.0;
void vertex() {
	float a = UV.x;
	float n = texture(noise_tex, vec2(a + seed, UV.y * .35 - fx_time * .8 * pace)).r - .5;
	VERTEX.xz *= 1. + n * .55 * smoothstep(.1, .8, UV.y);
	NORMAL = normalize(vec3(VERTEX.x, 0., VERTEX.z));
}
void fragment() {
	float y = UV.y;
	float sway = texture(noise_tex, vec2(UV.x * 2. + seed, y * .45 - fx_time * 1.1 * pace)).r - .5;
	float q = UV.x * tongues + sway * 1.5 * y;
	float who = mod(floor(q), tongues);
	float x = abs(fract(q) - .5) * 2.;
	float tall = .52 + .46 * texture(noise_tex, vec2(who * .137 + seed, fx_time * .42 * pace)).r + .12 * sin(who * 2.4 + fx_time * 7. * pace);
	float v = 1. - y / tall - x * .50 * smoothstep(.12, .60, y) + sway * .25;   // how deep inside its tongue
	float f = 1. - abs(dot(normalize(NORMAL), VIEW));
	float show = max(band(f + sway * .5, .47, .03), band(y + sway * .4, .52, .03));
	vec3 c = mix(deep.rgb, col.rgb, band(v, .10, .02));
	c = mix(c, hot.rgb * 1.35, band(v * f + (y - .5) * .1, .26, .03));
	ALBEDO = c;
	ALPHA = clamp((show * .82 + .10) * band(v, .02, .015) * smoothstep(0., .05, y) * amt, 0., 1.);
}
