shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// A whole street of the same house, each one a single mesh of painted boxes (rows.gd).
// CUSTOM0: how large the box is, and what it is painted on. CUSTOM1: where on the box, and which side. INSTANCE_CUSTOM.w: from there on it is a photograph
#define TOWN
#define ROW
#include "res://shaders/prop.gdshaderinc"
