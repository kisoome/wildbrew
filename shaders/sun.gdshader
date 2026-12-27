shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
// The skin of a star: boiling cells, dark spots, a bright limb.
uniform vec4 hot : source_color = vec4(1., .97, .75, 1.);
uniform vec4 mid : source_color = vec4(1., .66, .16, 1.);
uniform vec4 edge : source_color = vec4(.95, .26, .05, 1.);
uniform float power = 1.7;
uniform float cells = .55;
varying vec3 op;
float tri(vec3 p, vec3 b) { return texture(noise_tex, p.yz).r * b.x + texture(noise_tex, p.xz + .37).r * b.y + texture(noise_tex, p.xy + .71).r * b.z; }
void vertex() { op = normalize(VERTEX); }
void fragment() {
	vec3 b = pow(abs(op), vec3(4.)); b /= b.x + b.y + b.z;
	float t = fx_time;
	float w = tri(op * cells * .5 + vec3(t * .02, -t * .015, t * .01), b);
	float n = tri(op * cells + (w - .5) * .30 + vec3(-t * .05, t * .035, t * .02), b);
	float n2 = tri(op * cells * 2.6 - (w - .5) * .4 + vec3(t * .06, t * .05, -t * .04), b);
	float v = n * .62 + n2 * .38;
	float f = 1. - max(dot(NORMAL, VIEW), 0.);
	vec3 c = mix(edge.rgb, mid.rgb, band(v, .40, .035));
	c = mix(c, mix(mid.rgb, hot.rgb, .55), band(v, .50, .03));
	c = mix(c, hot.rgb * 1.15, band(v, .60, .03));
	c = mix(c, hot.rgb * 1.2, smoothstep(.62, 1., f));
	ALBEDO = c * power;
}