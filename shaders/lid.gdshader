shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/rune.gdshaderinc"
// What lies over a labyrinth: woven light. From above it is thick as milk and gives nothing away, from below you hardly know it is there.
uniform vec4 col : source_color = vec4(.4, .8, 1., 1.);
uniform vec4 hot : source_color = vec4(.9, 1., 1., 1.);
uniform vec4 deep : source_color = vec4(.1, .2, .4, 1.);
uniform float span = 141.0;
uniform float mine = 0.0;      // 1: whoever looks at it is down there in the maze
uniform vec4 hits[4];          // where somebody ran into it, and how long ago
varying vec3 op;
varying vec3 wp;
void vertex() {
	op = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	vec2 e = abs(op.xz) / (span * .5);
	float in_ = smoothstep(1.0, .8, max(e.x, e.y));
	VERTEX.y += in_ * (sin(wp.x * .16 + fx_time * .8) * .18 + sin(wp.z * .21 - fx_time * .6) * .16);
}
void fragment() {
	vec2 q = op.xz / (span * .5);
	float edge = max(abs(q.x), abs(q.y));
	float n = texture(noise_tex, wp.xz * .011 + vec2(.010, -.007) * fx_time).r;
	n = n * .6 + texture(noise_tex, wp.xz * .027 + vec2(-.013, .011) * fx_time + n * .2).r * .4;
	// threads of light, lazily wandering
	float th = abs(n - .5);
	float vein = 1. - smoothstep(.008, .030, th);
	float dist = length(wp - cam_pos);
	float ink = seal(q * 1.03, fx_time * .02, 30., .009);
	ink = max(ink, seal(q * 2.35, -fx_time * .035, 18., .014) * step(length(q * 2.35), 1.05));
	vec3 c = mix(deep.rgb, col.rgb, smoothstep(.25, .75, n));
	c = mix(c, hot.rgb, max(vein * .55, ink * .85));
	float above = FRONT_FACING ? 1. : 0.;
	float a_top = mix(.90, .97, ink);
	float a_low = .05 + vein * .22 + ink * .22;
	float a = mix(a_low, a_top, above * (1. - mine * .92));
	// the hem hangs over the walls and thins out
	float hem = smoothstep(-5., -.1, op.y);
	a *= mix(hem * hem * .8, 1., step(edge, 1.0));
	for (int k = 0; k < 4; k++) {
		float age = hits[k].w;
		if (age < 1.6) {
			float d = distance(wp, hits[k].xyz) + (n - .5) * 2.;
			float r = age * 16.;
			float w = 1.6 * (1. - age / 1.6);
			float ring = band(d, r - w, .25) * (1. - band(d, r, .25));
			ring = max(ring, .6 * band(d, r * .55 - w * .6, .2) * (1. - band(d, r * .55, .2)));
			c = mix(c, hot.rgb * 1.5, ring);
			a = max(a, ring * .85);
			a = max(a, (1. - smoothstep(0., 7., d)) * (1. - age / 1.6) * .5);
		}
	}
	c *= mix(.42, 1., 1. - night * .6);
	c += col.rgb * night * .25;
	c = mix(c, haze.rgb, smoothstep(300., 2600., dist) * .75);
	ALBEDO = c;
	ALPHA = clamp(a, 0., 1.);
}
