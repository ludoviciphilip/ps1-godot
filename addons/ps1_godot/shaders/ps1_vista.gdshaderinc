// Shared by ps1_vista (solid, dithered sheets) and ps1_vista_soft (blended fog banks and halos).
global uniform vec2 ps1_snap_resolution;
global uniform float ps1_jitter_enabled;

uniform vec4 color : source_color = vec4(0.1, 0.12, 0.2, 1.0);
uniform vec4 mist_color : source_color = vec4(0.3, 0.35, 0.45, 1.0);
uniform float mist_height = -1000000.0;
uniform float mist_fade = 12.0;
uniform float mist_amount : hint_range(0.0, 1.0) = 1.0;
uniform float emission = 0.0;      // 1 = glows: the mist covers it much less
uniform float coverage : hint_range(0.0, 1.0) = 1.0;
uniform float soft = 0.0;          // > 0: fog bank / halo, fading toward the edges of its UV
uniform float patchy : hint_range(0.0, 1.0) = 0.0;
uniform float drift = 0.0;
uniform float depth_order = 1.0;
uniform float flash = 0.0;
uniform float sink_height = -1000000.0;   // world Y where the sheet is fully gone (its feet melt
uniform float sink_fade = 0.0;            // into whatever is behind); sink_fade 0 = off
uniform float mottle : hint_range(0.0, 1.0) = 0.0;   // broad patches of mottle_color (world XZ)
uniform vec4 mottle_color : source_color = vec4(0.2, 0.24, 0.34, 1.0);
uniform float mottle_size = 38.0;         // metres
uniform float near_shade : hint_range(0.0, 1.0) = 0.0;   // a mist sea: darker close to the eye,
uniform float near_range = 170.0;         // paler toward the horizon (metres)

varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float bayer(vec2 cell) {
	int x = int(mod(cell.x, 4.0)); int y = int(mod(cell.y, 4.0));
	float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[y * 4 + x] + 0.5) / 16.0;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (ps1_jitter_enabled > 0.5) {
		vec2 grid = ps1_snap_resolution * 0.5;
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	// reversed-Z: tiny depth = far away. Behind all scene geometry, in front of the sky (1e-6).
	clip.z = clip.w * (2e-6 + 1e-6 * depth_order);
	POSITION = clip;
}

void fragment() {
	// dither cells on the low-res grid, whatever the window size
	float dith = bayer(floor(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y));
	float a = coverage;
	if (soft > 0.0) {
		vec2 q = UV * 2.0 - 1.0;
		a *= 1.0 - smoothstep(1.0 - soft, 1.0, length(q));
		if (patchy > 0.0) {
			float n = noise(vec2(UV.x * 9.0 + TIME * drift, UV.y * 3.0)) * 0.65 + noise(vec2(UV.x * 23.0 - TIME * drift * 1.7, UV.y * 7.0)) * 0.35;
			a *= mix(1.0, smoothstep(0.25, 0.75, n) * 1.6, patchy);
		}
#ifdef VISTA_SOFT
		a = clamp(floor(a * 24.0 + dith) / 24.0, 0.0, 1.0);
#else
		a = floor(a * 8.0 + 0.5) / 8.0;
#endif
	}
	if (sink_fade > 0.0) {
		a *= smoothstep(sink_height, sink_height + sink_fade, world_pos.y);
	}
#ifdef VISTA_SOFT
	ALPHA = a;
#else
	if (a < dith) {
		discard;
	}
#endif
	float mist = (1.0 - smoothstep(mist_height, mist_height + mist_fade, world_pos.y)) * mist_amount * (1.0 - emission * 0.7);
	mist = clamp(floor(mist * 14.0 + dith) / 14.0, 0.0, 1.0);
	vec3 c = mix(color.rgb, mist_color.rgb, mist);
	if (mottle > 0.0) {
		vec2 p = world_pos.xz / mottle_size;
		float n = noise(p * vec2(0.6, 1.0) + TIME * 0.015) * 0.65 + noise(p * 2.7) * 0.35;
		float k = smoothstep(0.34, 0.68, n) * mottle;
		c = mix(c, mottle_color.rgb, clamp(floor(k * 6.0 + dith) / 6.0, 0.0, 1.0));
	}
	if (near_shade > 0.0) {
		float near = (1.0 - smoothstep(near_range * 0.2, near_range, length(world_pos.xz - CAMERA_POSITION_WORLD.xz))) * near_shade;
		c *= 1.0 - clamp(floor(near * 12.0 + dith) / 12.0, 0.0, 1.0);
	}
	c += flash * vec3(0.4, 0.45, 0.6) * 0.3 * (1.0 - emission);
	ALBEDO = c;
}
