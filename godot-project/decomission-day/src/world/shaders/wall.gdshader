shader_type spatial;
#ifdef LOW_SPEC
render_mode diffuse_lambert, specular_disabled;
#else
render_mode diffuse_lambert, specular_schlick_ggx;
#endif
#include "res://src/world/shaders/wall.gdshaderinc"

void vertex() {
	ivec2 c = ivec2(UV2);
	bool hide = cell_fade(c) > 0.004;
	if (COLOR.r > 0.5) {
		hide = hide || cell_fade(c + ivec2(round(NORMAL.xz))) <= 0.004;
	}
	cell_uv = UV;
	cell_id = floor(UV2);
	kind = vec2(COLOR.g, floor(COLOR.b * 15.0 + 0.5));
	height_k = COLOR.a;
	if (hide) {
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
	ROUGHNESS = r;
	SPECULAR = 0.45;
	EMISSION = accent * glow * accent_energy;
#ifndef LOW_SPEC
	if (kind.x > 0.5) {
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(tilt.x, 1.0, tilt.y)), 0.0)).xyz);
	} else {
		// relief panel: tinggi diturunkan dari kecerahan tekstur
		vec2 o = vec2(1.0 / 256.0, 1.0 / 128.0);
		float c0 = texture(tex_wall, cell_uv).g;
		float cx = texture(tex_wall, cell_uv + vec2(o.x, 0.0)).g;
		float cy = texture(tex_wall, cell_uv + vec2(0.0, o.y)).g;
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		vec3 side = normalize(cross(up, NORMAL));
		NORMAL = normalize(NORMAL - side * (cx - c0) * 3.0 + up * (cy - c0) * 3.0);
	}
#endif
}
