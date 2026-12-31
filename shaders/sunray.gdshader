shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// Sunlight one can see: soft at the rim, gone before it reaches the ground, and dust in it
uniform float amt = 0.;
uniform float seed = 0.;
uniform vec4 col : source_color = vec4(1., .92, .66, 1.);
varying float y;
varying vec3 wp;
void vertex() { y = VERTEX.y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float f = pow(abs(dot(NORMAL, VIEW)), 2.2);
	float n = texture(noise_tex, vec2(wp.x + wp.z, wp.y * .12) * .02 + vec2(seed, -fx_time * .01)).r;
	ALBEDO = col.rgb * mix(1., .5, night);
	ALPHA = f * amt * mix(.10, .30, n) * smoothstep(0., .10, y) * (1. - .5 * y);
}
