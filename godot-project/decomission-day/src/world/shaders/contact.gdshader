shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;

// bayangan kontak lembut di bawah prop & karakter

uniform float strength = 0.62;
uniform float softness = 0.55;

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = v + normalize(-v) * 1.4;
}

void fragment() {
	vec2 d = abs(UV * 2.0 - 1.0);
	vec2 q = max(d - vec2(1.0 - softness), vec2(0.0)) / softness;
	float k = 1.0 - clamp(length(q), 0.0, 1.0);
	ALBEDO = vec3(0.0);
	ALPHA = k * k * (3.0 - 2.0 * k) * strength;
}
