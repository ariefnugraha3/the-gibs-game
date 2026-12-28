shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

// cincin kejut ledakan di tanah: quad datar, progres 0..1 per instance

instance uniform vec4 ring_color : source_color = vec4(1.0, 0.6, 0.25, 1.0);
instance uniform float progress = 0.0;

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = v + normalize(-v) * 1.6;
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float w = mix(0.34, 0.07, progress);
	float edge = smoothstep(1.0 - w, 1.0 - w * 0.25, r) * (1.0 - smoothstep(0.96, 1.0, r));
	float fill = (1.0 - smoothstep(0.0, 1.0, r)) * (1.0 - progress) * 0.35;
	float k = (1.0 - progress) * (1.0 - progress);
	ALBEDO = ring_color.rgb * 1.6;
	ALPHA = (edge * 0.75 + fill) * k;
}
