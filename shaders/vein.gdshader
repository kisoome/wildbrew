shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
// Heat that comes through at the edges of an arm that is doing more than arms are for. Laid over whatever is there
uniform vec4 col : source_color = vec4(1., .42, .10, 1.);
uniform float amt = 0.;
varying vec3 p;
void vertex() {
	p = VERTEX;
	VERTEX += NORMAL * .0015;
}
void fragment() {
	float f = 1. - clamp(dot(NORMAL, VIEW), 0., 1.);
	float n = texture(noise_tex, vec2(p.x + p.z, p.y) * 1.3 + vec2(0., -fx_time * .35)).r;
	float beat = .80 + .20 * sin(fx_time * 9.);
	float rim = smoothstep(.30, .85, f + (n - .5) * .5);
	float seam = 1. - smoothstep(.0, .045, abs(n - .5));      // thin lines where it has opened
	ALBEDO = (col.rgb * rim * .95 + mix(col.rgb, vec3(1., .85, .5), .5) * seam * .8) * amt * beat;
}
