// PS1 sky dome: vertical gradient that melts into the fog color at the horizon, optional
// scrolling cloud texture, procedural stars and a moon. Unlit, unaffected by fog, drawn behind
// everything (the dome follows the camera; see PS1Sky).
shader_type spatial;
render_mode unshaded, fog_disabled, cull_front, depth_draw_never, shadows_disabled;

global uniform vec2 ps1_snap_resolution;
global uniform float ps1_jitter_enabled;

uniform vec4 zenith_color : source_color = vec4(0.02, 0.03, 0.07, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.03, 0.04, 0.05, 1.0);
uniform float horizon_height = 0.25;
uniform sampler2D clouds_tex : source_color, hint_default_black, filter_nearest, repeat_enable;
uniform vec4 clouds_color : source_color = vec4(0.25, 0.27, 0.35, 1.0);
uniform float clouds_scale = 3.0;
uniform vec2 clouds_speed = vec2(0.004, 0.0);
uniform float stars = 0.6;
uniform vec3 moon_direction = vec3(0.4, 0.45, -0.8);
uniform vec4 moon_color : source_color = vec4(0.85, 0.88, 0.95, 1.0);
uniform float moon_size = 0.035;
uniform float moon_halo = 0.0;          // glow ring around the moon (0 = none)
uniform bool moon_halo_soft = false;    // a dithered falloff instead of two hard rings
uniform vec3 glow_direction = vec3(1.0, 0.0, 0.0);   // a glowing patch of horizon (fires, a far city)
uniform vec4 glow_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);   // alpha = strength
uniform float glow_spread = 6.0;        // bigger = narrower patch
uniform float glow_height = 0.35;
uniform float glow_bands = 4.0;        // more bands are dithered: no visible ring at the edge
uniform float flash = 0.0;              // lightning: lights the clouds and the sky for a moment
// Torn clouds in two layers driven by the wind (torn = 0: off).
uniform float torn : hint_range(0.0, 1.0) = 0.0;
uniform vec4 torn_dark : source_color = vec4(0.04, 0.05, 0.09, 1.0);
uniform vec4 torn_lit : source_color = vec4(0.2, 0.25, 0.38, 1.0);
uniform vec2 torn_wind = vec2(0.012, 0.003);
// A ragged band of colour low over the horizon (alpha = strength).
uniform vec4 band_color : source_color = vec4(0.0);
uniform float band_height = 0.08;       // centre, as dir.y
uniform float band_width = 0.05;
uniform vec3 band_direction = vec3(0.0, 0.0, -1.0);
uniform float band_around = 0.45;       // strength away from band_direction
// A pale opening of sky (alpha = strength): put a dark landmark in front of it.
uniform vec4 lift_color : source_color = vec4(0.0);
uniform vec3 lift_direction = vec3(0.0, 0.3, -1.0);
uniform float lift_size = 0.5;          // radians

varying vec3 dir;

