shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, blend_add, fog_disabled, depth_draw_never;
// Light with nothing in it: brightest in the middle, gone before the edge.
uniform vec4 col : source_color = vec4(.3, .75, 1., 1.);
uniform float power = 1.2;
uniform float soft = 2.6;
uniform float amt = 1.0;
void fragment() {
	ALBEDO = col.rgb * power * amt * pow(max(dot(NORMAL, VIEW), 0.), soft);
}
