shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// hujan / bara / debu: satu multimesh, posisi dibungkus di sekitar kamera sepenuhnya di
// vertex shader sehingga tidak ada biaya cpu

uniform vec3 velocity = vec3(0.0, -10.0, 0.0);
uniform vec3 box = vec3(280.0, 120.0, 280.0);
uniform float sway = 0.0;
uniform vec2 size = vec2(0.5, 0.5);
uniform float streak = 0.0;
uniform vec4 col : source_color = vec4(1.0);
uniform float glow = 1.0;
uniform float flicker = 0.0;
uniform float soft = 1.0;

varying float fade;

void vertex() {
	vec3 rnd = INSTANCE_CUSTOM.xyz;
	float s = INSTANCE_CUSTOM.w;
	vec3 fwd = -normalize(INV_VIEW_MATRIX[2].xyz);
	vec3 cam = CAMERA_POSITION_WORLD;
	float reach = (cam.y - 14.0) / max(-fwd.y, 0.2);
	vec3 mid = cam + fwd * reach;
	mid.y = box.y * 0.5 - 2.0;
	vec3 p = rnd * box + velocity * (0.8 + s * 0.4) * TIME;
	p += vec3(sin(TIME * 0.7 + s * 40.0), sin(TIME * 0.53 + s * 71.0) * 0.5, cos(TIME * 0.61 + s * 23.0)) * sway;
	p = mid + mod(p - mid, box) - box * 0.5;
	vec3 to_cam = normalize(cam - p);
	vec3 up = streak > 0.5 ? normalize(velocity) : normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 right = normalize(cross(up, to_cam));
	float k = streak > 0.5 ? 1.0 : 0.5 + s;
	vec3 w = p + right * VERTEX.x * size.x * k + up * VERTEX.y * size.y * k;
	vec3 e = abs(p - mid) / (box * 0.5);
	fade = (1.0 - smoothstep(0.82, 1.0, max(e.x, e.z))) * (1.0 - smoothstep(0.85, 1.0, e.y));
	fade *= mix(1.0, 0.35 + 0.65 * abs(sin(TIME * (3.0 + s * 5.0) + s * 90.0)), flicker);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = mix(1.0 - abs(q.x), clamp(1.0 - dot(q, q), 0.0, 1.0), soft);
	ALBEDO = col.rgb * glow;
	ALPHA = a * col.a * fade;
}
