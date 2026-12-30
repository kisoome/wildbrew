shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://shaders/horde.gdshaderinc"
// outline.gdshader for a crowd
uniform float width = .0035;
uniform float max_w = .05;
uniform vec4 col : source_color = vec4(.10, .06, .16, 1.);
varying float vis;
void vertex() {
	stand(VERTEX, NORMAL, INSTANCE_CUSTOM.x, CUSTOM0, CUSTOM1);
	vec4 v = VIEW_MATRIX * vec4(VERTEX, 1.);
	float d = -v.z;
	vec3 n = normalize(mat3(VIEW_MATRIX) * NORMAL);
	v.xyz += n * min(width * d, max_w);
	vis = length(v.xyz);
	POSITION = d > 70. || CUSTOM2.w < .5 ? vec4(0., 0., -2., 1.) : PROJECTION_MATRIX * v;
}
void fragment() {
	if (vis > 70. || vis < 1.1) discard;
	ALBEDO = col.rgb;
}
