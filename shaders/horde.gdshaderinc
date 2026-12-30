// One of very many. Where it stands, which way it looks and what its limbs are doing comes out of two textures; the processor only says so now and then.
#include "res://shaders/common.gdshaderinc"
uniform sampler2D state_tex : filter_nearest, repeat_disable;
uniform sampler2D anim_tex : filter_nearest, repeat_disable;
uniform vec4 clips[24];      // first row, how many, goes round, -
uniform float now_ = 0.0;
uniform float few = 0.0;     // 1: far off, two joints are plenty
void limbs(vec4 c, float ph, vec4 bi, vec4 bw, float k, inout vec4 A, inout vec4 B, inout vec4 C) {
	int n = int(c.y);
	float f = c.z > .5 ? fract(ph) * c.y : clamp(ph, 0., 1.) * (c.y - 1.);
	int f0 = min(int(f), n - 1);
	int f1 = c.z > .5 ? (f0 + 1) % n : min(f0 + 1, n - 1);
	float u = f - float(f0);
	int r0 = int(c.x) + f0, r1 = int(c.x) + f1;
	int m = few > .5 ? 2 : 4;
	float sum = few > .5 ? max(bw.x + bw.y, .001) : max(bw.x + bw.y + bw.z + bw.w, .001);
	for (int i = 0; i < m; i++) {
		float w = bw[i] / sum * k;
		if (w < .004) continue;
		int x = int(bi[i] * 255. + .5) * 3;
		A += w * mix(texelFetch(anim_tex, ivec2(x, r0), 0), texelFetch(anim_tex, ivec2(x, r1), 0), u);
		B += w * mix(texelFetch(anim_tex, ivec2(x + 1, r0), 0), texelFetch(anim_tex, ivec2(x + 1, r1), 0), u);
		C += w * mix(texelFetch(anim_tex, ivec2(x + 2, r0), 0), texelFetch(anim_tex, ivec2(x + 2, r1), 0), u);
	}
}
// x: how frozen, y: how hurt
vec2 stand(inout vec3 v, inout vec3 n, float slot_, vec4 bi, vec4 bw) {
	int s = int(slot_ + .5);
	ivec2 o = ivec2((s % 64) * 5, s / 64);
	vec4 a = texelFetch(state_tex, o, 0), b = texelFetch(state_tex, o + ivec2(1, 0), 0), c = texelFetch(state_tex, o + ivec2(2, 0), 0);
	vec4 d = texelFetch(state_tex, o + ivec2(3, 0), 0), e = texelFetch(state_tex, o + ivec2(4, 0), 0);
	if (c.z < .01) {
		v = vec3(0., -9999., 0.);
		return vec2(0.);
	}
	float dt = now_ - a.w;
	float u = clamp(dt / max(b.w, .001), 0., 1.);
	vec4 A = vec4(0.), B = vec4(0.), C = vec4(0.);
	float k = smoothstep(0., .16, now_ - d.w);
	limbs(clips[int(d.x + .5)], d.y + dt * d.z, bi, bw, k, A, B, C);
	if (k < .99) limbs(clips[int(e.x + .5)], e.y + dt * e.z, bi, bw, 1. - k, A, B, C);
	vec4 q = vec4(v, 1.);
	v = vec3(dot(A, q), dot(B, q), dot(C, q)) * c.z;
	n = normalize(vec3(dot(A.xyz, n), dot(B.xyz, n), dot(C.xyz, n)) + vec3(1e-5));
	float y = mix(c.x, c.y, u), sn = sin(y), cs = cos(y);
	v = vec3(v.x * cs + v.z * sn, v.y, v.z * cs - v.x * sn) + mix(a.xyz, b.xyz, clamp(dt / max(b.w, .001), 0., 1.4));      // (the next word may be a little late: on it goes)
	n = vec3(n.x * cs + n.z * sn, n.y, n.z * cs - n.x * sn);
	return vec2(c.w, 1. - smoothstep(.05, .18, now_ - e.w));
}
