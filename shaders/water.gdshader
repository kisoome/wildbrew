shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec4 deep : source_color = vec4(.07, .30, .62, 1.);
uniform vec4 shallow : source_color = vec4(.22, .74, .80, 1.);
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float d = clamp(-land(wp.xz) * .5, 0., 1.);
	float ice = textureLod(pmap, wuv(wp.xz), 0.).g;
	VERTEX.y += (sin(wp.x * .35 + fx_time * 1.3) * .07 + sin(wp.z * .5 + fx_time * 1.7) * .06) * d * (1. - ice);
}
void fragment() {
	float out_w = step(1020., max(abs(wp.x), abs(wp.z)));
	float d = mix(-land(wp.xz), 8., out_w);
	vec2 q = wp.xz;
	float n1 = texture(noise_tex, q * .05 + fx_time * vec2(.012, .018)).r;
	float n2 = texture(noise_tex, q * .07 - fx_time * vec2(.016, .009) + n1 * .12).r;
	float caust = 1. - band(abs(n1 - n2), .035, .012);
	float dd = d + (n1 - .5) * .7;
	vec3 c = mix(shallow.rgb, mix(shallow.rgb, deep.rgb, .5), band(dd, 1.1, .1));
	c = mix(c, deep.rgb, band(dd, 3.0, .2));
	float foam = 1. - band(d + (n2 - .5) * .35 + sin(fx_time * 1.2 + n1 * 9.) * .07, .22, .03);
	float ring = band(sin(d * 9. - fx_time * 1.6 + n1 * 5.), .86, .05) * (1. - smoothstep(.3, 1.5, d));
	float fr = 1. - max(dot(NORMAL, VIEW), 0.);
	c = mix(c, vec3(.62, .85, 1.), pow(fr, 3.) * .55 * (1. - night * .6));
	c += caust * .16;
	c = mix(c, vec3(.96, 1., 1.), max(foam, ring * .7));
	float ice = band(texture(pmap, wuv(q)).g * (1. - out_w) + (n2 - .5) * .3, .40, .03);
	float crack = 1. - band(abs(texture(noise_tex, q * .06).r - .5), .012, .006);
	vec3 icec = mix(vec3(.58, .83, .97), vec3(.90, .98, 1.), max(crack, band(texture(noise_tex, q * .03).r, .55, .05)));
	c = mix(c, icec, ice);
	vec3 sd = normalize((VIEW_MATRIX * vec4(sun_vec, 0.)).xyz);
	vec3 wn = normalize(vec3((n1 - .5) * .7, 1., (n2 - .5) * .7));
	float gl = band(pow(max(dot(reflect(-VIEW, normalize((VIEW_MATRIX * vec4(wn, 0.)).xyz)), sd), 0.), 60.), .5, .1);
	ALBEDO = c * .55;
	vec3 amb = mix(vec3(.55), vec3(.15, .2, .42), night);
	amb = mix(amb, mood.rgb + .08, mood.a * .6);
	EMISSION = c * amb + gl * vec3(1.6, 1.4, 1.) * (1. - night * .7) * (1. - ice);
}
#include "res://shaders/toonlight.gdshaderinc"