// PS1GroundMist: a low fog lying on the floor. Flat layers with slow noise in world space, soft
// where they meet geometry, fading toward the edges; blended in fine dithered steps.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix, fog_disabled;

global uniform vec2 ps1_snap_resolution;

uniform vec4 color : source_color = vec4(0.45, 0.5, 0.65, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.5;
uniform vec2 drift = vec2(0.12, 0.05);
uniform float clump = 0.35;          // noise cells per metre
uniform float layer = 0.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz * clump + drift * TIME * (1.0 + layer * 0.4) + vec2(layer * 7.7, layer * 3.3);
	float n = vnoise(p) * 0.65 + vnoise(p * 2.3 - drift * TIME) * 0.35;
	vec2 e = min(UV, 1.0 - UV);
	float a = density * smoothstep(0.25, 0.75, n) * smoothstep(0.0, 0.22, e.x) * smoothstep(0.0, 0.22, e.y);
	float depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	a *= clamp((-vp.z / vp.w + VERTEX.z) / 0.5, 0.0, 1.0);
	a *= smoothstep(1.0, 3.0, -VERTEX.z);   // never a veil on the lens
	ivec2 c = ivec2(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y) % 4;
	const float B[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	ALPHA = clamp(floor(a * 16.0 + (B[c.y * 4 + c.x] + 0.5) / 16.0) / 16.0, 0.0, 1.0);
	ALBEDO = color.rgb * (0.8 + 0.35 * n);
}
