shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// A planted field seen from too far off to draw every stalk: rows in the colour of what grows there, thickening as the real plants drop out.
// INSTANCE_CUSTOM: which crop, how densely it is sown, how wide, how deep
#include "res://shaders/common.gdshaderinc"
varying vec3 wp;
varying vec2 q;
varying flat vec4 cu;
void vertex() {
	cu = INSTANCE_CUSTOM;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	q = VERTEX.xz * cu.zw;
	w.y = land(w.xz);
	float d = distance(w, cam_pos);
	w.y += .30 + .25 * smoothstep(90., 200., d);
	wp = w;
	w = mix(w, cam_pos, .004);      // (the ground is drawn coarser out there, and would poke through)
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
	NORMAL = land_n(wp.xz, 4.);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.));
}
void fragment() {
	float d = distance(wp, cam_pos);
	float n2 = texture(noise_tex, wp.xz * .09).r;
	float n3 = texture(noise_tex, wp.xz * .33).r;
	int k = int(cu.x + .5);
	float last = vec4(85., 90., 70., 80.)[k];      // where the real ones stop (TREE in world.gd): by then all of this has to be here
	float in_ = smoothstep(last - 24., last - 3., d);
	float e = min(cu.z * .5 - abs(q.x), cu.w * .5 - abs(q.y));
	float here_ = in_ * mix(cu.y, 1., .35) * 1.25 - (1. - smoothstep(-.3, 1.1, e)) * .55;
	if (here_ < mix(n3, n2, .35) * .9 + .1) discard;
	if (here(wp.xz)) {      // burnt, dug up, frozen
		vec4 p = textureLod(pmap, wuv(wp.xz), 0.);
		if (max(max(p.r, p.b), p.g) + (n2 - .5) * .3 > .36) discard;
	}
	vec3 a = vec3[4](vec3(.80, .58, .17), vec3(.33, .52, .17), vec3(.35, .56, .24), vec3(.24, .44, .17))[k];
	vec3 b = vec3[4](vec3(.52, .40, .14), vec3(.18, .34, .13), vec3(.19, .30, .15), vec3(.16, .29, .12))[k];
	float step_ = vec4(1.0, 1.4, 1.35, 1.7)[k];
	float row = q.y / step_;
	float px = fwidth(row);
	float s = mix(smoothstep(.30, .42, abs(fract(row) - .5)), .30, smoothstep(.25, .6, px));
	vec3 c = mix(a, b, s * .8) * mix(.88, 1.10, band(n2, .5, .06));
	if (k == 3) {      // pumpkins
		vec2 g = vec2(q.x * .8, row);
		float r_ = length(fract(g) - .5) + (h21(floor(g)) - .5) * .25;
		float f = fwidth(g.x) + px;
		c = mix(c, vec3(.88, .40, .10), mix(1. - smoothstep(.20, .28, r_), .20, smoothstep(.3, .9, f)));
	}
	vec3 n = normalize(land_n(wp.xz, 4.));
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	vec3 amb = mix(vec3(.40, .43, .66), vec3(.22, .25, .52), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	EMISSION = c * amb * (.85 + .25 * n.y);
	ROUGHNESS = 1.;
}
#include "res://shaders/toonlight.gdshaderinc"
