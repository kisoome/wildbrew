shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
uniform int shape = 0;
uniform bool board = true;
uniform float power = 2.0;
void vertex() {
	if (board) {
		float s = length(MODEL_MATRIX[0].xyz);
		float a = INSTANCE_CUSTOM.x;
		vec2 v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * s;
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1., 0., 0., 0.), vec4(0., 1., 0., 0.), vec4(0., 0., 1., 0.), MODEL_MATRIX[3]);
		VERTEX = vec3(v, 0.);
	}
}
void fragment() {
	vec2 p = UV * 2. - 1.;
	float d = length(p), a = 0., w = 0.;
	if (shape == 0) { a = 1. - smoothstep(.82, .9, d); w = 1. - smoothstep(.4, .5, d); }
	else if (shape == 1) { float k = pow(abs(p.x), .55) + pow(abs(p.y), .55); a = 1. - smoothstep(.92, 1., k); w = 1. - smoothstep(.6, .7, k); }
	else if (shape == 2) { float k = abs(p.x) * 2.3 / max(1. - p.y * p.y, .01); a = 1. - smoothstep(.9, 1., k); w = 1. - smoothstep(.05, .12, abs(p.x)); w *= .6; }
	else if (shape == 3) { a = smoothstep(.70, .76, d) * (1. - smoothstep(.92, .98, d)); a = max(a, 1. - smoothstep(.16, .2, length(p - vec2(-.35, -.35)))); w = a; }
	else if (shape == 4) { float t = atan(p.y, p.x); float q = abs(fract(t / 1.0472) - .5) * 1.0472; float y = d * sin(q), x = d * cos(q); a = 1. - smoothstep(.06, .10, min(y, max(abs(y - abs(x - .6) * .9), abs(x - .55) - .2))); a *= step(d, .95); w = a; }
	else if (shape == 5) { a = 1. - smoothstep(.0, 1., d); a *= a; w = 0.; }
	else if (shape == 6) { vec2 q = vec2(p.x, p.y * .5); float k = length(vec2(q.x * (1.4 + p.y * 1.0), p.y * .9)); a = 1. - smoothstep(.75, .85, k); w = 1. - smoothstep(.2, .3, length(p - vec2(-.15, .25))); }
	else if (shape == 7) { a = max(1. - smoothstep(.24, .3, length(p - vec2(-.3, .55))), step(abs(p.x + .02), .07) * step(abs(p.y - .0), .6)); a = max(a, step(abs(p.x - .18), .22) * step(abs(p.y + .5 - p.x * .3), .13)); w = 0.; }
	else if (shape == 8) { vec2 q = vec2(abs(p.x), -p.y + .25); float k = length(q - vec2(.38, .2)) - .45; float t = max((q.x * .78 + -q.y * .62) - .42, q.y - .2); a = 1. - smoothstep(0., .06, min(k, t)); w = 0.; }
	else if (shape == 9) { float k = max(abs(p.x + p.y * .35) * 2.6 + abs(p.y) * .55, abs(p.y - p.x * .5) * 1.05); a = 1. - smoothstep(.86, .92, k); w = step(p.x + p.y * .35, .04); } // bright steel shard
	if (a < .02) discard;
	ALBEDO = mix(COLOR.rgb * (1. + (power - 1.) * .2), min(COLOR.rgb * 1.3 + .3, vec3(1.35)), w);
	ALPHA = a * COLOR.a;
}