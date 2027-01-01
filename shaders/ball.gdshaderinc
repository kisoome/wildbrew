// Flat ground bent round a ball, the way it looks from wherever the eye is. Squares inside squares, each twice as coarse as the last.
// VERTEX.xz counts steps from the middle, 48 each way
uniform vec2 at;             // the point under the eye, on the flat map
uniform float R = 326.;      // how large the ball is
uniform float level_r = 0.;  // so far around the eye it stays flat
instance uniform vec3 grid = vec3(0., 0., 1.);        // the middle of this square, and one step
instance uniform vec4 inner = vec4(1., 1., -1., -1.); // the finer one lies here
varying vec2 gp;
varying vec3 vw;
varying vec3 vup;
vec2 lattice(vec2 v) {
	float m = smoothstep(.72, .96, max(abs(v.x), abs(v.y)) / 48.);      // towards the edge it turns into the next one
	return grid.xy + (v - mod(v, 2.) * m) * grid.z;
}
vec3 bend(vec2 g, float h, out vec3 upw) {
	vec2 d = g - at;
	float s = length(d);
	vec2 dir = s > .0001 ? d / s : vec2(0.);
	float a = min(max(s - level_r, 0.) / R, 3.05);
	upw = vec3(dir.x * sin(a), cos(a), dir.y * sin(a));
	vec2 q = dir * (min(s, level_r) + sin(a) * (R + h));
	return vec3(q.x, cos(a) * (R + h) - R, q.y);
}
bool finer() { return all(greaterThan(gp, inner.xy)) && all(lessThan(gp, inner.zw)); }
