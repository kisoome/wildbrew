shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled, cull_back;
// What lies about on the moon. It stands on the ground, whatever you have done to that, and is gone where you have dug.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/ball.gdshaderinc"
uniform vec3 foot = vec3(0.);      // the eye
varying float sh;
varying vec3 wn;
void vertex() {
	vec2 o = MODEL_MATRIX[3].xz;
	o = at + mod(o - at + 512., 1024.) - 512.;
	vec2 u = (o + .5) / 1024.;
	float h = textureLod(luna, u, 0.).r - 6000.;
	float k = (1. - smoothstep(.25, .45, textureLod(luna_p, u, 0.).b)) * (1. - smoothstep(330., 430., distance(o, at)));
	vec3 upw;
	vec3 p = bend(o, h, upw);
	vec3 tx = normalize(cross(upw, vec3(0., 0., 1.)));
	mat3 f = mat3(tx, upw, cross(tx, upw));
	vec3 v = mat3(MODEL_MATRIX) * VERTEX;
	vw = p + f * v * k + vec3(foot.x, 6000., foot.z);
	sh = h21(floor(o * 3.));
	wn = f * (mat3(MODEL_MATRIX) * NORMAL);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(vw, 1.)).xyz;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(vw, 1.));
}
void fragment() {
	vec3 n = normalize(cross(dFdy(vw), dFdx(vw)));      // chipped, not polished
	n *= sign(dot(n, cam_pos - vw));
	n = normalize(mix(n, normalize(wn), .78));
	float g = texture(noise_tex, vw.xz * .09 + vw.y * .07).r;
	vec3 c = mix(vec3(.17, .17, .205), vec3(.34, .335, .35), sh) * (.86 + .28 * g);
	c = mix(c, vec3(.42, .41, .42), smoothstep(.70, .86, n.y + (g - .5) * .3) * .45);      // dust on top
	c *= mix(.66, 1.10, smoothstep(.2, .95, dot(n, vec3(.594, .670, .443))));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	ALBEDO = c;
	EMISSION = c * vec3(.15, .17, .30) * (.85 + .25 * n.y);
	ROUGHNESS = 1.;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += smoothstep(.10, .22, ndl) * smoothstep(.30, .55, ATTENUATION) * LIGHT_COLOR / PI;
	else DIFFUSE_LIGHT += smoothstep(.05, .4, ATTENUATION * clamp(ndl * .6 + .4, 0., 1.)) * LIGHT_COLOR / PI;
}
