// Two-tone cel light. Sun = one crisp step, lamps & spells = glowing rings.
void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float b = smoothstep(.02, .10, ndl) * smoothstep(.30, .55, ATTENUATION);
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