float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float ragged(vec3 p) { return noise3(p) * 0.55 + noise3(p * 2.3 + 7.1) * 0.29 + noise3(p * 5.1 + 3.7) * 0.16; }
float dither4(vec2 frag) {
	const float B[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	ivec2 c = ivec2(frag) % 4;
	return (B[c.y * 4 + c.x] + 0.5) / 16.0;
}

void vertex() {
	dir = normalize(VERTEX);
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (ps1_jitter_enabled > 0.5) {
		vec2 grid = ps1_snap_resolution * 0.5;
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	// Godot 4 uses reversed-Z (far plane = 0): pin the dome just in front of it, behind everything.
	clip.z = clip.w * 0.000001;
	POSITION = clip;
}

void fragment() {
	vec3 d = normalize(dir);
	float h = clamp(d.y / max(horizon_height, 0.001), 0.0, 1.0);
	vec3 c = mix(horizon_color.rgb, zenith_color.rgb, h);
	// Stars: a few cells of a coarse direction grid, only high in the sky.
	vec3 cell = floor(d * 90.0);
	float s = step(1.0 - 0.012 * stars, hash3(cell)) * smoothstep(0.15, 0.5, d.y);
	c += vec3(s) * 0.7 * stars;
	// Moon.
	float m = dot(d, normalize(moon_direction));
	// Horizon glow (quantized in 4 bands, PS1-style).
	vec2 gd = normalize(glow_direction.xz + vec2(1e-5));
	float g = pow(max(dot(normalize(d.xz + vec2(1e-5)), gd), 0.0), glow_spread) * (1.0 - smoothstep(0.0, glow_height, d.y)) * smoothstep(-0.12, 0.0, d.y);
	float th = 0.5;
	if (glow_bands > 4.5) {
		ivec2 cell2 = ivec2(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y) % 4;
		const float B[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
		th = (B[cell2.y * 4 + cell2.x] + 0.5) / 16.0;
	}
	c += glow_color.rgb * floor(g * glow_color.a * glow_bands + th) / glow_bands;
	// Moon halo (two hard rings) and the moon.
	float r2 = moon_size * moon_size;
	if (moon_halo_soft) {
		float ang = acos(clamp(m, -1.0, 1.0));
		float f = clamp(1.0 - (ang - moon_size) / (moon_size * 6.0), 0.0, 1.0);
		float th2 = dither4(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y);
		c += moon_color.rgb * floor(f * f * f * moon_halo * 0.3 * 48.0 + th2) / 48.0;
	} else {
		c += moon_color.rgb * moon_halo * (step(1.0 - r2 * 9.0, m) * 0.12 + step(1.0 - r2 * 3.5, m) * 0.12);
	}
	c = mix(c, moon_color.rgb, step(1.0 - r2, m));
	float cell_d = dither4(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y);
	float open_sky = 0.0;   // how much the lift opens the clouds here
	// Opening of pale sky behind a landmark.
	if (lift_color.a > 0.0) {
		float ang = acos(clamp(dot(d, normalize(lift_direction)), -1.0, 1.0));
		float l = 1.0 - smoothstep(0.0, lift_size, ang);
		open_sky = l * lift_color.a;
		c = mix(c, lift_color.rgb, floor(l * lift_color.a * 28.0 + cell_d) / 28.0);
	}
	// The low band, ragged, behind the clouds.
	if (band_color.a > 0.0) {
		float wob = (ragged(d * vec3(4.0, 26.0, 4.0)) - 0.5) * band_width * 2.4;
		float e = (d.y + wob - band_height) / band_width;
		float toward = pow(max(dot(normalize(d.xz + vec2(1e-5)), normalize(band_direction.xz + vec2(1e-5))), 0.0), 2.0);
		float a = clamp(1.4 - abs(e) * 1.1, 0.0, 1.0) * mix(band_around, 1.0, toward) * band_color.a;
		c = mix(c, band_color.rgb, clamp(floor(a * 6.0 + cell_d) / 6.0, 0.0, 1.0));
	}
	// Torn clouds: long streaks (noise stretched along the horizon) in two layers.
	if (torn > 0.0) {
		float high = smoothstep(0.03, 0.2, d.y);
		for (int i = 0; i < 2; i++) {
			float k = float(i);
			vec3 p = d * vec3(2.2 + k * 1.3, 9.0 + k * 6.0, 2.2 + k * 1.3);
			p += vec3(torn_wind.x, torn_wind.y, torn_wind.x * 0.4) * TIME * (1.0 + k * 0.8);
			p.y += (noise3(d * 3.0 + k * 11.0) - 0.5) * 3.0 + d.x * (1.6 - k);
			float n = ragged(p + k * 19.0);
			float a = smoothstep(0.47, 0.6, n) * high * torn * (1.0 - open_sky * 0.75);
			float rim = smoothstep(0.47, 0.53, n) * (1.0 - smoothstep(0.53, 0.62, n));
			vec3 col = mix(torn_dark.rgb, torn_lit.rgb, clamp(floor(rim * 3.0 + cell_d) / 3.0 * (1.0 - k * 0.45), 0.0, 1.0));
			c = mix(c, col, clamp(floor(a * 5.0 + cell_d) / 5.0, 0.0, 1.0) * (i == 0 ? 0.92 : 0.7));
		}
	}
	// Clouds: planar projection of the dome, scrolling.
	vec2 uv = d.xz / max(d.y + 0.15, 0.05) / clouds_scale + clouds_speed * TIME;
	float cl = texture(clouds_tex, uv).r * smoothstep(0.0, 0.35, d.y);
	c = mix(c, clouds_color.rgb, cl * clouds_color.a);
	// Lightning: clouds light up from inside, the whole sky a little.
	c += flash * vec3(0.55, 0.6, 0.78) * (0.3 + cl * 1.5);
	ALBEDO = c;
}
