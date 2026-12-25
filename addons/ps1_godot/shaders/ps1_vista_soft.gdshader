// PS1Vista fog banks and halos: like ps1_vista, but really blended, in fine bands. An on/off
// dither against a dark sky showed the oval's outline as a dome of dots.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;

#define VISTA_SOFT
#include "res://addons/ps1_godot/shaders/ps1_vista.gdshaderinc"
