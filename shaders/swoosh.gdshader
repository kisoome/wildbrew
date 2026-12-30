shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// What a blade leaves in the air. UV.x: how long ago (0 now, 1 gone), UV.y: from the hand (0) to the point (1).
uniform float amt = .34;
uniform vec4 col : source_color = vec4(.93, .97, 1., 1.);
void fragment() {
	float n = texture(noise_tex, vec2(UV.x * .35 + UV2.x, UV.y * 1.6 + UV2.x)).r;      // drawn out along the swing
	float old = pow(1. - UV.x, 1.4);
	float in_ = smoothstep(.0, .55, UV.y - UV.x * .35);
	float a = old * in_ * mix(.45, 1., smoothstep(.40, .62, n)) * amt;
	a += old * smoothstep(.90, .98, UV.y) * smoothstep(1.005, .985, UV.y) * amt * 1.1;      // the edge itself
	ALBEDO = col.rgb;
	ALPHA = clamp(a, 0., .8);
}
