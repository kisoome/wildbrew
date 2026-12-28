shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, fog_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// The standing edge of a blast: a clean lip of light at the ground, brushed out upwards.
uniform vec4 col : source_color = vec4(.6, .9, 1., 1.);
uniform vec4 hot : source_color = vec4(1.);
uniform float prog = 0.0;
void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 6., UV.y * .22 - fx_time * .5)).r;
	float k = 1. - UV.y;
	float a = k * k * smoothstep(.10, .75, n + k * .35) * (1. - prog) * (1. - prog);
	ALBEDO = mix(col.rgb, hot.rgb, k * k * k * .7) * a * 1.25;
}
