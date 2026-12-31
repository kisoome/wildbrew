shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/lava_look.gdshaderinc"
// a lake of lava too far away to move
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	if (max(abs(wp.x - pool_at.x), abs(wp.z - pool_at.z)) < 232.) discard;
	float a = here(wp.xz) ? textureLod(lavamap, wuv(wp.xz), 0.).a : wp.y - land(wp.xz);
	if (a < .03) discard;
	ALBEDO = lava(wp, vec2(0.), a, vec3(0., 1., 0.), normalize(cam_pos - wp), length(cam_pos - wp));
}
