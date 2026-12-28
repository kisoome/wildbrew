shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
#include "res://shaders/common.gdshaderinc"
// Another place, laid over this one: everything within R of a point is repainted black and red, sky and all.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 at = vec3(0.);
uniform vec3 me = vec3(0.);
uniform float R = 0.0;
uniform float amt = 1.0;
uniform float t = 0.0;
uniform vec4 red : source_color = vec4(.93, .07, .12, 1.);
uniform vec4 deep : source_color = vec4(.34, .01, .05, 1.);
void vertex() { POSITION = vec4(VERTEX.xy, 1., 1.); }
float cloud(vec2 p) {
	float w = textureLod(noise_tex, p * .5 + t * .006, 0.).r;
	return textureLod(noise_tex, p + (w - .5) * .35 - t * vec2(.016, .010), 0.).r * .7 + textureLod(noise_tex, p * 2.7 + w * .3 + t * .012, 0.).r * .3;
}
void fragment() {
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., max(z, 1e-7), 1.);
	vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.)).xyz;
	vec3 o = CAMERA_POSITION_WORLD, d = normalize(w - o);
	bool sky = z < 1e-6;
	bool in_ = length(o - at) < R;
	float far = distance(w, at);
	vec3 src = texture(screen, SCREEN_UV).rgb;
	float l = dot(src, vec3(.3, .59, .11));
	vec3 c;
	if (!sky && far < R) {
		vec3 n = normalize(cross(dFdy(w), dFdx(w)));
		if (dot(n, o - w) < 0.) n = -n;
		float gap = w.y - land(w.xz);
		float flat_ = step(gap, .8) * band(n.y, .35, .1);
		vec2 q = w.xz - at.xz;
		float r = length(q);
		// what stands here: cut out of red light
		c = mix(vec3(.05, .016, .034), deep.rgb * 1.25, band(l, .11, .04));
		c = mix(c, red.rgb * .95, band(l, .36, .04));
		c = mix(c, vec3(1., .62, .50), band(l, .80, .04));
		// the ground: black water with rings going out
		float rag = textureLod(noise_tex, q * .021 + t * .01, 0.).r, fine = textureLod(noise_tex, q * vec2(.045) + rag * .4 - t * .03, 0.).r;
		float ring = sin(r * .62 - t * 3.4 + (rag - .5) * 9.);
		float k = ring * .30 + fine * .85 + (rag - .5) * .8;
		vec3 g = mix(vec3(.05, .012, .028), deep.rgb, band(k, .44, .02));
		g = mix(g, red.rgb * .9, band(k, .72, .02));
		g *= mix(.75, 1.25, band(l, .20, .05));
		c = mix(c, g, flat_);
		c = mix(c, vec3(.42, .035, .06), smoothstep(8., 75., distance(w, o)) * .62);   // the air is full of it
		if (min(src.r, min(src.g, src.b)) > .86) c = src;                                     // whatever burns white, burns white here too
		float own = smoothstep(.95, .75, length(w.xz - me.xz)) * step(.45, w.y - me.y) * step(w.y - me.y, 2.7);
		c = mix(c, src * vec3(.95, .55, .60) + red.rgb * .06, own * .85);
		float rim = 1. - smoothstep(0., 1., (R - far) / 3.2);
		c = mix(c, vec3(1.25, .36, .16), rim);
	} else if (in_) {
		// the inside of the wall
		vec3 e = o - at;
		float b = dot(e, d), h = b * b - dot(e, e) + R * R;
		vec3 p = normalize(e + d * (-b + sqrt(max(h, 0.))));
		vec2 q = p.xz / (abs(p.y) * .8 + .42);
		float k = cloud(q * .16);
		c = mix(vec3(.016, .004, .012), deep.rgb, band(k, .47, .03));
		c = mix(c, red.rgb * .82, band(k, .56, .025));
		c = mix(c, vec3(1., .30, .26), band(k, .73, .02) * .7);
		c = mix(c, vec3(.05, .006, .015), smoothstep(.28, .0, p.y) * .75);
	} else discard;
	ALBEDO = c;
	ALPHA = amt;
}
