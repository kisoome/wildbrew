shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, world_vertex_coords;
#define SPEC
#include "res://shaders/horde.gdshaderinc"
// Paint and light as in toon.gdshader; the dyes are already in the paint. CUSTOM2: glow, shine, rim, ink
uniform float gold = 0.0;
uniform float flat_ = 0.0;      // for the album: only the paint
varying float spec_amt;
varying vec3 more;
varying vec2 how;
const float spec_pow = 24.;
void vertex() {
	how = stand(VERTEX, NORMAL, INSTANCE_CUSTOM.x, CUSTOM0, CUSTOM1);
	spec_amt = CUSTOM2.y * 4.;
	more = vec3(CUSTOM2.x * 4., CUSTOM2.z, 0.);
}
void fragment() {
	vec3 c = COLOR.rgb * COLOR.rgb;
	if (how.x > .01) c = mix(c, mix(vec3(.28, .62, .95), vec3(.85, .97, 1.), .4), how.x * .7);
	float fr = 1. - max(dot(NORMAL, VIEW), 0.);
	float r = smoothstep(.62, .72, fr) * more.y;
	ALBEDO = c * (1. - how.y * .8);
	vec3 amb = mix(vec3(.40, .42, .66), vec3(.24, .26, .52), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y;
	EMISSION = c * amb * (1. + .22 * up) + r * c * mix(vec3(1.1, 1., .8), vec3(.4, .5, .9), night);
	EMISSION += c * more.x * (1. + .22 * sin(fx_time * 4.));
	EMISSION += gold * smoothstep(.45, .75, fr) * vec3(1.4, .95, .2);
	EMISSION = mix(EMISSION, vec3(1.6), how.y * .8);
	ROUGHNESS = 1.;
	if (flat_ > .5) {
		ALBEDO = vec3(0.);
		EMISSION = c * (1. + more.x);
	}
}
#include "res://shaders/toonlight.gdshaderinc"
