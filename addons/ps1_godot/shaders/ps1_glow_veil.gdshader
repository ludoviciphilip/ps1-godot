// PS1GlowVeil: additive light in an opening, brightest low in the middle, stepped and dithered,
// fading out near the camera. UV.y = 0 at the top.
shader_type spatial;
render_mode unshaded, cull_back, blend_add, depth_draw_never, fog_disabled;

global uniform vec2 ps1_snap_resolution;
global uniform float ps1_jitter_enabled;

uniform vec3 color : source_color = vec3(0.45, 0.85, 0.55);
uniform float intensity = 0.45;
uniform vec2 fade = vec2(4.0, 14.0);

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (ps1_jitter_enabled > 0.5) {
		vec2 grid = ps1_snap_resolution * 0.5;
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	float side = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.5);
	float low = smoothstep(0.0, 0.8, UV.y);
	float drift = 0.85 + 0.15 * sin(UV.x * 11.0 + TIME * 0.7) * sin(UV.y * 7.0 - TIME * 0.4);
	float a = clamp(side, 0.0, 1.0) * (0.35 + 0.65 * low) * drift * smoothstep(fade.x, fade.y, length(VERTEX));
	ivec2 p = ivec2(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y) % 4;
	a = floor(a * 12.0 + (BAYER[p.y * 4 + p.x] + 0.5) / 16.0) / 12.0;
	ALBEDO = color * a * intensity;
}
