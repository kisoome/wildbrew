shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, world_vertex_coords, cull_disabled;
#include "res://shaders/horde.gdshaderinc"
// One of very many, so far off that a picture will do: eight sides of it, and a few steps of its run (guise.gd takes them)
uniform sampler2D album : source_color, filter_linear_mipmap, repeat_disable;
uniform float gold = 0.0;
uniform vec4 cells[24];      // first row, how many
varying vec2 how;
varying vec4 side;      // to its right, and how far that way
void vertex() {
	int s = int(INSTANCE_CUSTOM.x + .5);
	ivec2 o = ivec2((s % 64) * 5, s / 64);
	vec4 a = texelFetch(state_tex, o, 0), b = texelFetch(state_tex, o + ivec2(1, 0), 0), c = texelFetch(state_tex, o + ivec2(2, 0), 0);
	vec4 d = texelFetch(state_tex, o + ivec2(3, 0), 0), e = texelFetch(state_tex, o + ivec2(4, 0), 0);
	float dt = now_ - a.w, u = dt / max(b.w, .001);
	vec3 p = mix(a.xyz, b.xyz, clamp(u, 0., 1.4));
	vec2 to = CAMERA_POSITION_WORLD.xz - p.xz;
	float turn = mix(c.x, c.y, clamp(u, 0., 1.)) - atan(to.x, to.y);
	float col = mod(floor(turn / 6.28318 * 8. + .5), 8.);
	vec4 cl = cells[int(d.x + .5)];
	float row = cl.x + min(floor(fract(d.y + dt * d.z) * cl.y), cl.y - 1.);
	vec2 r = normalize(vec2(to.y, -to.x));
	vec2 q = VERTEX.xy;      // -.5 to .5, 0 to 1
	VERTEX = c.z < .01 ? vec3(0., -9999., 0.) : p + (vec3(r.x, 0., r.y) * q.x * 1.7 + vec3(0., q.y * 2.3375 - .35, 0.)) * c.z;
	NORMAL = normalize(vec3(to.x, 0., to.y));
	side = vec4(r.x, 0., r.y, clamp(q.x / .20, -1., 1.));
	UV = vec2((col + q.x + .5) / 8., (row + 1. - q.y) / 6.);
	how = vec2(c.w, 1. - smoothstep(.05, .18, now_ - e.w));
}
void fragment() {
	vec4 t = texture(album, UV);
	if (t.a < .42) discard;
	vec3 c = t.rgb;
	if (how.x > .01) c = mix(c, vec3(.5, .8, 1.), how.x * .7);
	ALBEDO = c * (1. - how.y * .8);
	// as round as whoever it is a picture of, for the sun to have a side to shine on
	vec3 w = (INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.)).xyz;
	w = normalize(w * sqrt(1.02 - side.w * side.w) + side.xyz * side.w + vec3(0., .25, 0.));
	NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.)).xyz);
	vec3 amb = mix(vec3(.40, .42, .66), vec3(.24, .26, .52), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	EMISSION = mix(c * amb * 1.1, vec3(1.6), how.y * .8);
	EMISSION += gold * smoothstep(.55, .95, abs(side.w)) * vec3(.7, .47, .1);
	ROUGHNESS = 1.;
}
#include "res://shaders/toonlight.gdshaderinc"
