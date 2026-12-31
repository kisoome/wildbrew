shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, depth_draw_never, cull_back;
#include "res://shaders/common.gdshaderinc"
// Rain under a cloud, seen from where it does not rain: grey bands hanging down, thicker here and thinner there, that fade before they touch the ground
uniform vec3 col : source_color = vec3(.5, .58, .68);
uniform float flake = 0.;
instance uniform float amount = 0.;
instance uniform vec4 around = vec4(0., 0., 600., 0.);
varying vec3 wp;
varying float up;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	up = VERTEX.y + .5;
}
void fragment() {
	vec2 n = normalize(wp.xz - around.xy), v = normalize(CAMERA_POSITION_WORLD.xz - wp.xz);
	float deep = max(dot(n, v), 0.);      // how much of it one looks through
	float g = UV.x + around.w * .013;
	float lean = up * .05;
	float bands = texture(noise_tex, vec2((g + lean) * 2., up * .10 + fx_time * .006)).r;
	float fine = texture(noise_tex, vec2((g + lean) * 9., up * mix(.22, .9, flake) + fx_time * mix(.16, .03, flake))).r;
	float a = smoothstep(.02, .85, deep) * mix(.25, 1., smoothstep(.32, .66, bands)) * mix(.70, 1.12, fine);
	a *= smoothstep(1., .86, up) * mix(.55, 1., up) * smoothstep(0., .22, wp.y - land(wp.xz) > 0. ? up + (bands - .5) * .3 : 0.);
	float d = distance(CAMERA_POSITION_WORLD, wp);
	a *= smoothstep(40., 420., d) * smoothstep(3300., 2300., d) * amount;
	vec3 c = mix(col, haze.rgb, .25 + .45 * smoothstep(400., 2600., d)) * mix(vec3(1.), vec3(.62, .64, .80), night);
	ALBEDO = c + vec3(.3, .35, .55) * weather.w * .5;
	ALPHA = clamp(a * 1.05, 0., .92);
}
