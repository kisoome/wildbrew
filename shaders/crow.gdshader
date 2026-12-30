shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
// Black, with a little blue in it where the light catches. UV.x is how far out along the wing
void vertex() {
	float b = sin(fx_time * (17. + INSTANCE_CUSTOM.y * 7.) + INSTANCE_CUSTOM.x * 6.28);
	VERTEX.y += UV.x * (b * .52 + .10) + UV.x * UV.x * b * .16;
	VERTEX.x *= 1. - UV.x * abs(b) * .16;
}
void fragment() {
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	float k = band(abs(dot(n, normalize(vec3(.3, .8, .4)))), .72, .03);
	ALBEDO = mix(vec3(.012, .010, .020), vec3(.055, .060, .125), k);
}
