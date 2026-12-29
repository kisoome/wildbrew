shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
#include "res://shaders/common.gdshaderinc"
// A clean blue dome you can stand in: a thin veil, a soft shine towards the edge, and a bright line wherever it meets the world.
uniform sampler2D deep_ : hint_depth_texture, filter_nearest;
uniform vec4 col : source_color = vec4(.35, .82, 1., 1.);
uniform vec4 hot : source_color = vec4(.85, .98, 1., 1.);
uniform float amt = 1.0;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	float z = textureLod(deep_, SCREEN_UV, 0.).r;
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., z, 1.);
	float gap = -w.z / w.w + VERTEX.z;       // how far behind the dome the world is, along the view
	if (gap < 0.) discard;
	float f = 1. - abs(dot(normalize(NORMAL), VIEW));
	float line = 1. - smoothstep(.25, 1.7, gap);
	float ring = band(sin(op.y * 26. - fx_time * 1.6), .985, .006) * (1. - abs(op.y)) * .35;   // it hums
	float a = (FRONT_FACING ? .07 : .20) + .20 * smoothstep(.0, .8, 1. - abs(op.y)) + (FRONT_FACING ? .40 * band(f, .80, .03) + .25 * band(f, .62, .03) : .0);
	ALBEDO = mix(col.rgb, hot.rgb * 1.3, max(line, FRONT_FACING ? band(f, .88, .02) : 0.));
	ALPHA = clamp(max(a + ring, line * .9), 0., 1.) * amt;
}
