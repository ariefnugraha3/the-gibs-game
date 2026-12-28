shader_type spatial;
#ifdef LOW_SPEC
render_mode diffuse_lambert, specular_disabled;
#else
render_mode diffuse_lambert, specular_schlick_ggx;
#endif

uniform sampler2D tex_macro : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.03, 0.12, 0.18);
uniform vec3 shallow : source_color = vec3(0.1, 0.32, 0.4);
uniform float scale = 0.02;
uniform float foam = 0.35;
uniform vec2 scroll = vec2(0.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (wpos.xz + scroll) * scale;
	vec2 n1 = texture(tex_normal, p + vec2(TIME * 0.011, TIME * 0.017)).xy * 2.0 - 1.0;
	vec2 n2 = texture(tex_normal, p * 2.3 - vec2(TIME * 0.019, TIME * 0.013)).xy * 2.0 - 1.0;
	vec2 n = n1 + n2;
	float m = texture(tex_macro, p * 0.21 + n * 0.012).r;
	float c = texture(tex_macro, p * 0.9 + n * 0.05 + vec2(TIME * 0.006)).b;
	vec3 col = mix(deep, shallow, smoothstep(0.3, 0.75, m));
	float fn = texture(tex_macro, p * 6.1 + n * 0.09).r;
	float fk = smoothstep(0.58, 0.9, c * 0.62 + fn * 0.5) * smoothstep(0.02, 0.34, abs(n.x + n.y));
	col += vec3(0.42, 0.52, 0.54) * fk * foam;
	ALBEDO = col;
	ROUGHNESS = 0.22;
	SPECULAR = 0.55;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x * 0.35, 1.0, n.y * 0.35)), 0.0)).xyz);
}
