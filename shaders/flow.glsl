#[compute]
#version 450
// Water as columns joined by pipes. Every cell remembers how deep it is and how much runs out to each side.
layout(local_size_x = 16, local_size_y = 16) in;
layout(set = 0, binding = 0) uniform sampler2D bed;
layout(set = 0, binding = 1) uniform sampler2D paint;
layout(set = 0, binding = 2) uniform sampler2D first;            // water: how high it stands in lakes and streams, every four metres. Lava: how high it stands where it wells up
layout(set = 0, binding = 6) uniform sampler2D other;            // how deep the other one is here
layout(set = 0, binding = 7) uniform sampler2D made;             // the land as it was made
layout(set = 0, binding = 3, r32f) uniform image2D deep;
layout(set = 0, binding = 4, rgba16f) uniform image2D pipe;      // right, left, down, up
layout(set = 0, binding = 5, rgba16f) uniform image2D flow; // speed x, speed z, foam, depth
layout(set = 0, binding = 8) uniform sampler2D land;             // the land as one sees it from above. Over a tunnel that is not its floor
layout(set = 0, binding = 9, r8) uniform image2D over;           // is there open water on top of the roof of a tunnel?
layout(push_constant, std430) uniform P {
	ivec2 org; ivec2 size;
	int mode; float dt; float time; float hot;      // hot: this is lava. Thick, slow, and it cools
	vec4 p;      // x, z, radius, amount
	vec4 v;      // push x, push z, push outwards, 0
};
const float G = 16.0;
// places are counted from the corner of the world; the pictures hold 2 km of it and wrap round
#define M(c) ((c) & 2047)
float D(ivec2 c) { return imageLoad(deep, M(c)).r; }
float B(ivec2 c) { return texelFetch(bed, M(c), 0).r; }
bool ice(ivec2 c) { return hot < .5 && texelFetch(paint, M(c), 0).g > .4; }
// is there a spring here, and how high does it stand?
bool spring(ivec2 c, out float top) {
	if (hot > .5) {
		top = texelFetch(first, M(c), 0).r;
		return top > -900.;
	}
	vec2 q = (vec2(c) - 1.5) * .25, f = fract(q);
	ivec2 i = ivec2(floor(q));
	float s = 0., w = 0.;
	for (int k = 0; k < 4; k++) {
		ivec2 o = ivec2(k & 1, k >> 1);
		float v = texelFetch(first, clamp(i + o, ivec2(0), ivec2(2047, 3071)), 0).r;
		if (v < -900.) continue;
		float a = (o.x == 1 ? f.x : 1. - f.x) * (o.y == 1 ? f.y : 1. - f.y) + 1e-4;
		s += v * a; w += a;
	}
	top = w > 0. ? s / w : 0.;
	return texelFetch(made, M(c), 0).r < top;
}
bool in_(ivec2 c) { return all(greaterThanEqual(c, org)) && all(lessThan(c, org + size)); }

// how thick the lid on a tunnel is, floor to grass. 0: open to the sky
float lid(ivec2 c) { float l = texelFetch(land, M(c), 0).r - B(c); return l > 1.2 ? l : 0.; }
// a pool above a tunnel hands itself on from column to column, a little weaker each time, so that it ends when the pool does
float above(ivec2 c, float l) {
	float y = B(c) + l + .05, o = 0.;
	for (int i = 0; i < 4; i++) {
		ivec2 n = c + ivec2[4](ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1))[i];
		if (!in_(n)) continue;
		float d = D(n);
		if (d < .05 || B(n) + d < y) continue;
		o = max(o, lid(n) > 0. ? imageLoad(over, M(n)).r - .0118 : 1.);
	}
	return max(o, 0.);
}

float run(float old, ivec2 n, float b, float d, bool shut) {
	if (!in_(n) || ice(n)) return 0.;
	float bn = B(n), dn = D(n);
	if (shut && bn > b + 7. && lid(n) == 0.) return 0.;      // that is not the end of the tunnel, that is rock
	float dh = clamp((b + d) - (bn + dn), -5., 5.);
	float a = clamp(max(b + d, bn + dn) - max(b, bn), 0., 7.);     // how much of the pipe is under water
	if (hot > .5) {   // a thin sheet of it sticks where it is, a thick one creeps
		float hold = .13 * (1. - smoothstep(.10, .60, a));
		dh = sign(dh) * max(abs(dh) - hold, 0.);
		float h = old * mix(.62, .92, smoothstep(.1, 1.4, a)) + dt * G * dh * a;
		return a < .03 ? 0. : clamp(h, 0., a * 5.);
	}
	float f = old * mix(.94, .9975, smoothstep(.05, 1.2, a)) + dt * G * dh * a;
	return a < .004 ? 0. : clamp(f, 0., a * 14.);
}

