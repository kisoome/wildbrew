shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float d = clamp(-land(wp.xz) * .5, 0., 1.);
	float ice = here(wp.xz) ? textureLod(pmap, wuv(wp.xz), 0.).g : 0.;
	VERTEX.y += (sin(wp.x * .35 + fx_time * 1.3) * .07 + sin(wp.z * .5 + fx_time * 1.7) * .06) * d * (1. - ice);
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.));
	POSITION.z = max(POSITION.z, 1e-7 * POSITION.w);      // the sea does not end where the eye does
}
#include "res://shaders/sea_look.gdshaderinc"
#include "res://shaders/toonlight.gdshaderinc"
