shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, depth_draw_never;
// tinted glass to look through
uniform vec4 dye = vec4(0.);
uniform float dye_ref = 1.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 c = dye.a > .5 ? dye.rgb : COLOR.rgb;
	float e = 1. - abs(dot(NORMAL, VIEW));
	float shine = step(.72, fract((at.x * 1.3 + at.y) * 11.)) * .45;      // a slanting gleam
	ALBEDO = mix(c, vec3(1.), max(shine, smoothstep(.55, .95, e) * .5));
	ALPHA = .46 + .30 * smoothstep(.45, .9, e) + shine * .25;
}
