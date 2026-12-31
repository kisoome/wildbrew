shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
// Water on its way down, painted like the water that really runs (sea_look.gdshaderinc). UV.x across, UV.y metres along the fall
uniform float len = 30.0;
uniform float wide = 12.0;
uniform float far_ = 0.0;      // 1: there is real water here, for whoever is close enough. This one is for everybody else
uniform float gone = 0.0;      // the ground it ran over is not there any more
varying vec3 wp;
varying float steep;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	steep = max(far_, smoothstep(.06, .34, 1. - abs(NORMAL.y)));      // along its bed it is still a calm stream
	VERTEX += NORMAL * mix(.25, 1., steep) * (texture(noise_tex, vec2(UV.x * wide * .05, UV.y * .05 - fx_time * .55)).r - .5) * .7;
}
void fragment() {
	if (far_ > .5 && here(wp.xz) && max(abs(wp.x - pool_at.x), abs(wp.z - pool_at.z)) < 238.) discard;
	float x = UV.x * 2. - 1.;
	vec2 q = vec2(UV.x * wide, UV.y);
	float v = 3.5 + 6. * smoothstep(0., len * .5, UV.y);      // it falls faster further down
	float n1 = texture(noise_tex, q * vec2(.05, .03) - vec2(0., fx_time * .16)).r;
	float n2 = texture(noise_tex, q * vec2(.07, .035) - vec2(.2, fx_time * .24) + n1 * .12).r;
	float edge = abs(x) + (n2 - .5) * .55 + smoothstep(0., .7, gone) * 1.2;
	if (edge > .93 || gone > .98) discard;
	float cut = UV.y - gone * (len + 6.) + (n1 - .5) * 5.;      // it runs dry from the top
	if (gone > .01 && cut < 0.) discard;
	// two copies of the same foam take turns, so nothing ever stretches
	float p0 = fract(fx_time * .7), p1 = fract(fx_time * .7 + .5);
	vec2 s = q * vec2(1., .55);
	float w0 = texture(noise_tex, (s - vec2(0., v * p0)) * .085).r * .7 + texture(noise_tex, (s - vec2(0., v * p0)) * .31).r * .3;
	float w1 = texture(noise_tex, (s - vec2(0., v * p1)) * .085 + .37).r * .7 + texture(noise_tex, (s - vec2(0., v * p1)) * .31 + .37).r * .3;
	float white = mix(w0, w1, abs(p0 * 2. - 1.)) + (1. - steep) * .03;
	float rush = clamp(.35 + .75 * smoothstep(1., 6., UV.y), 0., 1.1) * steep;
	vec3 deep = vec3(.0060, .0733, .3419), shallow = vec3(.0395, .5072, .6038);
	vec3 c = mix(mix(shallow, deep, .5), deep, band(1. - edge + (n1 - .5) * .3, .45, .06));
	c = mix(c, shallow, 1. - band(.93 - edge, .16, .03));
	c = mix(c, shallow, (1. - steep) * (.25 + .45 * band(n2 + n1 * .5, .74, .03)));
	float fr = 1. - abs(dot(NORMAL, VIEW));
	c = mix(c, vec3(.62, .85, 1.), pow(fr, 3.) * .35 * (1. - night * .6));
	float foam = band(white + rush * .22, .72, .02);
	foam = max(foam, 1. - band(.93 - edge, .05, .02));
	foam = max(foam, band(UV.y + (n2 - .5) * 9., len - 3., .6));
	c = mix(c, vec3(.55, .88, .95), band(white + rush * .26, .62, .02) * .5);
	c = mix(c, vec3(.96, 1., 1.), foam);
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	ALBEDO = c * .55;
	vec3 amb = mix(vec3(.55), vec3(.15, .2, .42), night);
	amb = mix(amb, mood.rgb + .08, mood.a * .6);
	EMISSION = c * amb;
	ROUGHNESS = 1.;
}
#include "res://shaders/toonlight.gdshaderinc"
