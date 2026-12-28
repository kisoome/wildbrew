shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float d = clamp(-land(wp.xz) * .5, 0., 1.);
	float ice = textureLod(pmap, wuv(wp.xz), 0.).g;
	VERTEX.y += (sin(wp.x * .35 + fx_time * 1.3) * .07 + sin(wp.z * .5 + fx_time * 1.7) * .06) * d * (1. - ice);
}
#include "res://shaders/sea_look.gdshaderinc"
#include "res://shaders/toonlight.gdshaderinc"
