global uniform sampler2D hmap : filter_linear, repeat_disable;
global uniform sampler2D pmap : filter_linear, repeat_disable;
global uniform sampler2D cmap : filter_linear, repeat_disable;
global uniform sampler2D kmap : filter_linear, repeat_disable;
global uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform vec3 player_pos;
global uniform vec3 cam_pos;
global uniform float fx_time;
global uniform vec4 mood;
global uniform vec3 sun_vec;
global uniform float night;
global uniform float wind_amt;

const float WS = 2048.0;
vec2 wuv(vec2 p) { return (p + WS * .5 + .5) / WS; }
float land(vec2 p) { return textureLod(hmap, wuv(p), 0.0).r; }
vec3 land_n(vec2 p, float e) {
	return normalize(vec3(land(p - vec2(e, 0.)) - land(p + vec2(e, 0.)), 2. * e, land(p - vec2(0., e)) - land(p + vec2(0., e))));
}
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float band(float v, float at, float soft) { return smoothstep(at - soft, at + soft, v); }