shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// Somebody's temper, on fire: flames that start round the feet, swell past the shoulders and run off to points.
// Goes on a closed-off tube one unit tall: UV.x around, UV.y along it. The flow always goes from UV.y 0 to 1.
uniform vec4 hot : source_color = vec4(1., 1., .8, 1.);
uniform vec4 col : source_color = vec4(1., .82, .2, 1.);
uniform vec4 deep : source_color = vec4(1., .5, .05, 1.);
uniform float amt = 1.0;
uniform float pace = 1.0;
uniform float seed = 0.0;
uniform float tongues = 7.0;
uniform float along = 0.0;     // looked at from right behind
uniform float rush = 0.0;      // how fast they are going: 0 standing, 1 flat out
varying float lickv;
float lick(float a, float y, float T, float k) {      // tongues that climb, open outwards and let go in a point
	float id = floor(a * k);
	float h = fract(sin(id * 12.98 + seed * 31.) * 437.58);
	float across = 1. - abs(fract(a * k) - .5) * 2.;
	float s = fract(y * (1.9 + h * .5) - T * (1.35 + .5 * h) + h);
	return s * s * smoothstep(1., .82, s) * smoothstep(0., .8, across);
}
void vertex() {
	float a = UV.x, y = UV.y, T = fx_time * pace;
	float l = lick(a, y, T, tongues) + .6 * lick(a + .043, y + .3, T * 1.2, tongues * 2. - 1.);
	float n = texture(noise_tex, vec2(a * 2. - seed, y * .35 - T * .9)).r - .5;
	lickv = l;
	float on = smoothstep(.04, .25, y);
	VERTEX.xz *= 1. + (l * mix(.62, .50, rush) + n * .35) * on;
	VERTEX.xz += vec2(sin(y * 6. - T * 8. + seed * 5.), cos(y * 5. - T * 7.)) * .10 * y * y;      // the top of it wanders
	VERTEX.y += l * .10 * on;
	NORMAL = normalize(vec3(VERTEX.x, .30 * length(VERTEX.xz), VERTEX.z));
}
void fragment() {
	float y = UV.y, T = fx_time * pace;
	float f = 1. - abs(dot(normalize(NORMAL), VIEW));      // the rim of it is where it shows
	float n = texture(noise_tex, vec2(UV.x * 4. + seed, y * .45 - T * 1.1)).r;
	float over = smoothstep(.42, .75, y);      // above the head there is nobody to see through it
	float body = f + (n - .5) * .5 + over * .30 + lickv * .12 - along * .42;
	float lit = smoothstep(.60, .68, body);
	float core = smoothstep(.80, .87, body - .22 * over);
	vec3 c = mix(deep.rgb, col.rgb, smoothstep(.62, .76, body - .15 * over));
	c = mix(c, hot.rgb * 1.35, core);
	float tip = 1. - smoothstep(.78, .97, y + (n - .5) * .3);
	ALBEDO = c * 1.1;
	ALPHA = clamp((lit * .80 + .05 + .10 * over) * tip * smoothstep(0., .07, y) * amt, 0., 1.);
}
