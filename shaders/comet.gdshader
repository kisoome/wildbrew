shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// Somebody's temper at full tilt: one flame, closed in front of the head, all the way round the body, run out to a point behind the feet.
// Goes on a tube one unit tall and one unit wide; everything else is in metres. UV.y 0 is in front.
uniform vec4 hot : source_color = vec4(1., 1., .8, 1.);
uniform vec4 col : source_color = vec4(1., .82, .2, 1.);
uniform vec4 deep : source_color = vec4(1., .5, .05, 1.);
uniform float len = 6.0;
uniform float wide = .62;
uniform float feet = 2.0;      // from here on there is nobody inside
uniform float amt = 1.0;
uniform float seed = 0.0;
uniform float along = 0.0;     // looked at from right behind
varying float s_;
varying float lk;
float flick(float a, float s, float T, float k) {
	float n = texture(noise_tex, vec2(a * k + seed, s * .11 - T * .62)).r;
	float m = texture(noise_tex, vec2(a * k * 2. - seed, s * .23 - T * 1.05)).r;
	return n * .65 + m * .35;
}
void vertex() {
	float s = pow(UV.y, 1.7) * len;
	float a = UV.x, T = fx_time;
	float nose = min(s / (wide * 1.9), 1.);
	float r = wide * sqrt(max(0., 1. - (1. - nose) * (1. - nose)));
	float back = clamp((s - feet * .62) / max(.1, len - feet * .62), 0., 1.);
	r *= pow(1. - back, 1.15) * (1. + .22 * sin(back * PI));
	// round and round without a seam
	float n = mix(flick(a, s, T, 2.), flick(a - 1., s, T, 2.), smoothstep(.85, 1., a)) - .5;
	lk = n;
	r *= 1. + n * 1.1 * smoothstep(.15, 1.2, s);
	vec2 d = normalize(VERTEX.xz + 1e-5);
	vec2 way = vec2(sin(s * 1.5 - T * 13. + seed * 5.), cos(s * 1.2 - T * 11.)) * .16 * back;      // the end of it wanders
	VERTEX = vec3(d.x * r + way.x, s, d.y * r + way.y);
	NORMAL = normalize(vec3(d.x, nose < 1. ? -(1. - nose) * 1.4 : .25 * back, d.y));
	s_ = s;
}
void fragment() {
	float T = fx_time, back = clamp((s_ - feet * .8) / max(.1, len - feet * .8), 0., 1.);
	float rim = 1. - abs(dot(normalize(NORMAL), VIEW));
	float n = texture(noise_tex, vec2(UV.x * 3. + seed, s_ * .16 - T * 1.15)).r - .5;
	float tail = smoothstep(.0, .22, back);
	float b = rim * (1. - .35 * tail) + n * .55 + tail * .42 + lk * .35;
	float lit = smoothstep(.36, .72, b);
	vec3 c = mix(deep.rgb, col.rgb, smoothstep(.30, .62, b));
	c = mix(c, hot.rgb * 1.3, smoothstep(.70, .92, b) * (1. - .6 * smoothstep(.45, 1., back)));
	ALBEDO = c * 1.08;
	float end = 1. - smoothstep(.62, .98, back + n * .35);
	float a = mix(.16, .10, tail) + lit * mix(.62, .72, tail);
	ALPHA = clamp(a * end * amt * mix(1., mix(.62, .30, tail), along), 0., 1.);
}
