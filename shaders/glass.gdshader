shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
// A piece of a place that is not there any more. UV holds the distance to the rim.
uniform vec4 col : source_color = vec4(.80, .03, .09, 1.);
uniform vec4 rim : source_color = vec4(1., .55, .50, 1.);
uniform float amt = 1.0;
varying float tw;
void vertex() { tw = fract(MODEL_MATRIX[3].x * .37 + MODEL_MATRIX[3].z * .73); }
void fragment() {
	float e = step(UV.x, .10);
	float gl = step(.86, fract(UV.y * 1.3 + tw)) * .5;
	ALBEDO = mix(col.rgb * mix(.55, 1.2, tw), rim.rgb * 1.3, max(e, gl));
	ALPHA = mix(.80, 1., e) * amt;
}
