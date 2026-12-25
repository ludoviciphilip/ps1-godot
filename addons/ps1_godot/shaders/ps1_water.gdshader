// PS1 water: vertex waves (subdivide the plane!), two affine scrolling texture layers,
// per-vertex lighting and screen-door transparency (no alpha blending).
shader_type spatial;
render_mode vertex_lighting, diffuse_lambert, specular_disabled, cull_disabled;

global uniform vec2 ps1_snap_resolution;
global uniform float ps1_jitter_enabled;
global uniform float ps1_affine_enabled;

uniform sampler2D water_tex : source_color, hint_default_white, filter_nearest, repeat_enable;
uniform vec4 color : source_color = vec4(0.25, 0.4, 0.5, 0.75);
uniform vec2 uv_scale = vec2(6.0);
uniform vec2 speed_a = vec2(0.03, 0.01);
uniform vec2 speed_b = vec2(-0.015, 0.025);
uniform float wave_height = 0.06;
uniform float wave_length = 3.0;
uniform float wave_speed = 1.2;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;

// Reflected streaks and pools of light (PS1Water.add_glint / add_pool).
uniform int glint_count = 0;
uniform vec4 glint_a[16];   // world position, width
uniform vec4 glint_b[16];   // color, strength
uniform float glint_follow[16];
uniform float glint_solid[16];
uniform int pool_count = 0;
uniform vec4 pool_a[16];    // world x, z, radius, grate spacing
uniform vec4 pool_b[16];    // color, strength

uniform vec3 sheen : source_color = vec3(0.0);
uniform vec4 wake = vec4(0.0);   // world x, z, radius (0 = off)
uniform vec3 wake_color : source_color = vec3(0.4, 0.5, 0.4);

instance uniform vec4 ps1_fade = vec4(0.0);

varying vec4 affine_uv;   // two layers: (uv_a * w), (uv_b * w)
varying float affine_w;
varying vec3 world_pos;

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = 6.2831 / wave_length;
	VERTEX.y += wave_height * (sin(wp.x * k + TIME * wave_speed) + sin(wp.z * k * 0.8 - TIME * wave_speed * 1.3)) * 0.5;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (ps1_jitter_enabled > 0.5) {
		vec2 grid = ps1_snap_resolution * 0.5;
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;
	float w = mix(1.0, clip.w, ps1_affine_enabled);
	vec2 uva = UV * uv_scale + speed_a * TIME;
	vec2 uvb = UV * uv_scale * 0.7 + speed_b * TIME;
	affine_uv = vec4(uva * w, uvb * w);
	affine_w = w;
}

