shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_back;
#include "res://shaders/common.gdshaderinc"
// Round tufts of cloud with no edge: they thin out towards the rim, seen from anywhere.
uniform vec4 lit : source_color = vec4(1., .93, .52, 1.);
uniform vec4 low : source_color = vec4(.96, .62, .20, 1.);
varying vec3 wn;
varying vec3 wp;
varying float id;
varying float life;
void vertex() {
	id = fract(float(INSTANCE_ID) * .618);
	life = INSTANCE_CUSTOM.y;
	float n = textureLod(noise_tex, VERTEX.xy * .34 + VERTEX.zz * .27 + id * 3., 1.).r;
	VERTEX *= 1. + (n - .5) * .75;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() {
	vec3 to = CAMERA_POSITION_WORLD - wp;
	float far = length(to);
	float f = clamp(dot(normalize(wn), to / far), 0., 1.);
	float n = texture(noise_tex, wp.xz * .35 + wp.yy * .3 + id).r;
	float a = smoothstep(.10, .85, f + (n - .5) * .5) * (1. - smoothstep(.35, 1., life)) * smoothstep(1.6, 6., far);
	float l = smoothstep(.0, .75, dot(wn, normalize(sun_vec + vec3(0., .6, 0.))) + (n - .5) * .5);
	ALBEDO = mix(low.rgb, lit.rgb * 1.08, l) * mix(vec3(1.), vec3(.58, .60, .86), night);
	ALPHA = a * .72;
}
