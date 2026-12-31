shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, shadows_disabled, cull_disabled, skip_vertex_transform;
#include "res://shaders/common.gdshaderinc"
// Anything far enough away is a photograph of itself, taken from eight sides and two heights when the game started (flats.gd).
// The light on it is today's. INSTANCE_CUSTOM: how charred, embers, which picture, from how far away (0: as the picture says)
uniform sampler2DArray shots : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2DArray norms : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D facts : filter_nearest, repeat_disable;
uniform float from = 0.0;     // of all of them
uniform float till = 1e9;
uniform float grow = 0.0;
varying flat vec4 cell;       // layer, u, v, how wide
varying flat vec2 turn;       // which side, and how close to the next one
varying flat float row;
varying flat vec4 cu;
varying flat vec3 rr;
varying flat vec3 uu;
varying flat vec3 ff;
varying flat vec3 tone;
varying flat float show;
varying vec2 q;
void vertex() {
	cu = INSTANCE_CUSTOM;
	int id = int(cu.z + .5);
	cell = texelFetch(facts, ivec2(0, id), 0);
	vec4 f = texelFetch(facts, ivec2(1, id), 0);     // half as wide, middle, from, 1: a rock, wearing the colours of its surroundings
	vec3 io = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 c = io + vec3(0., f.y * s, 0.);
	vec3 v = CAMERA_POSITION_WORLD - c;
	float d = distance(io, cam_pos);      // the same distance as the real one goes by, or there would be both or neither
	float a = max(from, cu.w > .5 && cu.w != 2. ? cu.w : f.z);
	show = clamp((d - a + 1.5) / 9. + 1., 0., 1.) * clamp((till - d) / 60., 0., 1.);
	float H = f.x * s * mix(1., 1.4, grow * smoothstep(1500., 3600., d));
	ff = normalize(v);
	rr = normalize(vec3(v.z, 0., -v.x));
	uu = cross(ff, rr);
	float yaw = atan(MODEL_MATRIX[2].x, MODEL_MATRIX[2].z);
	float az = (atan(v.x, v.z) - yaw) / 0.7853982;
	turn = vec2(mod(floor(az + .5), 8.), fract(az + .5) - .5);
	row = step(.48, ff.y);
	q = VERTEX.xy;
	tone = vec3(mix(.86, 1.13, h21(floor(io.xz * 1.7))));
	if (f.w > .5) tone *= textureLod(kmap, cuv(io.xz), 0.).rgb * 2.;
	vec3 w = c + ff * H * .35 + rr * q.x * H * mix(1., .5, cu.x) + uu * q.y * H;
	if (show <= 0. || s < .01 || cell.w <= 0.) w = vec3(0., -9000., 0.);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.)).xyz;
}
void fragment() {
	float h = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(.06711056, .00583715))));
	if (h >= show) discard;
	float side = turn.x;
	if (abs(turn.y) > .47 + .06 * h) side = mod(side + sign(turn.y) + 8., 8.);
	vec2 uv = vec2(cell.y + (side + q.x * .5 + .5) * cell.w, cell.z + (row + .5 - q.y * .5) * cell.w);
	vec2 g = vec2(q.x, -q.y) * .5 * cell.w;      // how fine the picture is here. Taken before the sides are mixed: between two of them it would jump, and the tree be gone
	vec2 gx = dFdx(g), gy = dFdy(g);
	vec4 p = textureGrad(shots, vec3(uv, cell.x), gx, gy);
	if (p.a < .42) discard;
	vec4 m = textureGrad(norms, vec3(uv, cell.x), gx, gy);
	vec3 c = p.rgb / p.a * tone;
	vec3 k = m.rgb / max(m.a, .05);
	vec2 nx = k.xy * 2. - 1.;
	vec3 wn = normalize(rr * nx.x + uu * nx.y + ff * sqrt(max(.02, 1. - dot(nx, nx))));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.)).xyz);
	float lamp = k.z * (1. - cu.x);
	c = mix(c, vec3(.030, .022, .026), smoothstep(0., .6, cu.x));
	ALBEDO = c;
	vec3 amb = mix(vec3(.40, .42, .66), vec3(.24, .26, .52), night);
	amb = mix(amb, mood.rgb * .8 + .1, mood.a * .6);
	EMISSION = c * amb * (1. + .22 * wn.y) + c * 1.7 * lamp + vec3(2., .62, .09) * cu.y * .4;
	ROUGHNESS = 1.;
}
#include "res://shaders/toonlight.gdshaderinc"
