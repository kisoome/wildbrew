shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform float width = .0035;
uniform float max_w = .05;
uniform vec4 col : source_color = vec4(.10, .06, .16, 1.);
uniform float dissolve = 0.0;
varying float vis;
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	float d = -v.z;
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	v.xyz += n * min(width * d, max_w);
	vis = length(v.xyz);
	POSITION = d > 70. ? vec4(0., 0., -2., 1.) : PROJECTION_MATRIX * v;
}
void fragment() {
	if (dissolve > .02 || vis > 70. || vis < 1.1) discard; // never show a hull from the inside
	ALBEDO = col.rgb;
}