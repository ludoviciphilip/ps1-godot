// Shaft of light (PS1LightShaft): additive, soft toward its sides and its foot, the strength
// cut into steps and dithered on the low-res pixel grid, like PS1 semi-transparency.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

global uniform vec2 ps1_snap_resolution;
global uniform float ps1_jitter_enabled;

uniform vec3 color : source_color = vec3(0.35, 0.5, 0.8);
uniform float intensity = 0.3;
uniform float steps = 14.0;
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
	// UV: x across the sheet, y from the opening (0) to the foot (1)
	float side = sin(UV.x * 3.14159265);
	float down = mix(1.0, 0.22, UV.y) * smoothstep(1.0, 0.8, UV.y);
	// slow uneven rays
	float ray = 0.75 + 0.25 * sin(UV.x * 17.0 + sin(UV.x * 7.0 + TIME * flow * 9.0) * 1.6);
	float near = smoothstep(0.6, 3.0, length(VERTEX));
	float a = side * side * down * ray * near * intensity;
	ivec2 p = ivec2(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y) % 4;
	a = floor(a * steps * 4.0 + (BAYER[p.y * 4 + p.x] + 0.5) / 16.0) / (steps * 4.0);
	ALBEDO = color * a;
}
