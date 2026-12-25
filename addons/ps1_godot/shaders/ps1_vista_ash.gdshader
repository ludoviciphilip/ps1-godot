// Ash (or snow, or embers) carried by the wind far away: each instance of a MultiMesh loops
// along `wind` from its start point; drawn past the far plane like the PS1Vista sheets.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;

global uniform vec2 ps1_snap_resolution;
global uniform float ps1_jitter_enabled;

uniform vec4 color : source_color = vec4(0.45, 0.47, 0.55, 1.0);
uniform vec3 wind = vec3(60.0, 18.0, 0.0);
uniform float period = 14.0;
uniform float depth_order = 9.0;
varying float life;

void vertex() {
	// INSTANCE_CUSTOM: x = phase 0..1, y = speed factor, z = wobble
	life = fract(TIME / period * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x);
	float size = sin(life * PI);
	vec3 local = VERTEX * size;
	vec3 p = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	p += wind * life;
	p.y += sin(life * 12.0 + INSTANCE_CUSTOM.z) * 3.0;
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	if (ps1_jitter_enabled > 0.5) {
		vec2 grid = ps1_snap_resolution * 0.5;
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	clip.z = clip.w * (2e-6 + 1e-6 * depth_order);
	POSITION = clip;
}

void fragment() {
	ALBEDO = color.rgb;
}
