shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://src/world/shaders/sprite.gdshaderinc"

// api: suhu turun seiring umur lalu terkikis jadi jelaga. asap: cahaya semu dari kiri atas
// ditambah pijar api dari bawah selagi muda.

void fragment() {
	vec4 t = texture(atlas, UV);
	float r2 = clamp(dot(lq, lq), 0.0, 1.0);
	if (kind == 2.0 || kind == 6.0) {
		float n = t.r;
		float cut = age * 0.92;
		float body = t.a * smoothstep(cut - 0.12, cut + 0.2, n);
		float h = clamp(n * 0.95 + (1.0 - r2) * 0.42 - age * 1.25, 0.0, 1.0);
		vec3 f = mix(vec3(0.022, 0.012, 0.009), vec3(0.95, 0.15, 0.018), smoothstep(0.06, 0.36, h));
		f = mix(f, vec3(2.3, 0.82, 0.12), smoothstep(0.32, 0.66, h));
		f = mix(f, vec3(3.4, 2.1, 0.85), smoothstep(0.66, 1.0, h));
		float lum = dot(f, vec3(0.34, 0.46, 0.2));
		f = mix(lum * COLOR.rgb * 1.5, f, step(2.97, COLOR.r + COLOR.g + COLOR.b));
		float a = body * COLOR.a;
		ALBEDO = f * a * energy;
		ALPHA = a * mix(0.88, 0.55, smoothstep(0.3, 0.9, h));
	} else if (kind == 1.0 || kind == 5.0) {
		float n = t.r;
		float a = t.a * smoothstep(age * 0.75 - 0.2, age * 0.75 + 0.3, n) * COLOR.a;
		float lit = clamp(0.5 + dot(lq, vec2(-0.26, 0.42)) + (n - 0.5) * 0.9, 0.0, 1.3);
		float hot = clamp(extra - 1.0, 0.0, 1.0) * (1.0 - smoothstep(0.0, 0.55, age));
		vec3 c = COLOR.rgb * (0.3 + 1.05 * lit) + vec3(1.5, 0.42, 0.07) * hot * smoothstep(0.35, 0.9, n) * (1.0 - r2);
		ALBEDO = c * a;
		ALPHA = a;
	} else {
		float a = t.a * COLOR.a;
		ALBEDO = COLOR.rgb * a;
		ALPHA = a;
	}
}
