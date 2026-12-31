shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
// Woods on the horizon: a ball, a cone, an umbrella or a lump for every tree. INSTANCE_CUSTOM: its colour, and a number of its own.
varying vec3 c;
varying float up;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float d = distance(o.xz, cam_pos.xz);
	c = INSTANCE_CUSTOM.rgb;
	up = VERTEX.y;
	VERTEX *= mix(1., 1.45, smoothstep(1500., 3600., d));      // fewer of them are left out there
	if (d < 820. || o.y < -500.) VERTEX = vec3(0.);
}
void fragment() {
	vec3 q = c * mix(.72, 1.1, smoothstep(.2, .8, up));
	ALBEDO = q;
	vec3 amb = mix(vec3(.40, .43, .60), vec3(.22, .25, .5), night);
	EMISSION = q * mix(amb, mood.rgb * .8 + .1, mood.a * .6);
}
#include "res://shaders/toonlight.gdshaderinc"
