shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
// The golden flames round somebody far off who is only a place in a crowd: a flat piece that streams the way they are not going
uniform sampler2D state_tex : filter_nearest, repeat_disable;
uniform float now_ = 0.0;
varying float own;
varying float quick;
void vertex() {
	int s = int(INSTANCE_CUSTOM.x + .5);
	ivec2 o = ivec2((s % 64) * 5, s / 64);
	vec4 a = texelFetch(state_tex, o, 0), b = texelFetch(state_tex, o + ivec2(1, 0), 0), c = texelFetch(state_tex, o + ivec2(2, 0), 0);
	vec3 p = mix(a.xyz, b.xyz, clamp((now_ - a.w) / max(b.w, .001), 0., 1.4)) + vec3(0., .92 * c.z, 0.);
	vec3 v = (b.xyz - a.xyz) / max(b.w, .001);
	float sp = length(v);
	quick = clamp((sp - 5.) / 14., 0., 1.);
	vec3 f = normalize(mix(vec3(0., 1., 0.), -v / max(sp, .01), quick) + vec3(0., .001, 0.));
	vec3 e = CAMERA_POSITION_WORLD - p;
	vec3 r = normalize(cross(f, e) + vec3(1e-4, 0., 0.));
	float L = mix(3.1, 3.6 + min(6., sp * .06), quick);
	own = fract(float(s) * .618);
	VERTEX = c.z < .01 ? vec3(0., -9999., 0.) : p + (f * (VERTEX.y * L - 1.05) + r * VERTEX.x * 1.75) * c.z + normalize(e) * -.25;
	UV = vec2(VERTEX.x, 0.);
	NORMAL = normalize(e);
	UV = vec2(float(VERTEX_ID == 1 || VERTEX_ID == 2), float(VERTEX_ID > 1));
}
void fragment() {
	float y = UV.y, x = UV.x * 2. - 1.;
	float sway = texture(noise_tex, vec2(x * .3 + own, y * .45 - fx_time * 1.1)).r - .5;
	float w = (.58 + .42 * sin(min(y * 3.2, 1.) * 1.57)) * pow(max(1. - smoothstep(.22, 1.05, y), 0.), .85) + sway * .35 * y;
	float q = abs(x) / max(w, .001);
	float tip = .55 + .40 * texture(noise_tex, vec2(floor(x * 3.5 + sway) * .137 + own, fx_time * .42)).r;
	float in_ = band(1. - q, .04, .03) * band(tip - y + (1. - abs(fract(x * 3.5 + sway) - .5) * 2.) * .28, .10, .03);
	float rim = max(band(q + sway * .5, .62, .04), band(y + sway * .4, .55, .04));
	vec3 c = mix(vec3(1., .33, .012), vec3(1., .69, .042), band(1. - q, .16, .03));
	c = mix(c, vec3(1.35, 1.31, .84), band((1. - q) * rim, .30, .04));
	ALBEDO = c;
	ALPHA = clamp((rim * .72 + .10) * in_ * smoothstep(0., .05, y), 0., 1.);
}
