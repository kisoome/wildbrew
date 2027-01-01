shader_type canvas_item;
// The map. What no kettle has been lit for yet lies under steam: no land, no roads, only where one country ends and the next begins.
uniform vec2 kettle[10];        // where they stand, in metres
uniform float lit[10];          // 0: under steam, 1: blown clear, and in between it is blowing
uniform float open_all = 0.;
uniform float metres = 8.;     // in one pixel of the screen
uniform float now = 0.;
float h2(vec2 p) {
	p = fract(p * vec2(.1031, .1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.31);
}
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(h2(i), h2(i + vec2(1., 0.)), f.x), mix(h2(i + vec2(0., 1.)), h2(i + vec2(1., 1.)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0., w = .5;
	for (int i = 0; i < 4; i++) {
		a += soft(p) * w;
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.3;
		w *= .5;
	}
	return a / .94;
}
// (life.gd, bent, has to say the same)
vec2 bent(vec2 p) {
	return p + 120. * vec2(sin(p.y / 310. + 1.) + .5 * sin(p.y / 137. + p.x / 190.), sin(p.x / 290. + 2.) + .5 * sin(p.x / 121. - p.y / 170.));
}
void fragment() {
	vec2 p = UV * vec2(8192., 12288.) - 4096.;
	vec3 land = texture(TEXTURE, UV).rgb;
	vec2 q = bent(p);
	int a = 0, b = 0;
	float da = 1e9, db = 1e9;
	for (int i = 0; i < 10; i++) {
		float d = distance(q, kettle[i]);
		if (d < da) { db = da; b = a; da = d; a = i; }
		else if (d < db) { db = d; b = i; }
	}
	float edge = (db - da) * .5;       // how far it is to the next country
	float puff = fbm(p / 420. + vec2(now * .010, -now * .014));
	float curl = fbm(p / 250. + puff * 2.4 + vec2(-now * .012, now * .008));
	// clear from the kettle outwards, and frayed where the next one's steam comes over the border
	float mine_ = lit[a], other = lit[b];
	float clear_ = mine_ >= .999 ? 1. : smoothstep(0., 260., mine_ * 4200. - distance(p, kettle[a]) + (curl - .5) * 700. - 200.) * step(.001, mine_);
	float over = (1. - other) * smoothstep(95., 0., edge + (curl - .5) * 130.);
	clear_ *= 1. - over;
	clear_ = max(clear_, open_all);
	vec3 steam = mix(vec3(.105, .070, .185), vec3(.205, .150, .315), smoothstep(.30, .74, curl));
	steam = mix(steam, vec3(.33, .26, .46), smoothstep(.60, .86, curl * .7 + puff * .42) * .55);
	float w = max(metres, 1.);
	float dash = smoothstep(.35, .5, abs(fract((p.x + p.y) / (w * 15.)) - .5) * 2.);
	steam = mix(steam, vec3(.72, .60, .86), smoothstep(w * 1.7, w * .7, edge) * dash * .50 * (1. - mine_) * (1. - other));
	float rim = clear_ * (1. - clear_) * 4.;
	COLOR = vec4(mix(steam, land, clear_) + vec3(.20, .16, .26) * rim * .5 * (1. - open_all), 1.);
}
