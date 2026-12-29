shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#define LAVA
#define FLUID lavamap
#include "res://shaders/fluid.gdshaderinc"
#include "res://shaders/lava_look.gdshaderinc"
void fragment() {
	if (step_ > 1.5 && max(abs(wp.x - pool_at.x), abs(wp.z - pool_at.z)) < 86.) discard;
	if (bare > .02) discard;
	vec4 fl = texture(lavamap, wuv(wp.xz));
	float d = wp.y - texture(bedmap, wuv(wp.xz)).r;
	wet_(wp, fl, d);
	if (fl.a < .03 || d < -.4 || d > fl.a + .4 + .1 * step_ + length(fl.xy) * .5) discard;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz);
	ALBEDO = lava(wp, fl.xy, fl.a, n.y < 0. ? -n : n, normalize(cam_pos - wp), length(cam_pos - wp));
}
