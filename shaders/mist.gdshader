shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
#include "res://shaders/common.gdshaderinc"
// The air between you and things, drawn before anything see-through is. A low mist that lies on the ground in banks and gathers over water, the thick moving clouds
// of a storm of sand or snow, and far away a haze that is blue, or warm where the sun stands behind it
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float amount = 0.;    // low mist, wherever you look: that is weather
uniform float spots = 0.;     // and what lies about in some places on an ordinary day
uniform float deep = 5.;      // how high it lies
uniform float bank = 0.;      // clouds of a storm, all the way up
uniform float far_b = .00006; // the haze
uniform vec2 slide = vec2(0.);   // how far the wind has carried it so far. Never a speed times the hour: it would go back whenever the wind drops
uniform vec4 wall = vec4(0.);          // a storm of sand as large as a hill: where, how much of it
uniform vec3 wall_r = vec3(200., 170., 470.);
uniform vec2 wall_d = vec2(1., 0.);    // which way it goes
uniform vec3 wall_c : source_color = vec3(.80, .60, .38);
void vertex() { POSITION = vec4(VERTEX.xy * 2., 1., 1.); }
void fragment() {
	float z = textureLod(depth_tex, SCREEN_UV, 0.).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., max(z, 1e-7), 1.);
	vec3 rd = mat3(INV_VIEW_MATRIX) * (v.xyz / v.w);
	vec3 ro = CAMERA_POSITION_WORLD;
	float L = length(rd);
	rd /= L;
	bool sky = z < 1e-6;
	float a = 0.;
	if (amount + spots + bank > .01) {
		float lim = min(L, mix(560., 260., step(.05, bank)));
		float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(.06711056, .00583715))));
		float T = 1., was = 0.;
		for (int i = 0; i < 12; i++) {
			float u = (float(i) + .40 + jit * .22) / 12.;
			float t = u * u * lim;
			vec3 p = ro + rd * t;
			float g = land(p.xz);
			float lv = level(p.xz);
			float h = p.y - max(g, lv);
			float n = textureLod(noise_tex, p.xz * .0042 - slide * .0042, 0.).r;
			float n2 = textureLod(noise_tex, p.xz * .023 + vec2(p.y * .031) - slide * .023, 0.).r;
			float place = smoothstep(.54, .74, textureLod(noise_tex, p.xz * .00061 + vec2(.37, .11), 0.).r);      // a valley here, a hollow there
			float low = 1. - smoothstep(1.5, 16., g - lv);
			float d = (amount + spots * max(place, low * .22)) * .012 * exp(-max(h, 0.) / (deep * mix(.55, 1.5, n))) * (smoothstep(.40, .66, n + (n2 - .5) * .25) + low * .3) * smoothstep(14., 80., t);
			d += bank * .030 * smoothstep(.36, .70, n2 * .62 + n * .38) * exp(-max(h, 0.) / 60.);
			T *= exp(-d * (t - was) * smoothstep(2., 14., t));
			was = t;
		}
		a = 1. - T;
	}
	float sd = pow(max(dot(rd, normalize(sun_vec)), 0.), 8.) * (1. - night) * (1. - weather.x);
	float a2 = sky ? 0. : 1. - exp(-max(L - 140., 0.) * far_b);
	vec3 near_c = mix(haze.rgb, vec3(1.), .16 * (1. - night)) + vec3(.34, .22, .08) * sd;
	vec3 far_c = mix(haze.rgb * vec3(.86, .95, 1.10), vec3(1.10, .84, .58), sd * .8);
	float aw = 0.;
	vec3 cw = vec3(0.);
	if (wall.w > .01) {      // how much sand there is on the way: in closed form, so that it costs next to nothing
		mat3 to = mat3(vec3(wall_d.x, 0., -wall_d.y), vec3(0., 1., 0.), vec3(wall_d.y, 0., wall_d.x));
		vec3 o = to * (ro - wall.xyz) / wall_r, d = to * rd / wall_r;
		float A = dot(d, d), Bq = dot(o, d), C = dot(o, o);
		float tm = -Bq / A;
		vec3 q = o + d * clamp(tm - sqrt(max(0., 1. - (C - Bq * Bq / A)) / A) , 0., 1e5);      // where one looks into it
		float n = textureLod(noise_tex, q.zy * vec2(.55, .20) + q.xx * .3 + vec2(fx_time * .004, -fx_time * .010), 0.).r;
		float n2 = textureLod(noise_tex, q.zy * vec2(1.9, .70) + q.xx - vec2(0., fx_time * .022), 0.).r;
		C += (n - .5) * .42 + (n2 - .5) * .20;
		float D = Bq * Bq - A * (C - 1.);
		if (D > 0.) {
			float s = sqrt(D), t0 = max((-Bq - s) / A, 0.), t1 = min((-Bq + s) / A, sky ? 1e6 : L);
			if (t1 > t0) {
				float sum = (1. - C) * (t1 - t0) - Bq * (t1 * t1 - t0 * t0) - A * (t1 * t1 * t1 - t0 * t0 * t0) / 3.;
				aw = 1. - exp(-max(sum, 0.) * .036 * wall.w);
				float up = clamp((ro.y + rd.y * t0 - wall.y) / wall_r.y, 0., 1.);
				cw = wall_c * mix(.60, 1.12, smoothstep(0., .85, up + (n - .5) * .5)) * mix(.90, 1.08, band(n2, .5, .05)) * mix(1., .20, night) * (1. + sd * .5);
			}
		}
	}
	float al = 1. - (1. - a) * (1. - a2);
	ALBEDO = mix(far_c, near_c, clamp(a / max(al, .001), 0., 1.)) * (1. + weather.w * .7);
	ALPHA = clamp(al, 0., .97);
	if (aw > 0.) {
		float both = 1. - (1. - ALPHA) * (1. - aw);
		ALBEDO = mix(ALBEDO, cw, aw / max(both, .001));
		ALPHA = both;
	}
}
