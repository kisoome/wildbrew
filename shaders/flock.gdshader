shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
// birds far away: two wings and nothing else. UV.x is how far out along the wing, INSTANCE_CUSTOM.x the beat
void vertex() {
	float b = sin(fx_time * (7. + INSTANCE_CUSTOM.y * 2.) + INSTANCE_CUSTOM.x * 6.28) * smoothstep(-.5, .4, sin(fx_time * .6 + INSTANCE_CUSTOM.x * 9.));
	VERTEX.y += UV.x * UV.x * (b * .8 + .18);
}
void fragment() {
	vec3 c = mix(vec3(.93, .95, 1.), vec3(.30, .34, .48), step(.62, UV.x));
	ALBEDO = mix(c, c * vec3(.16, .18, .34), night) * (FRONT_FACING ? 1. : .72);
}
