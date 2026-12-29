shader_type spatial;
#ifdef LOW_SPEC
render_mode diffuse_lambert, specular_disabled;
#else
render_mode diffuse_burley, specular_schlick_ggx;
#endif

// cat marka jalan yang aus: berlubang mengikuti derau, basah bersama aspal di bawahnya

uniform sampler2D tex_macro : filter_linear_mipmap, repeat_enable;
uniform vec3 paint : source_color = vec3(0.7);
uniform float wear = 0.5;
uniform vec2 scroll = vec2(0.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz + scroll;
	float a = texture(tex_macro, p * 0.031).g;
	float b = texture(tex_macro, p * 0.115).r;
	float k = a * 0.45 + b * 0.55;
	if (k > 0.86 - wear * 0.46) {
		discard;
	}
	float edge = 1.0 - smoothstep(0.7 - wear * 0.46, 0.86 - wear * 0.46, k);
	ALBEDO = paint * mix(0.42, 0.95, edge) * (0.82 + b * 0.3);
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
}
