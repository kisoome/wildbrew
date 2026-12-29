shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
// Plain defensive magic: a honeycomb of thin bright glass, held out in front.
uniform vec4 line : source_color = vec4(.62, 1., .98, 1.);
uniform vec4 pane : source_color = vec4(.20, .62, .72, 1.);
uniform vec4 hits[4];
uniform float open = 1.0;
uniform float left = 1.0;
uniform float gone = 0.0;
varying vec3 op;
vec4 hexa(vec2 p) {   // how far to the edge, how far from the middle, and which one
	vec2 s = vec2(1., 1.7320508);
	vec4 c = floor(vec4(p, p - vec2(.5, 1.)) / s.xyxy) + .5;
	vec4 h = vec4(p - c.xy * s, p - (c.zw + .5) * s);
	vec4 r = dot(h.xy, h.xy) < dot(h.zw, h.zw) ? vec4(h.xy, c.xy) : vec4(h.zw, c.zw + .5);
	vec2 a = abs(r.xy);
	return vec4(.5 - max(dot(a, s * .5), a.x), length(r.xy), r.zw);
}
void vertex() { op = VERTEX; }
void fragment() {
	vec3 n = normalize(op);
	if (n.z < .10) discard;
	vec2 uv = vec2(atan(n.x, n.z), asin(clamp(n.y, -1., 1.)));
	vec4 h = hexa(uv * 3.6);
	vec2 mid = (h.zw * vec2(1., 1.7320508)) / 3.6;
	float away = length(mid);
	float id = h21(h.zw);
	float ready = open * 1.5 - away - id * .12;
	if (ready < 0. || away > 1.12 + id * .12) discard;
	if (id < gone) discard;
	if (id > left * 1.25 + .1) discard;   // it loses panes as it wears
	float fresh = 1. - smoothstep(0., .25, ready);
	float edge = 1. - smoothstep(.030, .055, h.x);
	float soft = 1. - smoothstep(.0, .30, h.x);
	float shine = band(fract(uv.x * .6 + uv.y * .9 - fx_time * .22), .93, .01);
	vec3 col = mix(pane.rgb, line.rgb, soft * .6);
	float a = .10 + soft * .20 + shine * .22;
	col = mix(col, line.rgb * 1.6, edge);
	a = max(a, edge * .92);
	col = mix(col, vec3(1.5), fresh);
	a = max(a, fresh * .8);
	for (int k = 0; k < 4; k++) {
		float age = hits[k].w;
		if (age < .6) {
			float d = distance(mid, hits[k].xy);
			float hot = (1. - smoothstep(.0, .55, abs(d - age * 2.4))) * (1. - age / .6);
			col = mix(col, vec3(1.6, 1.7, 1.7), hot);
			a = max(a, hot * .85);
		}
	}
	ALBEDO = col;
	ALPHA = clamp(a, 0., 1.);
}
