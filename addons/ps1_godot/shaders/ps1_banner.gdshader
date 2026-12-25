// PS1Banner cloth: lit, alpha tested, double sided, waving in the vertex stage.
shader_type spatial;
render_mode vertex_lighting, diffuse_lambert, specular_disabled, cull_disabled;
#define PS1_CUTOUT
#define PS1_WIND
#include "res://addons/ps1_godot/shaders/ps1_lit.gdshaderinc"
