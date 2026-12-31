shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
// A black cable. Never thinner on the screen than one can see, however far out it is.
uniform float thick = .024;
uniform float least = .0019;
varying vec3 wn;
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0., 0., VERTEX.z, 1.)).xyz;
	float r = max(thick, distance(c, CAMERA_POSITION_WORLD) * least);
	vec3 o = normalize(MODEL_MATRIX[0].xyz) * VERTEX.x + normalize(MODEL_MATRIX[1].xyz) * VERTEX.y;
	wn = o;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(c + o * r, 1.)).xyz;
}
void fragment() {
	float l = band(dot(normalize(wn), normalize(sun_vec + vec3(0., .5, 0.))), .05, .08);
	vec3 c = mix(vec3(.008, .008, .012), vec3(.05, .052, .065), l);
	ALBEDO = mix(c, mood.rgb * dot(c, vec3(.5)), mood.a * .6);
}
