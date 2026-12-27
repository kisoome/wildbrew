shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, depth_draw_never;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float strength = 1.0;
uniform vec4 col : source_color = vec4(.6, .3, 1., 1.);
uniform float mode = 0.0; // 0 black hole, 1 shock refraction, 2 bubble
void fragment() {
	float f = max(dot(NORMAL, VIEW), 0.);
	if (mode < .5) {
		float pull = pow(1. - abs(f - .0), 1.) ;
		vec2 dir = NORMAL.xy * vec2(1., -1.);
		vec2 uv = SCREEN_UV + dir * -.16 * smoothstep(0., .75, f) * strength;
		vec3 c = textureLod(screen, uv, 0.).rgb;
		float hole = smoothstep(.62, .66, f);
		float ring = smoothstep(.50, .60, f) * (1. - smoothstep(.62, .66, f));
		ALBEDO = c * (1. - hole) + (col.rgb * 2.5 + .6) * ring;
	} else {
		float rim = pow(1. - f, 2.5);
		vec2 uv = SCREEN_UV + NORMAL.xy * vec2(1., -1.) * .05 * strength * rim * 2.;
		vec3 c = textureLod(screen, uv, 0.).rgb;
		float hl = smoothstep(.93, .95, dot(NORMAL, normalize(vec3(-.5, .6, .6)))) * step(1.5, mode);
		ALBEDO = c + col.rgb * (smoothstep(.55, .65, rim) * .9 + rim * .35) * strength + hl;
	}
}