shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_front, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#define INSIDE
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
#include "res://shaders/cloud.gdshaderinc"
