shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// Wind wound into a ball: many thin streams, each racing round its own axis, inside something like glass.
uniform vec4 hot : source_color = vec4(1., 1., 1., 1.);
uniform vec4 mid : source_color = vec4(.35, .78, 1., 1.);
uniform vec4 deep : source_color = vec4(.08, .36, .95, 1.);
uniform float body = .5;       // how much of the glass shows between the streams
uniform float thick = 1.0;
uniform float rows = 4.0;
uniform float speed = 1.0;
uniform float core = 1.0;      // white heart
uniform float amt = 1.0;
uniform bool flat_ = false;    // all round one axis: a disc of it, when squashed
varying vec3 op;
void vertex() { op = normalize(VERTEX); }
float stream(vec3 p, vec3 a, float s, float sp) {
	a = normalize(a);
	vec3 u = normalize(cross(a, vec3(.31, .87, .22)));
	vec3 v = cross(a, u);
	float lon = atan(dot(p, v), dot(p, u)) / TAU + .5;
	float y = dot(p, a) + .05 * sin(lon * TAU * 2. + s * 5. + fx_time * 1.7);
	float row = y * rows + s * 3.1;
	float id = floor(row);
	float h = h21(vec2(id + 40., s * 17.3));
	float x = fract(lon + fx_time * sp * speed * (.7 + .6 * h) + h);
	float len = .45 + .45 * h;
	float taper = smoothstep(1. - len, .96, x) * (1. - smoothstep(.96, 1., x));
	float w = (.05 + .16 * h) * taper * thick * (1. - .5 * y * y);
	float d = abs(fract(row) - .5);
	float aa = fwidth(row) * 1.1 + .004;
	return smoothstep(w + aa, w - aa, d) * step(.002, w) * clamp(w * 30., 0., 1.);
}
void fragment() {
	float f = clamp(1. - dot(normalize(NORMAL), VIEW), 0., 1.);
	float s = 0.;
	s = max(s, stream(op, vec3(.1, 1., .2), .13, 1.7));
	if (!flat_) {
	s = max(s, stream(op, vec3(1., .35, .1), .37, -2.1));
	s = max(s, stream(op, vec3(-.5, .4, 1.), .59, 1.9));
	s = max(s, stream(op, vec3(-.9, .8, -.4), .83, -1.5));
	s = max(s, stream(op, vec3(.4, -.6, .9), .71, 2.4) * .8);
	} else s = max(s, stream(op, vec3(.01, 1., 0.), .77, 2.9));
	float rim = band(f, .62, .10);
	vec3 c = mix(deep.rgb, mid.rgb, clamp(1. - f * 1.1, 0., 1.));
	c = mix(c, mid.rgb * 1.05, rim);
	float heart = smoothstep(.34, .02, f) * core;
	c = mix(c, hot.rgb * 1.05, heart * .85);
	c = mix(c, hot.rgb * 1.08, s);
	ALBEDO = c;
	ALPHA = clamp(max(max(s, heart), body * (.55 + .45 * rim)) * amt, 0., 1.);
}
