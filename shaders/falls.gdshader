shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, shadows_disabled, unshaded;
#include "res://shaders/common.gdshaderinc"
// UV.x across, UV.y metres along the fall
uniform float len = 30.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	VERTEX += NORMAL * (texture(noise_tex, vec2(UV.x * .6, UV.y * .05 - fx_time * .55)).r - .5) * .7;
}
void fragment() {
	float x = UV.x * 2. - 1.;
	float a = texture(noise_tex, vec2(UV.x * .55, UV.y * .028 - fx_time * .42)).r;
	float b = texture(noise_tex, vec2(UV.x * 1.7 + .3, UV.y * .045 - fx_time * .75)).r;
	float edge = abs(x) + (a - .5) * .75;
	if (edge > .93) discard;
	float white = band(a * .55 + b * .6, .60, .02) + band(edge, .74, .03) + band(UV.y + (a - .5) * 12., len - 4., 1.) + (1. - band(UV.y + (b - .5) * 3., 1.4, .3));
	vec3 c = mix(vec3(.16, .48, .66), vec3(.36, .72, .84), band(b, .5, .03));
	c = mix(c, vec3(.92, .97, 1.), clamp(white, 0., 1.));
	c *= mix(1., .34, night);
	ALBEDO = mix(c, c * mood.rgb * 1.4, mood.a * .6);
	ALPHA = .93;
}