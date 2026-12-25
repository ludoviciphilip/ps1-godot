// PS1Vista sheets: flat painted layers of far scenery drawn past the camera's far plane, just in
// front of the sky. Feet dissolve into `mist_color` below `mist_height + mist_fade` (in bands,
// ordered dither). With `coverage` < 1 (or `soft` > 0) the sheet is see-through by ordered
// dither: fog banks and glows.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;

#include "res://addons/ps1_godot/shaders/ps1_vista.gdshaderinc"
