shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, blend_premul_alpha;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float strength = 1.0;
uniform vec4 col : source_color = vec4(.6, .3, 1., 1.);
uniform float mode = 0.0; // 0 black hole, 1 shock refraction, 2 bubble
varying flat float within;      // whoever looks is inside of it
void vertex() { within = step(distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz), length(MODEL_MATRIX[0].xyz) * .995); }
void fragment() {
	if (!FRONT_FACING && (within < .5 || mode > .5)) discard;
	float f = max(dot(NORMAL, VIEW), 0.);
	if (mode < .5) {
		float pull = pow(1. - abs(f - .0), 1.) ;
		vec2 dir = NORMAL.xy * vec2(1., -1.);
		vec2 uv = SCREEN_UV + dir * -.16 * smoothstep(0., .75, f) * strength;
		vec3 c = textureLod(screen, uv, 0.).rgb;
		float hole = FRONT_FACING ? smoothstep(.62, .66, f) : 1.;      // from in there: nothing, wherever you look
		float ring = smoothstep(.50, .60, f) * (1. - hole);
		ALBEDO = c * (1. - hole) + (col.rgb * 2.5 + .6) * ring;
		ALPHA = 1.;
	} else {
		float rim = pow(1. - f, 2.5);
		vec2 uv = SCREEN_UV + NORMAL.xy * vec2(1., -1.) * .05 * strength * rim * 2.;
		vec3 c = textureLod(screen, uv, 0.).rgb;
		float hl = smoothstep(.93, .95, dot(NORMAL, normalize(vec3(-.5, .6, .6)))) * step(1.5, mode);
		// only the edge bends light. The middle is left alone: the picture it bends has no beams or sparks in it, and they went out in there
		float k = smoothstep(.18, .55, rim) * clamp(strength, 0., 1.);
		ALBEDO = c * k + col.rgb * (smoothstep(.55, .65, rim) * .9 + rim * .35) * strength + hl;
		ALPHA = k;
	}
}