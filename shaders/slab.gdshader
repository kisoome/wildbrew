shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
#include "res://shaders/common.gdshaderinc"
#define SLAB
#include "res://shaders/ground.gdshaderinc"
#include "res://shaders/toonlight.gdshaderinc"
