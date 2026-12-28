shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/rune.gdshaderinc"
// A seal hanging in the air, any size, any way up.
uniform vec4 col : source_color = vec4(.4, .8, 1., 1.);
uniform vec4 hot : source_color = vec4(.9, 1., 1., 1.);
uniform float amt = 1.0;
uniform float spin = .5;
uniform float letters = 22.0;
uniform float star = 0.0;
uniform float width = .011;
void fragment() {
	vec2 q = (UV - .5) * 2.;
	float r = length(q);
	if (r > 1.) discard;
	float a = seal(q, fx_time * spin, letters, width);
	if (star > 0.) {
		for (int i = 0; i < 2; i++) {
			float t = atan(q.y, q.x) - fx_time * spin * (i == 0 ? .6 : -.6) + float(i) * 1.0472;
			float s = abs(mod(t, 2.0944) - 1.0472);
			a = max(a, (1. - smoothstep(width * .7, width * 1.2, abs(r * cos(s) - .30))) * step(r, .61));
		}
	}
	float open = smoothstep(0., 1., amt * 1.35 - r * .35);
	float glow = .10 * smoothstep(1., .55, r);
	a = max(a, glow) * open;
	if (a < .01) discard;
	ALBEDO = mix(col.rgb, hot.rgb * 1.35, smoothstep(.5, 1., a) * .7);
	ALPHA = clamp(a, 0., 1.);
}
