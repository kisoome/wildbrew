shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float grey = 0.0;      // time stop, 0..1 spreads from the centre
uniform float hurt = 0.0;
uniform vec4 flash : source_color = vec4(1., 1., 1., 0.);
uniform float speed = 0.0;
uniform float aberr = 0.0;
uniform vec2 center = vec2(.5);
uniform float wave = 0.0;      // time stop: a sphere of wrong colours rushes out and back
uniform float ripple = 0.0;    // 0..1 progress of a screen shock ring
void fragment() {
	vec2 u = SCREEN_UV;
	vec2 d = u - center;
	d.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float r = length(d);
	if (ripple > 0.) {
		float k = r - ripple * 1.6;
		u += normalize(d + .0001) * .035 * exp(-k * k * 260.) * (1. - ripple);
	}
	vec3 c = vec3(texture(screen, u + d * .012 * aberr).r, texture(screen, u).g, texture(screen, u - d * .012 * aberr).b);
	float g = dot(c, vec3(.3, .59, .11));
	float m = 1. - smoothstep(grey * 1.7 - .06, grey * 1.7, r);
	vec3 inv = vec3(g) * vec3(.72, .84, 1.06) + .02;
	c = mix(c, inv, m * step(.001, grey) * .92);
	if (wave > 0.) {
		float wr = wave * 1.25;
		float in_ = 1. - smoothstep(wr - .01, wr + .01, r + sin(atan(d.y, d.x) * 9. + TIME * 14.) * .012);
		vec3 neg = vec3(1.) - c;
		float q = r * 5. - TIME * 6.;
		neg = mix(neg, neg.gbr, .5 + .5 * sin(q)) * vec3(1.05, .85, 1.15);
		c = mix(c, neg, in_);
		c += (1. - smoothstep(0., .035, abs(r - wr))) * vec3(1., .95, .6);
	}
	float e = abs(r - grey * 1.7);
	c += (1. - smoothstep(0., .03, e)) * vec3(.6, .9, 1.) * step(.001, grey) * step(grey, .99);
	if (speed > 0.) {
		float a = atan(d.y, d.x);
		float l = fract(sin(floor(a * 42.) * 12.98 + floor(TIME * 18.)) * 43758.5);
		c = mix(c, vec3(1.), step(.88, l) * smoothstep(.45, .95, r) * .45 * speed);
	}
	float v = smoothstep(.45, 1.15, r);
	c = mix(c, c * vec3(.62, .55, .72), v * .45);
	c = mix(c, vec3(.75, .04, .10), v * hurt);
	c = mix(c, flash.rgb, flash.a);
	COLOR = vec4(c, 1.);
}