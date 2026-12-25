// PS1LightPool: warm (or cold) light spilled on a floor that can't take realtime light (baked
// levels): added on top, in a few bands with an ordered dither between them, so the texture
// underneath keeps its detail.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

global uniform vec2 ps1_snap_resolution;
global uniform float ps1_jitter_enabled;

uniform vec4 color : source_color = vec4(1.0, 0.5, 0.15, 1.0);
uniform float strength = 0.3;
uniform float steps = 5.0;
uniform float flicker = 0.08;

float bayer(vec2 cell) {
	int x = int(mod(cell.x, 4.0)); int y = int(mod(cell.y, 4.0));
	float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[y * 4 + x] + 0.5) / 16.0;
}

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (ps1_jitter_enabled > 0.5) {
		vec2 grid = ps1_snap_resolution * 0.5;
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float a = pow(clamp(1.0 - d, 0.0, 1.0), 1.5);
	a *= 1.0 + flicker * (sin(TIME * 11.0) * 0.6 + sin(TIME * 27.0) * 0.4);
	float dith = bayer(floor(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y));
	a = floor(a * steps + dith) / steps;
	if (a <= 0.0) {
		discard;
	}
	ALBEDO = color.rgb * a * strength;
}
