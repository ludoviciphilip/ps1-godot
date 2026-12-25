// Cone of light (PS1LightShaft with `cone` on): additive, brightest along its middle and fading
// to nothing on the silhouette, so it never shows an edge or a sheet. UV.x goes around, UV.y
// from the opening (0) to the foot (1).
shader_type spatial;
render_mode unshaded, cull_back, blend_add, depth_draw_never, fog_disabled;

global uniform vec2 ps1_snap_resolution;
global uniform float ps1_jitter_enabled;

uniform vec3 color : source_color = vec3(0.35, 0.5, 0.8);
uniform float intensity = 0.3;
uniform float flow = 0.03;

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
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float down = mix(1.0, 0.3, UV.y) * smoothstep(1.0, 0.75, UV.y);
	float ray = 0.82 + 0.18 * sin(UV.x * 50.27 + sin(UV.x * 18.85 + TIME * flow * 9.0) * 1.7);
	float near = smoothstep(0.6, 3.0, length(VERTEX));
	float a = pow(facing, 3.0) * down * ray * near * intensity;
	ivec2 p = ivec2(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y) % 4;
	a = floor(a * 96.0 + (BAYER[p.y * 4 + p.x] + 0.5) / 16.0) / 96.0;
	ALBEDO = color * a;
}
