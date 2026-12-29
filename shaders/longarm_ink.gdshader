shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://shaders/longarm.gdshaderinc"
uniform vec4 col : source_color = vec4(.10, .06, .16, 1.);
void vertex() {
	vec3 v = VERTEX, n = NORMAL;
	bend(v, n, UV.x * TAU, UV.y, 0.);
	float g = min(.0035 * distance(v, CAMERA_POSITION_WORLD), .05);
	bend(VERTEX, NORMAL, UV.x * TAU, UV.y, g);
}
void fragment() { ALBEDO = col.rgb; }
