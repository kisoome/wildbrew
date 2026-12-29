uniform vec3 p0;
uniform vec3 p1;
uniform vec3 p2;
uniform vec3 p3;
uniform vec3 side_ = vec3(1., 0., 0.);
uniform float r0 = .06;
uniform float r1 = .06;
uniform float swell = 2.0;
uniform float bu = 0.0;   // a breath on its way up, and how big it is
uniform float ba = 0.0;
// a straight tube in (round y, one metre), a bent one out
void bend(inout vec3 v, inout vec3 n, float ang, float u, float grow) {
	float w = 1. - u;
	vec3 c = w * w * w * p0 + 3. * w * w * u * p1 + 3. * w * u * u * p2 + u * u * u * p3;
	vec3 t = normalize(3. * w * w * (p1 - p0) + 6. * w * u * (p2 - p1) + 3. * u * u * (p3 - p2) + vec3(1e-4));
	vec3 s = normalize(side_ - t * dot(side_, t));
	vec3 b = cross(s, t);
	vec2 q = vec2(cos(ang), sin(ang));
	n = normalize(s * q.x + b * q.y);
	v = c + n * (mix(r0, r1, pow(u, swell)) + ba * exp(-(u - bu) * (u - bu) * 200.) + grow);
}
