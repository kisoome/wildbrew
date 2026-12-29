shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_front, depth_draw_never, depth_test_disabled;
#include "res://shaders/common.gdshaderinc"
// A cloud with an inside. Only looked into where its own small box is on the screen, and empty air is crossed in long strides.
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float go = 0.0;      // how fast it is going: it draws out behind
uniform float here = 1.0;    // 0: not yet
uniform vec4 lit : source_color = vec4(1., .93, .52, 1.);
uniform vec4 mid : source_color = vec4(1., .76, .20, 1.);
uniform vec4 low : source_color = vec4(.86, .43, .16, 1.);
const vec3 LO = vec3(-1.25, -.35, -2.6);
const vec3 HI = vec3(1.25, .85, 1.45);
const int N = 11;
const vec4 B[N] = vec4[N](vec4(.0, .16, .38, .44), vec4(.0, .15, -.28, .47), vec4(.50, .13, .16, .34), vec4(-.52, .13, .06, .36), vec4(.40, .12, -.46, .31), vec4(-.38, .13, -.52, .32),
	vec4(.22, .15, .86, .27), vec4(-.26, .13, .78, .28), vec4(.04, .13, -.92, .29), vec4(-.05, .15, -1.28, .19), vec4(.03, .18, -1.56, .10));
varying vec3 ro;
varying vec3 at;
float blobs(vec3 p) {
	float d = 9.;
	for (int i = 0; i < N; i++) {
		vec4 b = B[i];
		float back = smoothstep(-.2, -1.6, b.z);
		b.z -= back * go * .75;
		b.x += sin(fx_time * 1.7 + float(i) * 2.1) * .025 + sin(fx_time * 3.1 - b.z * 2.) * back * .07;
		b.y += sin(fx_time * 1.3 + float(i) * 1.7) * .02;
		b.w *= here * (1. + .04 * sin(fx_time * 1.9 + float(i)));
		float q = length((p - b.xyz) * vec3(1., 1.45, 1. - back * go * .35)) - b.w;
		float h = clamp(.5 + .5 * (d - q) / .17, 0., 1.);
		d = mix(d, q, h) - .17 * h * (1. - h);
	}
	return d;
}
float frayed(vec3 p, float d) {
	vec3 q = p + vec3(0., 0., fx_time * (.10 + go * .7));
	float a = textureLod(noise_tex, q.xz * .42 + q.y * .23, 1.).r;
	float b = textureLod(noise_tex, q.zy * .95 + q.x * .61, 1.).r;
	return d + (a - .5) * .30 + (b - .5) * .17;
}
void vertex() {
	ro = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.)).xyz;
	at = VERTEX;
}
void fragment() {
	vec3 rd = normalize(at - ro);
	vec3 a = (LO - ro) / rd, b = (HI - ro) / rd;
	vec3 mn = min(a, b), mx = max(a, b);
	float t = max(max(mn.x, max(mn.y, mn.z)), .0), end = min(mx.x, min(mx.y, mx.z));
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., texture(depth_tex, SCREEN_UV).r, 1.);
	vec3 solid = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.)).xyz;
	end = min(end, dot(solid - ro, rd));
	vec3 sun = normalize(transpose(mat3(MODEL_MATRIX)) * normalize(vec3(sun_vec.x, max(sun_vec.y, .35), sun_vec.z)));
	float clear = 1.;
	vec3 c = vec3(0.);
	t += h21(FRAGCOORD.xy) * .05;
	for (int i = 0; i < 34; i++) {
		if (t > end || clear < .04) break;
		vec3 p = ro + rd * t;
		float r = blobs(p);
		if (r > .26) { t += r - .20; continue; }
		float d = frayed(p, r);
		if (d < 0.) {
			float k = 1. - exp(min(d, -.012) * 9. * .075 * 14.);
			float up = blobs(p + sun * .20) - r;      // out towards the light, or further in?
			float l = clamp(.5 + up * 2.6 + (p.y - .16) * .75 - (d + .05) * .5, 0., 1.);
			vec3 q = mix(low.rgb, mid.rgb, smoothstep(.12, .46, l));
			q = mix(q, lit.rgb * 1.12, smoothstep(.52, .84, l));
			c += q * k * clear;
			clear *= 1. - k;
			t += .075;
		} else t += max(d * .7, .045);
	}
	float o = 1. - clear;
	if (o < .02) discard;
	c /= o;
	float dusk = smoothstep(.45, .05, abs(sun_vec.y)) * (1. - night);
	c *= mix(vec3(1.), vec3(.58, .60, .86), night) * mix(vec3(1.), vec3(1.05, .86, .80), dusk);
	ALBEDO = mix(c, mood.rgb * dot(c, vec3(.5)), mood.a * .6);
	ALPHA = smoothstep(0., .94, o);
}
