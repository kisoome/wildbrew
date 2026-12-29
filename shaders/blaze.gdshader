shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
// A ball of drawn fire, one unit wide: a yellow heart, flames curling over it, tongues torn off the edge and dragged behind.
uniform vec4 hot : source_color = vec4(1., .95, .62, 1.);
uniform vec4 mid : source_color = vec4(1., .72, .14, 1.);
uniform vec4 low : source_color = vec4(1., .42, .05, 1.);
uniform vec4 edge : source_color = vec4(.80, .13, .03, 1.);
uniform vec3 tail = vec3(0.);     // how far it is dragged, in its own widths
uniform float veil = 0.0;         // 1: only the loose tongues round the outside
uniform float gone = 0.0;
uniform float seed = 0.0;
varying vec3 op;
varying float bk;
float tri(vec3 p, vec3 b) { return textureLod(noise_tex, p.yz, 0.).r * b.x + textureLod(noise_tex, p.xz + .37, 0.).r * b.y + textureLod(noise_tex, p.xy + .71, 0.).r * b.z; }
vec3 curl(vec3 p, float k) {      // wound up, more so towards the poles
	float a = p.y * k + fx_time * .9 + seed;
	float c = cos(a), s = sin(a);
	return vec3(p.x * c - p.z * s, p.y, p.x * s + p.z * c);
}
void vertex() {
	op = normalize(VERTEX);
	vec3 b = pow(abs(op), vec3(4.)); b /= b.x + b.y + b.z;
	float n = tri(op * .16 + vec3(seed, -fx_time * .16, seed * .3), b) - .47;
	float L = length(tail);
	bk = L > .001 ? max(dot(op, tail / L), 0.) : 0.;
	VERTEX = op * (1. + n * (.55 + .35 * bk)) + tail * bk * bk * (.8 + n * .9) + vec3(0., 1., 0.) * max(op.y, 0.) * (.10 + n * .25);
	NORMAL = op;
}
void fragment() {
	vec3 q = curl(op, 1.6);
	vec3 b = pow(abs(q), vec3(4.)); b /= b.x + b.y + b.z;
	float t = fx_time;
	vec3 fl = vec3(0., -t * .50, 0.) + seed;
	fl *= .42;
	float w = tri(q * .16 + fl * .5, b);
	float n = tri(q * vec3(.24, .17, .24) + (w - .5) * .34 + fl, b);
	float n2 = tri(q * vec3(.52, .36, .52) + (n - .5) * .3 + fl * 1.7, b);
	float f = abs(dot(normalize((VIEW_MATRIX * vec4(op, 0.)).xyz), VIEW));
	float v;
	if (veil > .5) {
		if (FRONT_FACING) discard;
		v = f * 1.25 + (n - .5) * 1.7 + (n2 - .5) * .4 - .34 - gone;
		if (v < 0.) discard;
		ALBEDO = mix(edge.rgb, low.rgb * 1.05, band(v, .20, .03));
	} else {
		v = f * .92 + (n - .5) * 1.35 + (n2 - .5) * .35 - bk * length(tail) * .22 - gone;
		if (v < .02) discard;
		vec3 c = mix(edge.rgb, low.rgb, band(v, .20, .025));
		c = mix(c, mid.rgb * 1.02, band(v, .48, .025));
		c = mix(c, hot.rgb * 1.08, band(v, .82, .03));
		ALBEDO = c;
	}
}
