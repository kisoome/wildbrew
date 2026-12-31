shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
global uniform vec4 mood;
global uniform vec3 sun_vec;
global uniform float night;
global uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform vec4 weather;
uniform vec4 col : source_color = vec4(.42, .55, .80, 1.);
uniform float haze = .5;
uniform float top = 160.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float dusk = smoothstep(.45, .05, abs(sun_vec.y));
	vec3 hor = mix(vec3(.82, .90, .95), vec3(.13, .12, .34), night);
	hor = mix(hor, vec3(1.15, .52, .25), dusk * .75);
	float l = step(.12, dot(wn, normalize(sun_vec)));
	vec3 c = mix(col.rgb, col.rgb * .25 + vec3(.02, .02, .10), night) * mix(.80, 1.10, l);
	float n = texture(noise_tex, wp.xz * .004).r;
	c = mix(c, mix(vec3(.96, .97, 1.), vec3(.30, .34, .6), night) * mix(.82, 1.04, l), step(top * (.62 + n * .22), wp.y));
	float h = clamp(1. - wp.y / (top * .55), 0., 1.);
	c = mix(c, hor, clamp(haze + h * .75, 0., 1.));
	c = mix(c, vec3(dot(c, vec3(.33))) * .8, max(weather.x * .4, weather.z));
	c = mix(c, mood.rgb * .8, mood.a * .75);
	ALBEDO = c;
}