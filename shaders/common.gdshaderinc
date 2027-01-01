global uniform sampler2D hmap : filter_linear, repeat_enable;
global uniform sampler2D pmap : filter_linear, repeat_enable;
global uniform sampler2D cmap : filter_linear_mipmap_anisotropic, repeat_disable;
global uniform sampler2D kmap : filter_linear_mipmap_anisotropic, repeat_disable;
global uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform sampler2D bedmap : filter_linear, repeat_enable;
global uniform sampler2D flowmap : filter_linear, repeat_enable;
global uniform sampler2D lavamap : filter_linear, repeat_enable;
global uniform vec3 pool_at;
global uniform sampler2D holes : filter_nearest, repeat_enable;
global uniform sampler2D hfar : filter_linear, repeat_disable;
global uniform sampler2D lvlmap : filter_nearest, repeat_disable;
global uniform vec4 win;      // the part of the world that is known metre by metre: from, to
global uniform sampler2D rock_tex : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec3 player_pos;
global uniform sampler2D lane_tex : filter_linear, repeat_disable;     // trodden ways, in pictures of 32 m (lanes.gd)
global uniform sampler2D lane_map : filter_nearest, repeat_disable;    // and which picture lies where
global uniform vec3 cam_pos;
global uniform float fx_time;
global uniform vec4 mood;
global uniform vec3 sun_vec;
global uniform float night;
global uniform vec4 weather;     // how overcast, how wet the ground is, how much a storm hides, lightning
global uniform vec4 haze;        // the colour of the air, and how thick a storm makes it
global uniform float wind_amt;
global uniform sampler2D luna : filter_linear, repeat_enable;       // the ground of the moon
global uniform sampler2D luna_p : filter_linear, repeat_enable;     // and what has been done to it
global uniform float drowned;    // 1: your eye is under water
global uniform vec4 luna_at;     // 1: that is where you are

// The pictures of what is close hold 2 km and wrap round, so a place always has the same spot in them. Those of the whole world do not
vec2 wuv(vec2 p) { return (p + .5) / 2048.; }
vec2 cuv(vec2 p) { return (p + 4096.) / vec2(8192., 12288.); }
// beyond the edge of the map there is only the sea
bool off_map(vec2 p) { return abs(p.x) > 4090. || p.y < -4090. || p.y > 8184.; }
bool here(vec2 p) { return luna_at.x < .5 && all(greaterThan(p, win.xy)) && all(lessThan(p, win.zw)); }
float land(vec2 p) { return luna_at.x > .5 ? textureLod(luna, (p + .5) / 1024., 0.).r : here(p) ? textureLod(hmap, wuv(p), 0.).r : textureLod(hfar, (p + 4097.5) / vec2(8192., 12288.), 0.).r; }
// how high the water stands here when nobody has touched it
float level(vec2 p) { if (luna_at.x > .5) return -99.; float l = textureLod(lvlmap, cuv(p), 0.).r; return l < -900. ? 0. : l; }
vec3 land_n(vec2 p, float e) {
	return normalize(vec3(land(p - vec2(e, 0.)) - land(p + vec2(e, 0.)), 2. * e, land(p - vec2(0., e)) - land(p + vec2(0., e))));
}
float lane(vec2 p) {
	vec2 q = p / 32. + 128.;
	vec2 m = floor(texelFetch(lane_map, ivec2(q), 0).rg * 255. + .5);
	if (m.x < .5) return 0.;
	return textureLod(lane_tex, ((vec2(m.x - 1., m.y) * 132. + 2.) + fract(q) * 128.) / vec2(textureSize(lane_tex, 0)), 0.).r;
}
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float band(float v, float at, float soft) { return smoothstep(at - soft, at + soft, v); }
// terracotta layers of the mesa, bottom to top, over and over
const vec3 MESA[30] = vec3[30](
	vec3(.66,.22,.07), vec3(.66,.22,.07), vec3(.90,.52,.13), vec3(.66,.22,.07), vec3(.46,.10,.06), vec3(.46,.10,.06), vec3(.93,.74,.58), vec3(.72,.30,.11), vec3(.72,.30,.11), vec3(.25,.105,.07),
	vec3(.66,.22,.07), vec3(.88,.50,.12), vec3(.88,.50,.12), vec3(.70,.27,.09), vec3(.52,.40,.42), vec3(.93,.74,.58), vec3(.52,.12,.07), vec3(.66,.22,.07), vec3(.66,.22,.07), vec3(.66,.22,.07),
	vec3(.92,.58,.18), vec3(.46,.10,.06), vec3(.72,.30,.11), vec3(.72,.30,.11), vec3(.93,.76,.62), vec3(.27,.12,.08), vec3(.70,.27,.09), vec3(.70,.27,.09), vec3(.55,.14,.08), vec3(.86,.44,.12));
vec3 mesa(float y, float wob, float w) {
	float q = (y + 40.) * .92 + wob;
	int i = int(floor(q));
	float f = fract(q);
	vec3 a = MESA[(i + 299) % 30], b = MESA[(i + 300) % 30];
	return mix(a, b, smoothstep(0., clamp(w, .06, 1.), f));
}
// chiselled stone seen from the side, so steep walls never smear. returns tone, crack; bends the normal
vec2 stone(vec3 p, inout vec3 n, float scale, float amt) {
	vec3 b = abs(n); b.y *= .35; b = pow(b, vec3(5.)); b /= b.x + b.y + b.z;
	vec4 x = texture(rock_tex, vec2(p.z, -p.y) * scale), z = texture(rock_tex, vec2(p.x + 5.3, -p.y) * scale), y = texture(rock_tex, p.xz * scale);
	vec4 k = x * b.x + z * b.z + y * b.y;
	n = normalize(n + amt * (b.x * vec3(0., .5 - x.g, x.r - .5) + b.z * vec3(z.r - .5, .5 - z.g, 0.) + b.y * vec3(y.r - .5, 0., y.g - .5)) * 2.);
	return k.ba;
}