void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y) % 4;
	float b = (BAYER[p.y * 4 + p.x] + 0.5) / 16.0;
	vec3 lit = vec3(0.0);
	float ripple = sin(world_pos.z * 7.0 + sin(world_pos.x * 4.3 + TIME * 0.9) * 2.2 - TIME * 1.7)
			+ 0.6 * sin(world_pos.x * 9.0 - world_pos.z * 3.1 + TIME * 1.3);
	float lines = sin(world_pos.z * 3.1 + sin(world_pos.x * 1.9 + TIME * 0.5) * 2.4 - TIME * 0.8)
			* sin(world_pos.x * 1.3 - world_pos.z * 0.7 + TIME * 0.35);
	lit += sheen * (step(0.83, lines + b * 0.12) + 0.45 * step(0.62, lines + b * 0.12));
	for (int i = 0; i < glint_count; i++) {
		vec3 src = glint_a[i].xyz;
		vec3 cam = CAMERA_POSITION_WORLD;
		cam.x = mix(src.x, cam.x, glint_follow[i]);
		float hc = max(cam.y - world_pos.y, 0.05);
		float hs = max(src.y - world_pos.y, 0.05);
		vec2 mirror = mix(cam.xz, src.xz, hc / (hc + hs));
		vec2 dir = src.xz - cam.xz;
		float reach = max(length(dir), 0.001);
		dir /= reach;
		vec2 d = world_pos.xz - mirror;
		float solid = glint_solid[i];
		float along = dot(d, dir) / ((1.0 + reach * 0.2) * (1.0 + solid * 1.4));
		float wobble = sin(world_pos.z * 5.0 + TIME * 2.1) * 0.35 + sin(world_pos.z * 13.0 - TIME * 3.0) * 0.2;
		// narrow close to the camera, so a near reflection never turns into a blob
		float near = clamp(length(world_pos.xz - cam.xz) / 11.0, 0.6, 1.0);
		float across = (d.x * dir.y - d.y * dir.x) / (glint_a[i].w * near) + wobble * (1.0 - solid * 0.55);
		// broken by finer ripples; never fully off, so the gaps do not read as black holes
		float fine = sin(world_pos.z * 17.0 + sin(world_pos.x * 7.0 + TIME) * 1.7 - TIME * 2.6);
		float g = exp(-across * across) * exp(-along * along) * mix(mix(0.25, 1.0, step(-0.3, fine)), 1.0, solid * 0.7);
		lit += glint_b[i].rgb * glint_b[i].a * floor(g * 4.0 + b) / 4.0;
	}
	for (int i = 0; i < pool_count; i++) {
		vec2 d = world_pos.xz - pool_a[i].xy;
		float r = length(d) / pool_a[i].z;
		if (r >= 1.15) {
			continue;
		}
		float a;
		if (pool_a[i].w > 0.0) {
			// the grate projected on the water: bright squares between dark bars, gently wavy
			vec2 warp = vec2(sin(d.y * 2.3 + TIME * 1.1), sin(d.x * 2.1 - TIME * 0.9)) * 0.11;
			vec2 c = abs(fract(d / pool_a[i].w + warp) - 0.5);
			float bar = smoothstep(0.3, 0.45, max(c.x, c.y));
			float body = 1.0 - smoothstep(0.3, 1.05, r);
			float caustic = step(0.94, sin(d.x * 3.3 + sin(d.y * 2.7 + TIME) * 1.8 + TIME * 0.6) * sin(d.y * 1.9 - TIME * 0.4));
			a = body * (1.0 - bar * 0.82) * 0.8 + body * caustic * 0.55;
		} else {
			float ring = step(1.3, sin(r * 15.0 - TIME * 2.2 + sin(atan(d.y, d.x) * 5.0 + TIME) * 0.9) + ripple * 0.35);
			float body = 1.0 - smoothstep(0.2, 1.1, r + ripple * 0.07);
			a = body * 0.55 + ring * (1.0 - smoothstep(0.7, 1.15, r)) * 0.7;
		}
		lit += pool_b[i].rgb * pool_b[i].a * floor(a * 12.0 + b) / 12.0;
	}
	if (wake.z > 0.0) {
		vec2 d = world_pos.xz - wake.xy;
		float r = length(d) / wake.z;
		if (r < 1.0) {
			float ring = step(0.55, sin(r * 17.0 - TIME * 8.0 + sin(atan(d.y, d.x) * 3.0 + TIME * 2.0) * 1.4));
			lit += wake_color * ring * floor((1.0 - r) * 4.0 + b) / 4.0;
		}
	}
	if (color.a < b && dot(lit, lit) < 0.001) {
		discard;
	}
	if (ps1_fade.w > 0.0 && 1.0 - smoothstep(ps1_fade.z, ps1_fade.w, length(VERTEX)) < b) {
		discard;
	}
	vec3 ta = texture(water_tex, affine_uv.xy / affine_w).rgb;
	vec3 tb = texture(water_tex, affine_uv.zw / affine_w).rgb;
	ALBEDO = color.rgb * (ta * 0.6 + tb * 0.6);
	EMISSION = emission_color * emission_energy + lit;
}
