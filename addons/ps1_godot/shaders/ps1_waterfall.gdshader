// PS1Waterfall: streaks of water scrolling down, screen-door holes, thinner at the edges.
shader_type spatial;
render_mode unshaded, cull_disabled;

global uniform vec2 ps1_snap_resolution;
global uniform float ps1_jitter_enabled;

uniform vec3 color : source_color = vec3(0.55, 0.72, 0.6);
uniform float density = 0.65;
uniform float length_m = 2.0;
uniform float speed = 2.4;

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
	float lane = floor(UV.x * 5.0);
	float run = UV.y - TIME * speed * (0.85 + 0.3 * fract(lane * 0.37));
	float streak = 0.55 + 0.45 * sin(run * 5.5 + lane * 2.1) * sin(run * 2.3 + lane * 4.7);
	float edge = sin(clamp(UV.x, 0.02, 0.98) * 3.14159265);
	float a = density * (0.45 + 0.9 * streak) * edge;
	ivec2 p = ivec2(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y) % 4;
	if (a < (BAYER[p.y * 4 + p.x] + 0.5) / 16.0) {
		discard;
	}
	ALBEDO = color * (0.55 + 0.75 * step(0.72, streak) + 0.2 * UV.y / max(length_m, 0.1));
}
