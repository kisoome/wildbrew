// Two-tone cel light. Sun = one crisp step, lamps & spells = glowing rings.
void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		vec4 vp = INV_PROJECTION_MATRIX * vec4(FRAGCOORD.xy / VIEWPORT_SIZE * 2. - 1., FRAGCOORD.z, 1.);
		vec3 wq = (INV_VIEW_MATRIX * vec4(vp.xyz / vp.w, 1.)).xyz;
		float cl = textureLod(noise_tex, (wq.xz - sun_vec.xz / max(sun_vec.y, .3) * wq.y) * .0011 + fx_time * vec2(.0021, .0012), 0.).r; // clouds sail over the land
		float b = smoothstep(.02, .10, ndl) * smoothstep(.30, .55, ATTENUATION) * mix(1., .38, smoothstep(.545, .60, cl) * (1. - luna_at.x));
		DIFFUSE_LIGHT += b * LIGHT_COLOR / PI;
	} else {
		float v = ATTENUATION * clamp(ndl * .6 + .4, 0., 1.);
		float b = smoothstep(.015, .035, v) * .16 + smoothstep(.12, .15, v) * .30 + smoothstep(.40, .45, v) * .54;
		DIFFUSE_LIGHT += b * LIGHT_COLOR / PI;
	}
	#ifdef SPEC
	float s = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.), spec_pow);
	SPECULAR_LIGHT += smoothstep(.45, .55, s) * ATTENUATION * spec_amt * LIGHT_COLOR / PI;
	#endif
}