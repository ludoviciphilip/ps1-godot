// Still shallow water over a dark floor (PS1Pool): see-through in dithered steps, slow ripples
// and the reflection of point lights (flames) worked out per pixel, broken by the ripples.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;

global uniform vec2 ps1_snap_resolution;
global uniform float ps1_jitter_enabled;

uniform vec4 deep : source_color = vec4(0.03, 0.09, 0.12, 0.72);
uniform vec3 sheen : source_color = vec3(0.12, 0.3, 0.36);
uniform vec3 points[24];
uniform vec3 colors[24];
uniform int count = 0;
uniform float ripple = 0.035;
uniform float speed = 0.5;

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (ps1_jitter_enabled > 0.5) {
		vec2 grid = ps1_snap_resolution * 0.5;
		clip.xy = round(clip.xy / clip.w * grid) / grid * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy * ps1_snap_resolution.y / VIEWPORT_SIZE.y) % 4;
	float b = (BAYER[p.y * 4 + p.x] + 0.5) / 16.0;
	float t = TIME * speed;
	float wx = sin(world.x * 5.3 + t * 2.0 + sin(world.z * 3.1 - t)) + 0.6 * sin(world.z * 11.0 - t * 3.0);
	float wz = sin(world.z * 4.7 - t * 1.6 + sin(world.x * 2.7 + t)) + 0.6 * sin(world.x * 9.0 + t * 2.6);
	vec3 n = normalize(vec3(wx * ripple, 1.0, wz * ripple));
	vec3 view = normalize(world - INV_VIEW_MATRIX[3].xyz);
	vec3 r = reflect(view, n);
	// grazing angles mirror more
	float fres = pow(1.0 - clamp(-view.y, 0.0, 1.0), 2.0);
	float band = floor((wx + wz) * 0.9 + b) * 0.12;
	// thin bright crests make the surface read as water even away from any flame
	float crest = step(0.94, sin((wx + wz) * 2.6)) * step(0.75, sin(world.x * 2.1 - world.z * 1.7 + t));
	vec3 col = deep.rgb + sheen * (fres * 0.75 + max(band, 0.0) * 0.3 + crest * 0.5);
	float alpha = deep.a + fres * 0.2;
	float glint = 0.0;
	vec3 light = vec3(0.0);
	for (int i = 0; i < count; i++) {
		vec3 d = points[i] - world;
		vec3 miss = d - r * max(dot(d, r), 0.0);
		// flames are tall: forgive more vertically than sideways, so they stretch into streaks
		float k = length(vec3(miss.x, miss.y * 0.3, miss.z));
		float s = clamp(1.0 - k / 0.27, 0.0, 1.0) / (1.0 + dot(d, d) * 0.02);
		light += colors[i] * s;
		glint += s;
	}
	if (glint > b * 0.5) {
		col += light * 1.9;
		alpha = 1.0;
	}
	ALBEDO = col;
	ALPHA = clamp(floor(alpha * 8.0 + b) / 8.0, 0.0, 1.0);
}
