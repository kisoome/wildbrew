shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_front, depth_draw_never;
stencil_mode read, write, compare_not_equal, 3;
#include "res://shaders/common.gdshaderinc"
#define INSIDE
#define ONCE
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
#include "res://shaders/cloud.gdshaderinc"
