shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// What comes out between two hands held in a triangle: light with corners, that gets as wide as it likes on the way.
uniform vec4 hot : source_color = vec4(1.);
uniform vec4 mid : source_color = vec4(1., .86, .3, 1.);
uniform float len = 10.0;
uniform float small = .05;   // how narrow it starts, against how wide it ends
uniform float u = 0.0;       // 0 just let go .. 1 gone
uniform float veil = 0.0;
varying float al;
void vertex() {
	al = VERTEX.y;
	float w = mix(small, 1., pow(al, .85));
	VERTEX.xz *= w * (1. + .03 * sin(al * 30. - fx_time * 60.)) * (1. - .55 * smoothstep(.45, 1., u));
}
void fragment() {
	float x = abs(UV.x - .5) * 2.;      // across one face
	float run = texture(noise_tex, vec2(UV.x * 1.3, al * len * .010 - fx_time * 2.6)).r;
	float fine = texture(noise_tex, vec2(UV.x * 4., al * len * .02 - fx_time * 4.4)).r;
	float front = smoothstep(0., .10, u) ;
	float head = 1. - smoothstep(front - .02, front + .02, al * .98);
	float corner = smoothstep(.93, 1., x);
	float tail = smoothstep(.35, 1., u);
	float body = smoothstep(tail - .05, tail + .30, run * .55 + fine * .45);
	ALBEDO = mix(mid.rgb * (1. + .5 * fine), hot.rgb * 1.5, max(corner, smoothstep(.45, .75, run) * (1. - veil)));
	ALPHA = head * body * mix(.62 + .38 * corner, (.20 + .16 * corner) * (1. - smoothstep(.35, .95, al)), veil) * (1. - smoothstep(.8, 1., u));
}
