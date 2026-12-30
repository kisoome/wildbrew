shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_add, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// Lightning: a white wire inside a glow. NORMAL carries which way the wire runs; UV.y when that bit lights up; UV2.x how thick it is.
uniform vec4 hot : source_color = vec4(1.);
uniform vec4 col : source_color = vec4(.35, .62, 1., 1.);
uniform float w = .3;
uniform float head = 9.0;
uniform float fade = 0.0;
uniform float jit = .25;
varying float at;
varying float th;
void vertex() {
	float k = floor(fx_time * 22.);
	vec3 seed = floor(VERTEX * 7.) + k;
	vec3 p = VERTEX + (vec3(h21(seed.xy), h21(seed.yz + 3.), h21(seed.zx + 7.)) - .5) * jit * UV2.y;
	p = (MODEL_MATRIX * vec4(p, 1.)).xyz;      // it may hang on somebody's arm
	vec3 side = normalize(cross(mat3(MODEL_MATRIX) * NORMAL, CAMERA_POSITION_WORLD - p) + vec3(1e-5));
	th = UV2.x;
	float near = length(CAMERA_POSITION_WORLD - p);
	float ww = max(w * th * (1. - fade * .85), near * .0009 * th) * 7.;    // far off it is still a line, not a dotted one
	ww *= .8 + .4 * h21(vec2(k, 3.));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p + side * (UV.x - .5) * ww, 1.)).xyz;
	at = UV.y;
}
void fragment() {
	if (at > head) discard;
	float x = abs(UV.x - .5) * 2.;
	float core = 1. - smoothstep(.13, .19, x);
	float inner = 1. - smoothstep(.26, .34, x);
	float glow = pow(max(1. - x, 0.), 2.6) * .55;
	float tip = 1. - smoothstep(0., .10, head - at);
	ALBEDO = (hot.rgb * core * 1.9 + col.rgb * (inner * .8 + glow) + hot.rgb * tip * inner) * (1. - fade * fade);
}
