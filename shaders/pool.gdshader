shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#define POOL
#define FLUID flowmap
#include "res://shaders/fluid.gdshaderinc"
#include "res://shaders/sea_look.gdshaderinc"
#include "res://shaders/toonlight.gdshaderinc"
