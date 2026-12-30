shader_type spatial;
render_mode unshaded, shadows_disabled, depth_test_disabled, cull_disabled;
uniform float v = 1.0;
uniform vec4 col : source_color = vec4(1., .35, .35, 1.);
void vertex() { MODELVIEW_MATRIX = mat4(vec4(1., 0., 0., 0.), vec4(0., 1., 0., 0.), vec4(0., 0., 1., 0.), VIEW_MATRIX * MODEL_MATRIX[3]); }   // flat on the screen, wherever you look from
void fragment() {
	vec2 p = (UV - .5) * vec2(1.1, .13);
	float d = length(max(abs(p) - vec2(.485, 0.), 0.));
	if (d > .064) discard;
	ALBEDO = d > .044 ? vec3(.06, .03, .10) : (UV.x < v ? col.rgb * (UV.y < .45 ? 1.25 : .9) : vec3(.18, .12, .24));
}