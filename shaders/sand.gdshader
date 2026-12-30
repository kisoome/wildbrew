shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
// Sand that does as it is told: ropes of it, thick and thin by turns, always running from one end to the other.
// The mesh is only UVs: x round the rope, y along it, UV2.x which rope. Where the ropes are comes from pts (xyz, how thick).
#define PER 16
uniform vec4 pts[144];
uniform float mode = 0.0;      // 0 ropes, 1 a lump (the mesh as it is, crawling)
uniform float amt = 1.0;
uniform float speed = 1.0;
uniform vec4 c0 : source_color = vec4(.97, .86, .68, 1.);
uniform vec4 c1 : source_color = vec4(.88, .74, .54, 1.);
uniform vec4 c2 : source_color = vec4(.74, .59, .42, 1.);
varying float run;
varying float ang;
varying float id;
varying float thick;
varying vec3 op;
vec4 at(int s, float u) {
	float f = clamp(u, 0., 1.) * float(PER - 1);
	int i = min(int(f), PER - 2);
	f -= float(i);
	int b = s * PER;
	vec4 p0 = pts[b + max(i - 1, 0)], p1 = pts[b + i], p2 = pts[b + i + 1], p3 = pts[b + min(i + 2, PER - 1)];
	return .5 * (2. * p1 + (p2 - p0) * f + (2. * p0 - 5. * p1 + 4. * p2 - p3) * f * f + (3. * p1 - p0 - 3. * p2 + p3) * f * f * f);
}
void vertex() {
	op = VERTEX;
	run = UV.y; ang = UV.x; id = UV2.x; thick = 1.;
	if (mode < .5) {
		int s = int(UV2.x + .5);
		vec4 c = at(s, UV.y);
		vec3 d = normalize(at(s, UV.y + .02).xyz - at(s, UV.y - .02).xyz + vec3(1e-5));
		vec3 x = normalize(cross(d, abs(d.y) < .94 ? vec3(0., 1., 0.) : vec3(1., 0., 0.)));
		vec3 y = cross(x, d);
		float a = UV.x * 6.28318;
		vec3 n = x * cos(a) + y * sin(a);
		float flow_ = fx_time * 1.1 * speed;
		float lump = textureLod(noise_tex, vec2(UV.y * .55 - flow_ * .28 + UV2.x * .37, UV2.x * .21), 0.).r;
		float rag = textureLod(noise_tex, vec2(UV.y * 1.7 - flow_ * .75, UV.x + UV2.x * .4), 0.).r;
		float r = max(c.w, 0.) * amt * (.45 + 1.15 * smoothstep(.28, .72, lump) + (rag - .5) * 1.1);
		thick = r;
		VERTEX = c.xyz + n * r;
		NORMAL = n;
	} else {
		float a = textureLod(noise_tex, VERTEX.xy * .35 + vec2(0., -fx_time * .16 * speed), 0.).r + textureLod(noise_tex, VERTEX.zy * .35 + vec2(.3, -fx_time * .16 * speed), 0.).r;
		VERTEX += NORMAL * (a - 1.) * .34 * amt;
	}
}
void fragment() {
	vec2 q = mode < .5 ? vec2(ang * 2., run * 5. + id * 3.7) : vec2(atan(op.x, op.z) * .95, op.y * .8);
	float f = fx_time * speed * (mode < .5 ? 2.6 : .55);
	float a = texture(noise_tex, vec2(q.x * .32 + run * .35, q.y * .085 - f * .085)).r;      // long streaks the way it runs
	float b = texture(noise_tex, vec2(q.x * 1.1, q.y * .30 - f * .30)).r;
	float g = texture(noise_tex, vec2(q.x * 3.7, q.y * 2.1 - f * 2.1)).r;                     // grains
	if (mode < .5) {
		float hole = smoothstep(.16, .0, run) * .20 + smoothstep(.84, 1., run) * .16;      // it frays at the ends
		// not a rope but a lot of threads of it side by side, breaking off and running on
		float th = texture(noise_tex, vec2(q.x * .85 + id * .3, q.y * .11 - f * .16)).r;
		float th2 = texture(noise_tex, vec2(q.x * 2.3 + .4, q.y * .26 - f * .30)).r;
		float rim_ = 1. - abs(dot(normalize(NORMAL), normalize(VIEW)));      // solid down the middle, crumbling at the edges
		if (thick < .008 || th * .55 + th2 * .45 < .36 + hole + rim_ * .17 + (g - .5) * .34) discard;
	} else if (amt < .99 && b * .5 + g * .5 > .28 + amt * .55) discard;
	float k = a * .62 + b * .38;
	vec3 c = mix(c1.rgb, c2.rgb, band(k, .43, .02) < .5 ? 1. : 0.);
	c = mix(c, c0.rgb, band(k, .56, .02));
	c = mix(c, c1.rgb, .45);
	float gg = texture(noise_tex, vec2(q.x * 9.1, q.y * 5.3 - f * 5.3)).r;
	c *= 1. + .16 * step(.58, gg) - .16 * step(gg, .42);
	NORMAL = normalize(NORMAL * (FRONT_FACING ? 1. : -1.) + vec3(b - .5, g - .5, 0.) * .30);
	ALBEDO = c;
	EMISSION = c * .24;
}
#include "res://shaders/toonlight.gdshaderinc"
