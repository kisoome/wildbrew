shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, depth_prepass_alpha;
#include "res://shaders/common.gdshaderinc"
// Solid cartoon cumulus you can fly through. Edges fray, bellies are shaded, sun side is crisp.
uniform float gone = 0.0;
uniform float tile = 5200.;   // the same clouds again after so many metres,
uniform float roam = 1.;      // or, at 0, only where they are
uniform float dens = 1.;      // how many of them there are: INSTANCE_CUSTOM.x says who comes first
uniform float dim = 0.;       // full of rain
uniform float fray = 9.;      // so close by, it is only air
uniform vec4 paint = vec4(0.);
uniform float foot = -1e5;    // sand is darkest where it is thickest
uniform vec3 fair = vec3(0., 0., -1000.);   // somebody has blown a hole into the weather: where, how wide by now
uniform vec3 punch = vec3(0., 1., 0.);   // see sky.gdshader
uniform float punch_r = 0.;
varying vec3 wn;
varying vec3 op;
varying vec3 wp;
float rough(vec3 to) {     // no blast is perfectly round
	vec3 q = normalize(to - punch * dot(to, punch) + 1e-5);
	return 1. + (textureLod(noise_tex, q.xy * .13 + q.zz * .09, 3.).r - .5) * .55;
}
void vertex() {
	float n = textureLod(noise_tex, VERTEX.xy * .16 + VERTEX.zz * .21 + fx_time * .006, 0.).r;
	VERTEX += NORMAL * (n - .45) * .26;
	op = VERTEX;
	vec2 o = MODEL_MATRIX[3].xz;
	vec3 along = round(vec3(cam_pos.x - o.x, 0., cam_pos.z - o.y) / tile) * tile * roam;      // the same clouds over every land
	VERTEX *= mix(1., smoothstep(tile * .496, tile * .423, max(abs(o.x + along.x - cam_pos.x), abs(o.y + along.z - cam_pos.z))), roam);
	if (dens < .999) VERTEX *= smoothstep(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.x + .12, dens * 1.12);
	VERTEX *= smoothstep(fair.z - 60., fair.z + 160., distance(o + along.xz, fair.xy));
	MODELVIEW_MATRIX[3] += VIEW_MATRIX * vec4(along, 0.);
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz + along;
	vec3 to = wp - CAMERA_POSITION_WORLD;
	float far = length(to), r = punch_r * smoothstep(60., 220., far);
	if (r > .001) {      // it slides aside, round the hole
		to /= far;
		r *= rough(to);
		float a = acos(clamp(dot(to, punch), -1., 1.)), b = sqrt(a * a + r * r);
		wp = CAMERA_POSITION_WORLD + (punch * cos(b) + normalize(to - punch * dot(to, punch) + 1e-5) * sin(b)) * far;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp - along, 1.)).xyz;
	}
}
void fragment() {
	float n = texture(noise_tex, op.xy * .55 + op.zz * .4 + fx_time * .004).r;
	float n2 = texture(noise_tex, op.xz * 1.5 + op.y * .9).r;
	vec3 nn = normalize(wn + (vec3(n, n2, 1. - n) - .5) * .55);
	float f = abs(dot(normalize(wn), normalize(CAMERA_POSITION_WORLD - wp)));
	float dist = distance(CAMERA_POSITION_WORLD, wp);
	float a = f * 1.6 + (n * .6 + n2 * .4 - .5) * 1.1 - .24;
	a -= gone * 2.4;
	a = min(a, (acos(clamp(dot(normalize(wp - CAMERA_POSITION_WORLD), punch), -1., 1.)) - punch_r * rough(normalize(wp - CAMERA_POSITION_WORLD)) * .97) * 30. + step(punch_r, .001) + step(dist, 220.) * 9.);
	a = min(a, (dist - fray - n * 14.) * .1);
	if (a < .0) discard;
	float dusk = smoothstep(.45, .05, abs(sun_vec.y)) * (1. - night);
	float l = dot(nn, normalize(sun_vec + vec3(0., .35, 0.)));
	vec3 lit = mix(vec3(1.10, 1.08, 1.04), vec3(.33, .36, .62), night);
	vec3 md = mix(vec3(.86, .90, 1.0), vec3(.20, .22, .46), night);
	vec3 sh = mix(vec3(.62, .70, .90), vec3(.11, .12, .31), night);
	lit = mix(lit, vec3(1.25, .84, .60), dusk * .75);
	md = mix(md, vec3(.98, .60, .58), dusk * .7);
	sh = mix(sh, vec3(.58, .38, .60), dusk * .7);
	vec3 c = mix(sh, md, band(l, -.02, .05));
	c = mix(c, lit, band(l, .36, .05));
	c = mix(c, lit * 1.05, (1. - smoothstep(.16, .34, f)) * .5);
	vec3 hor = mix(mix(vec3(.80, .88, .98), vec3(.12, .13, .36), night), vec3(1.05, .62, .42), dusk * .6);
	c = mix(c, hor, smoothstep(500., 1900., dist) * .72);
	c *= mix(vec3(1.), vec3(.46, .50, .60), weather.x * .9 * roam);
	c = mix(c, c * vec3(.40, .44, .54), dim * (1. - .55 * smoothstep(-.1, .6, nn.y)));      // black below, and still white on top
	float l2 = dot(normalize(wn + (n - .5) * .22), normalize(sun_vec + vec3(0., .35, 0.)));      // sand has soft edges
	c = mix(c, paint.rgb * mix(mix(vec3(.62, .56, .54), vec3(.98), smoothstep(-.18, .24, l2)), vec3(1.24, 1.20, 1.10), smoothstep(.34, .74, l2)) * mix(.66, 1.05, smoothstep(0., 190., wp.y - foot + (n - .5) * 60.)) * mix(1., .34, night), paint.a);
	c = mix(c, haze.rgb, weather.z * smoothstep(60., 420., dist));
	c += vec3(.35, .40, .62) * weather.w;
	c = mix(c, mood.rgb * mix(.5, 1.1, band(l, .2, .1)), mood.a * .8);
	ALBEDO = c;
}