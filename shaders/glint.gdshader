shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_add, fog_disabled, depth_draw_never;
// soft halo plus a slowly turning star, so herbs can be spotted from across a field
uniform vec4 col : source_color = vec4(1.);
uniform float amt = .5;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1., 0., 0., 0.), vec4(0., 1., 0., 0.), vec4(0., 0., 1., 0.), MODEL_MATRIX[3]);
	VERTEX *= length(MODEL_MATRIX[0].xyz);
}
void fragment() {
	vec2 p = UV * 2. - 1.;
	float d = length(p);
	float halo = pow(max(1. - d, 0.), 2.2) * .55;
	vec2 s = p - vec2(.0, -.34);
	float a = TIME * .9;
	s = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * s * (4.2 - 1.1 * sin(TIME * 3.));
	float star = 1. - smoothstep(.85, 1., pow(abs(s.x), .5) + pow(abs(s.y), .5));
	ALBEDO = mix(col.rgb, vec3(1.), star * .7);
	ALPHA = clamp(halo * amt + star * .9, 0., 1.);
}