void main() {
	ivec2 c = org + ivec2(gl_GlobalInvocationID.xy);
	if (!in_(c)) return;
	if (mode == 1) {           // what wants to go where
		float d = D(c), b = B(c);
		if (ice(c)) { imageStore(pipe, M(c), vec4(0.)); return; }
		vec4 f = imageLoad(pipe, M(c));
		bool shut = lid(c) > 0. && imageLoad(over, M(c)).r < .01;
		f = vec4(run(f.x, c + ivec2(1, 0), b, d, shut), run(f.y, c - ivec2(1, 0), b, d, shut), run(f.z, c + ivec2(0, 1), b, d, shut), run(f.w, c - ivec2(0, 1), b, d, shut));
		float o = (f.x + f.y + f.z + f.w) * dt;
		if (o > d) f *= d / max(o, 1e-6);     // nobody gives more than they have
		imageStore(pipe, M(c), f);
	} else if (mode == 2) {    // and then it goes
		float d = D(c);
		vec4 f = imageLoad(pipe, M(c));
		float l = in_(c - ivec2(1, 0)) ? imageLoad(pipe, M(c - ivec2(1, 0))).x : 0.;
		float r = in_(c + ivec2(1, 0)) ? imageLoad(pipe, M(c + ivec2(1, 0))).y : 0.;
		float u = in_(c - ivec2(0, 1)) ? imageLoad(pipe, M(c - ivec2(0, 1))).z : 0.;
		float w = in_(c + ivec2(0, 1)) ? imageLoad(pipe, M(c + ivec2(0, 1))).w : 0.;
		float was = d;
		d = max(0., d + dt * (l + r + u + w - f.x - f.y - f.z - f.w));
		float top, dug = texelFetch(made, M(c), 0).r - B(c);
		if (spring(c, top)) {       // rivers and the sea never run dry, and swallow what comes back. Lava wells up again, slowly
			float t = max(0., top - B(c));
			if (hot > .5) d += clamp((t - d) * .8, -.25, .30) * dt;
			else d = mix(d, t, 1. - exp(-dt * (d < t ? 5. : .55)));
		} else if (hot > .5) {
			d = max(d - dt * (dug < .7 ? .014 : .003), 0.);      // it cools and is gone
		} else {
			if (dug < .7) d -= dt * .055;                     // a meadow drinks what lands on it. A hole keeps it
			else if (d < .2) d -= dt * .02;
			d = max(d, 0.);
		}
		float o = texelFetch(other, M(c), 0).r;
		if (o > .02) d = max(0., d - dt * (hot > .5 ? .5 : 1.6) * min(1., o * 3.));      // where the two meet both go up in steam
		vec2 s = vec2(l - f.y + f.x - r, u - f.w + f.z - w) * .5 / max(.5 * (d + was), .12);
		s = clamp(s, vec2(-16.), vec2(16.));
		float foam = smoothstep(2.2, 10., length(s)) * smoothstep(.0, .12, d);
		imageStore(deep, M(c), vec4(d, 0., 0., 0.));
		float roof = lid(c), up = 0.;
		if (roof > 0.) {        // under a roof it presses, but it does not come through the rock
			float t_;
			up = spring(c, t_) ? 1. : above(c, roof);
			if (up < .01) d = min(d, roof - .4);
		}
		imageStore(over, M(c), vec4(up));
		imageStore(flow, M(c), vec4(s, foam, d));
	} else if (mode == 5) {    // deep water is thick: neighbours even out, so it swells instead of bristling
		float d = imageLoad(flow, M(c)).a, b = B(c);
		if (d < .25 || ice(c) || lid(c) > 0.) return;
		float s = 0.;
		for (int i = 0; i < 4; i++) {
			ivec2 n = c + ivec2[4](ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1))[i];
			if (!in_(n) || ice(n) || lid(n) > 0.) continue;
			float dn = imageLoad(flow, M(n)).a;
			if (dn > .25) s += clamp((B(n) + dn) - (b + d), -1.5, 1.5) * smoothstep(.25, 1., min(d, dn));
		}
		imageStore(deep, M(c), vec4(max(0., D(c) + s * .06), 0., 0., 0.));
	} else if (mode == 3) {    // somebody pours, or throws it out of the way
		vec2 q = vec2(c) - p.xy;
		float k = max(0., 1. - dot(q, q) / (p.z * p.z));
		if (k <= 0.) return;
		float d = D(c);
		d = max(0., d + p.w * k * (p.w > 0. ? 1. : sqrt(k)));
		vec2 s = (v.xy + normalize(q + .001) * v.z) * k * min(d, 6.);
		imageStore(deep, M(c), vec4(d, 0., 0., 0.));
		imageStore(pipe, M(c), imageLoad(pipe, M(c)) + max(vec4(s.x, -s.x, s.y, -s.y), vec4(0.)));
	} else {                   // as it was in the beginning
		vec2 q = vec2(c) - p.xy;
		float k = p.z > 9000. ? 1. : p.w * clamp((1. - length(q) / p.z) * 3., 0., 1.);
		float top;
		float d = mix(D(c), spring(c, top) ? max(0., top - texelFetch(made, M(c), 0).r) : 0., k);
		imageStore(deep, M(c), vec4(d, 0., 0., 0.));
		imageStore(pipe, M(c), imageLoad(pipe, M(c)) * (1. - k));
		imageStore(over, M(c), vec4(0.));
		imageStore(flow, M(c), vec4(0., 0., 0., d));
	}
}
