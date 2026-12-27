shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
// Six bands of hard light that pour from one end to the other.
uniform float grow = 1.0;
uniform float fade = 0.0;
void fragment() {
	if (UV.y > grow) discard;
	vec3 c = COLOR.rgb;
	float w = UV2.x;                       // metres along the road
	float n = texture(noise_tex, vec2(UV.x * .5, w * .035 - fx_time * .12)).r;
	c = mix(c, c * 1.35 + .10, band(n, .56, .03));
	c = mix(c, vec3(1.35, 1.32, 1.25), band(n, .69, .02) * .85);
	vec2 g = vec2(UV.x * 14., w * 2.2);
	vec2 id = floor(g), f = fract(g) - .5;
	float tw = h21(id);
	float star = (1. - smoothstep(.0, .16, abs(f.x) * abs(f.y) * 26. + length(f) * .7)) * step(.93, tw) * max(0., sin(fx_time * 3. + tw * 60.));
	c += star * 1.6;
	float e = abs(UV.x - .5) * 2.;
	c = mix(c, vec3(1.5, 1.45, 1.3), band(e, .955, .01));
	float head = smoothstep(grow - .035, grow, UV.y) * step(grow, .999);
	c = mix(c, vec3(2.0), head);
	if (texture(noise_tex, vec2(UV.x, w * .05)).r < fade * 1.1) discard;
	ALBEDO = c * mix(1., .82, night);
}