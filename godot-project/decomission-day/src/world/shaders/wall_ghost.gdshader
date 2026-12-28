shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_lambert, specular_disabled, shadows_disabled;
#include "res://src/world/shaders/wall.gdshaderinc"

varying flat float fade_k;

void vertex() {
	float f = cell_fade(ivec2(UV2));
	fade_k = f;
	cell_uv = UV;
	cell_id = floor(UV2);
	kind = vec2(COLOR.g, floor(COLOR.b * 15.0 + 0.5));
	height_k = COLOR.a;
	if (f <= 0.004 || COLOR.r > 0.5) {
		VERTEX = vec3(0.0, -400.0, 0.0);
	}
}

void fragment() {
	vec3 col;
	float glow;
	float r;
	vec2 tilt;
	surface(col, glow, r, tilt);
	ALBEDO = col;
	EMISSION = accent * glow * accent_energy * (1.0 - fade_k);
	ALPHA = mix(1.0, 0.2, fade_k);
}
