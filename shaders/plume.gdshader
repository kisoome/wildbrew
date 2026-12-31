shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled, blend_mix;
#include "res://shaders/common.gdshaderinc"
// Gas let out behind somebody quick: one long stream, thin where it is new, wide and torn where it is old.
// UV.x round it, UV.y how old (0..1). UV2.x how far along, in metres
uniform vec4 lit : source_color = vec4(.97, .98, 1., 1.);
uniform vec4 low : source_color = vec4(.66, .72, .86, 1.);
varying vec3 wn;
varying vec3 wp;
void vertex() {
	wn = NORMAL;
	float n = (textureLod(noise_tex, vec2(UV2.x * .035, UV.x * .5 + fx_time * .02), 0.).r - .5) + (textureLod(noise_tex, vec2(UV2.x * .11, UV.x + .3), 0.).r - .5) * .7;
	VERTEX += NORMAL * n * (.26 + UV.y * .8) * .55;
	wp = VERTEX;
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float rim = abs(dot(normalize(wn), v));
	float a = texture(noise_tex, vec2(UV2.x * .07 - fx_time * .05, UV.x + UV2.x * .02)).r;
	float b = texture(noise_tex, vec2(UV2.x * .21, UV.x * 2. - fx_time * .09)).r;
	float n = a * .62 + b * .38;
	float thin = smoothstep(0., .9, UV.y);      // it goes to pieces, it does not just fade
	float d = smoothstep(.10, .75, rim) - thin * 1.05 - (n - .5) * mix(.5, 1.5, thin);
	float o = smoothstep(-.05, .42, d) * mix(.95, .60, thin) * smoothstep(0., .03, UV.y);
	o *= smoothstep(1.4, 5.0, distance(CAMERA_POSITION_WORLD, wp));      // never a wall in front of your eyes
	if (o < .01) discard;
	float l = band(dot(normalize(wn), normalize(sun_vec + vec3(0., .5, 0.))) + (n - .5) * .8, .10, .16);
	vec3 c = mix(low.rgb, lit.rgb, l) * mix(vec3(1.), vec3(.58, .62, .86), night);
	ALBEDO = mix(c, mood.rgb * dot(c, vec3(.5)), mood.a * .6);
	ALPHA = o;
}
