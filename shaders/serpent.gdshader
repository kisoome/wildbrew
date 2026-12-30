shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/common.gdshaderinc"
// A long body: UV.x once round it, UV.y from the head (0) to the tip of the tail (1). pts: where, and how thick; ups: which way its back is.
#define N 48
uniform vec4 pts[48];
uniform vec4 ups[48];
uniform float len = 20.0;      // so that the scales are all one size
uniform vec4 back : source_color = vec4(.48, .29, .61, 1.);
uniform vec4 dark : source_color = vec4(.17, .09, .25, 1.);
uniform vec4 belly : source_color = vec4(.91, .84, .69, 1.);
uniform float husk = 0.0;      // an old skin
varying float ang;
varying float along;
vec4 cr(vec4 p0, vec4 p1, vec4 p2, vec4 p3, float f) { return .5 * (2. * p1 + (p2 - p0) * f + (2. * p0 - 5. * p1 + 4. * p2 - p3) * f * f + (3. * p1 - p0 - 3. * p2 + p3) * f * f * f); }
vec4 at(float u) {
	float f = clamp(u, 0., 1.) * float(N - 1);
	int i = min(int(f), N - 2);
	return cr(pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, N - 1)], f - float(i));
}
void vertex() {
	ang = UV.x; along = UV.y;
	vec4 c = at(UV.y);
	vec3 d = normalize(at(UV.y - .008).xyz - at(UV.y + .008).xyz + vec3(1e-5));
	float f = clamp(UV.y, 0., 1.) * float(N - 1);
	int i = min(int(f), N - 2);
	vec3 up = mix(ups[i].xyz, ups[i + 1].xyz, f - float(i));
	up = normalize(up - d * dot(up, d) + vec3(1e-5));
	vec3 x = cross(up, d);
	float a = UV.x * 6.28318;
	vec3 n = up * cos(a) + x * sin(a);
	VERTEX = c.xyz + (up * cos(a) * mix(.90, .80, step(cos(a), 0.)) + x * sin(a)) * c.w;      // flat underneath, where it lies on it
	NORMAL = n;
}
void fragment() {
	float up = cos(ang * 6.28318);
	float s = along * len;
	float side = abs(ang - floor(ang + .5));      // 0 on the back, .5 under it
	vec2 q = vec2(side * 26., s * 3.4);
	q.x += step(1., mod(q.y, 2.)) * .5;
	vec2 l = fract(q) - .5;
	float sc = length(l * vec2(1., .9) + vec2(0., .12));      // overlapping scales
	vec3 c = back.rgb * mix(1.10, .84, band(sc, .44, .03));
	float ring = abs(fract(s * .30 + sin(side * 9.) * .06) - .5);
	c = mix(c, dark.rgb * mix(1.15, .85, band(sc, .44, .03)), band(ring, .36, .012) * step(side, .36));
	c = mix(c, dark.rgb, band(.05, abs(ring - .27), .01) * step(side, .30) * .8);
	float scute = abs(fract(s * 1.9) - .5);
	c = mix(c, belly.rgb * mix(1., .80, band(scute, .42, .02)), band(side, .375, .006));
	if (husk > .0) {
		c = mix(vec3(.86, .80, .66), vec3(.68, .60, .46), band(sc, .44, .03));
		if (texture(noise_tex, UV * vec2(3., 14.)).r < husk - .25) discard;
	}
	ALBEDO = c;
	vec3 amb = mix(vec3(.40, .42, .66), vec3(.24, .26, .52), night);      // the shade is as light as on everybody else
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	EMISSION = c * amb * (1. + .22 * (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y);
	ROUGHNESS = .6;
}
#include "res://shaders/toonlight.gdshaderinc"
