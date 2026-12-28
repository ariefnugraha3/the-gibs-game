shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://src/world/shaders/sprite.gdshaderinc"

void fragment() {
	vec4 t = texture(atlas, UV);
	ALBEDO = COLOR.rgb * energy;
	ALPHA = t.a * COLOR.a;
}
