shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, fog_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// A ring of pushed air, brushed on: hard on the outside, nothing on the inside.
uniform vec4 col : source_color = vec4(.6, .9, 1., 1.);
uniform float power = 1.3;
uniform float wide = .28;
uniform float amt = 1.0;
void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p), a = atan(p.y, p.x) * .15915;
	float n = texture(noise_tex, vec2(a * 3., r * .25 - fx_time * .5)).r;
	float k = clamp((r - 1. + wide) / wide, 0., 1.);
	ALBEDO = col.rgb * power * amt * k * k * (1. - smoothstep(.965, .995, r)) * smoothstep(.12, .62, n + k * .28);
}
