shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// Whatever comes down or blows past: thousands of little squares in a box that travels with the eye. VERTEX is where each belongs in the box, UV its corner, UV2.x a number of its own
uniform vec3 box = vec3(44., 26., 44.);
uniform vec3 vel = vec3(1., -22., 0.);
uniform vec3 run = vec3(0.);  // how far that has taken them (it starts again after fifty boxes, and each flies at so many fiftieths of the speed)
uniform float amount : hint_range(0., 1.) = 0.;
uniform vec2 size = vec2(.012, .5);      // across, and along the way it flies. The second 0: a round flake
uniform vec4 col : source_color = vec4(.8, .9, 1., .5);
uniform vec3 moonlit = vec3(.42);   // what is left of its colour at night. Water has a light of its own: whatever there is, it catches
uniform float wob = 0.;
uniform float roof = 0.;      // under cover: how far around the eye nothing falls
uniform float ring = 0.;      // 1: drops that have landed, as rings on the ground
varying float al;
varying float age;
void vertex() {
	float id = UV2.x;
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 p = VERTEX * box;
	al = step(id, amount);
	age = 0.;
	if (ring > .5) {
		float q = fx_time * 2.3 + id * 71.;
		age = fract(q);
		p.xz = vec2(h21(vec2(floor(q) * .37, id * 91.)), h21(vec2(id * 57., floor(q) * .61))) * box.xz;
		p.xz = mod(p.xz - cam.xz, box.xz) - box.xz * .5 + cam.xz;
		p.y = max(land(p.xz), level(p.xz)) + .05;
		p.xz += UV * mix(.05, .24, age);
		al *= 1. - age;
	} else {
		float pace = floor(mix(41., 59.9, fract(id * 37.7))) / 50.;
		vec3 v = vel * pace;
		p += mod(run * pace, box);
		p.xz += vec2(sin(fx_time * (.7 + id) + id * 60.), cos(fx_time * (.9 - id * .4) + id * 40.)) * wob;
		p.y += sin(fx_time * (1.1 + id) + id * 33.) * wob * .3;
		p = mod(p - cam, box) - box * .5 + cam;
		if (p.y < land(p.xz)) al = 0.;
		vec3 to = p - cam;
		float d = length(to);
		al *= smoothstep(box.x * .5, box.x * .34, max(abs(to.x), abs(to.z))) * smoothstep(1.0, 3.6, d);
		if (roof > .1) al *= smoothstep(roof, roof + 3., length(to.xz));
		float w = max(size.x * mix(.6, 1.5, fract(id * 13.3)), d * .0011);
		if (size.y > .001) {
			vec3 along = normalize(v);
			vec3 side = normalize(cross(along, to) + 1e-5);
			p += along * UV.y * size.y * mix(.6, 1.3, fract(id * 7.1)) + side * UV.x * w;
		} else p += (INV_VIEW_MATRIX[0].xyz * UV.x + INV_VIEW_MATRIX[1].xyz * UV.y) * w;
	}
	POSITION = al < .01 ? vec4(0., 0., -2., 1.) : PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.)).xyz;
}
void fragment() {
	float r = length(UV);
	float a = size.y > .001 ? 1. - smoothstep(.3, 1., abs(UV.y)) : 1. - smoothstep(.72, .92, r);
	if (ring > .5) a = (1. - smoothstep(.10, .24, abs(r - .74))) * .9;
	ALBEDO = col.rgb * mix(vec3(1.), moonlit, night) * (1. + weather.w * .8);
	ALPHA = a * al * col.a;
}
