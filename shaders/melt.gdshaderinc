// somebody running down into a puddle: feet first, the top of the head last
uniform vec4 melt = vec4(0.);   // where they stand, how far it has got

// moves a point of the world, turns its normal, says how much of it is slime by now
float run_down(inout vec3 p, inout vec3 n) {
	vec2 r = p.xz - melt.xz;
	float len = max(length(r), .0005);
	float h = p.y - melt.y;
	float slow = .5 + .5 * sin(p.x * 5. + 1.) * sin(p.z * 4. + h * 2.);      // no two sides of them at quite the same time
	float s = smoothstep(0., 1., clamp(melt.w * 1.12 - .12 * slow, 0., 1.));
	float nh = h * (1. - s);
	float g = smoothstep(0., .45, melt.w) * exp(-max(nh, 0.) / .24);
	float wide = max(len, mix(.45, 1.12, melt.w) * len / (len + .15));
	p.xz = melt.xz + r / len * mix(len, wide, g);
	p.y = melt.y + nh + .02 * s;
	n = normalize(mix(n, vec3(r.x / len * .5, 1., r.y / len * .5), g * .85));
	return clamp(melt.w * 1.7 - nh * .75, 0., 1.) * step(.001, melt.w);
}
