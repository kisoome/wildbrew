// One side of a cut.   Whatever lies behind the plane is gone, and what the plane went through looks solid:
// a line of sight that meets the far wall from within must have come in through the cut, so it shows the cut face.
uniform vec4 clip;            // direction, distance: kept where dot(p, clip.xyz) > clip.w
uniform float inner = 3.;     // 1 wood, 2 stone, 3 whatever it was made of
uniform vec3 core;            // the middle of the trunk, in the world
uniform float hot = 0.;       // fresh off the blade
varying vec3 cwp;
bool cap(vec3 cam, out vec3 q) {
	vec3 d = cwp - cam;
	float k = dot(clip.xyz, d);
	float t = (clip.w - dot(clip.xyz, cam)) / (abs(k) < 1e-5 ? 1e-5 : k);
	q = cam + d * t;
	return t > 0. && t < 1.;
}
vec3 inside(vec3 q, vec3 own) {
	vec3 r = q - core;
	r -= clip.xyz * dot(r, clip.xyz);
	float l = length(r);
	float n = texture(noise_tex, r.xz * .35 + r.xy * .21 + .3).r;
	if (inner < 1.5) {
		float ring = band(fract(l * 6.5 + (n - .5) * 1.6), .66, .10);
		vec3 c = mix(vec3(.66, .43, .22), vec3(.47, .27, .125), ring);
		return mix(vec3(.36, .19, .085), c, smoothstep(.02, .07, l));
	}
	if (inner < 2.5) return own * mix(1.12, 1.45, band(n, .5, .05)) + .03;
	return mix(own * 1.25, vec3(dot(own, vec3(.33))) + .25, .22) * mix(.9, 1.06, band(n, .5, .06));
}
