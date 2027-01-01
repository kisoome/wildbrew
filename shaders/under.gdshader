shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, blend_premul_alpha;
#include "res://shaders/common.gdshaderinc"
// What water does to everything seen through it: far things melt into it, light runs over the bottom in nets,
// and hangs in long soft curtains towards the sun.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float top = 0.0;       // where the surface is
uniform float amt = 1.0;
uniform float hide = .042;     // how soon it closes
uniform vec4 pale : source_color = vec4(.24, .74, .78, 1.);
uniform vec4 blue : source_color = vec4(.05, .32, .58, 1.);
uniform vec4 dark : source_color = vec4(.02, .09, .26, 1.);
void vertex() { POSITION = vec4(VERTEX.xy, 1., 1.); }
float net(vec2 p) {
	float a = textureLod(noise_tex, p * .045 + fx_time * vec2(.011, .015), 0.).r;
	float b = textureLod(noise_tex, p * .060 - fx_time * vec2(.014, .008) + a * .14, 0.).r;
	return 1. - smoothstep(.012, .050, abs(a - b));
}
void fragment() {
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., max(z, 1e-7), 1.);
	vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.)).xyz;
	vec3 o = CAMERA_POSITION_WORLD, d = normalize(w - o);
	float far = z < 1e-6 ? 900. : distance(w, o);
	float lit = mix(1., .34, night) * mix(1., .72, weather.x);
	float deep_ = clamp((top - o.y) / 34., 0., 1.);
	// the colour of the water that way: bright above, blue ahead, dark below
	float up = d.y + (textureLod(noise_tex, d.xz * .22 + fx_time * .004, 0.).r - .5) * .22;
	vec3 c = mix(mix(dark.rgb, blue.rgb, smoothstep(-.85, .08, up)), pale.rgb, smoothstep(-.05, .95, up) * .85);
	c = mix(c, dark.rgb, deep_ * .62) * lit;
	c = mix(c, c * vec3(.80, .86, 1.25), night);
	float a = 1. - .66 * exp(-far * hide * mix(1., 1.35, deep_));      // (even what is right in front of you has the colour of it)
	// light curtains. They hang from the sun and sway
	vec3 s = normalize(vec3(sun_vec.x, max(abs(sun_vec.y), .55), sun_vec.z));
	vec3 x = normalize(cross(vec3(0., 0., 1.), s)), y = cross(s, x);
	vec2 q = vec2(dot(d, x), dot(d, y));
	vec2 n = q / max(length(q), .001);
	float k = textureLod(noise_tex, n * .17 + o.xz * .0022 + fx_time * .0045, 0.).r * .65 + textureLod(noise_tex, n * .39 - o.xz * .0031 - fx_time * .0070, 0.).r * .35;
	float shaft = smoothstep(.50, .74, k) * smoothstep(-.25, .9, dot(d, s)) * smoothstep(.02, .22, length(q)) * (1. - exp(-far * .07)) * (1. - deep_ * .75);
	// the net of light on whatever lies below the surface
	float below = top - w.y;
	vec3 nn = normalize(cross(dFdy(w), dFdx(w)));
	float flat_ = smoothstep(.45, .92, abs(nn.y));
	float caust = z < 1e-6 || far > 90. || below < .05 ? 0. : net(w.xz - s.xz / s.y * below) * flat_ * exp(-below * .07) * smoothstep(90., 30., far);
	vec3 add = caust * mix(vec3(.50, .68, .58), vec3(.10, .15, .26), night) * (1. - a) + shaft * mix(vec3(.16, .25, .24), vec3(.05, .08, .15), night);
	float dim = mix(.16, .45, clamp(below / 30., 0., 1.)) * (1. - a);      // water eats light, even close by
	ALBEDO = (c * a + c * dim * .6 + add) * amt;
	ALPHA = clamp(a + dim, 0., 1.) * amt;
}
