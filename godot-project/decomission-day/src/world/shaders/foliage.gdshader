shader_type spatial;
#ifdef LOW_SPEC
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#else
render_mode cull_disabled, diffuse_burley;
#endif

// daun & rumput: kartu berlubang alpha, normal bundar dari pusat tajuk, goyang angin

uniform sampler2D tex_leaf : filter_linear_mipmap, repeat_disable;
uniform float sway = 0.5;

varying vec3 vn;
#ifdef DIM
instance uniform float fade = 1.0;
#endif

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.3 + dot(w.xz, vec2(0.021, 0.017));
	float k = COLOR.a * sway;
	VERTEX.x += (sin(t) + 0.5 * sin(t * 2.7 + w.y * 0.4)) * k;
	VERTEX.z += (cos(t * 0.8) + 0.4 * sin(t * 3.1 + w.x * 0.3)) * k;
	vn = normalize((MODELVIEW_NORMAL_MATRIX * NORMAL));
}

void fragment() {
#ifdef DIM
	if (fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584)))) > fade) {
		discard;
	}
#endif
	vec4 t = texture(tex_leaf, UV);
	vec2 tex_uv = UV * vec2(textureSize(tex_leaf, 0));
	vec2 dux = dFdx(tex_uv);
	vec2 duy = dFdy(tex_uv);
	float lod = 0.5 * log2(max(max(dot(dux, dux), dot(duy, duy)), 1e-6));
	ALPHA = clamp(t.a * (1.0 + max(lod, 0.0) * 0.28), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	// msaa mengekstrapolasi warna simpul di tepi kartu; nilai negatif/nol di pow = nan pada GLSL ES 3.00
	vec3 vc = clamp(COLOR.rgb, 0.0, 1.0);
	vec3 c = mix(vec3(0.0), pow(max(vc, vec3(1e-5)), vec3(2.2)), greaterThan(vc, vec3(0.0))) * (t.rgb * t.rgb * 1.7);
	// renderer web menulis warna apa adanya, jadi hasil hitungan linear dikodekan di sini
	if (OUTPUT_IS_SRGB) {
		c = mix(vec3(0.0), pow(max(c, vec3(1e-5)), vec3(1.0 / 2.2)), greaterThan(c, vec3(0.0)));
	}
	ALBEDO = c;
	NORMAL = normalize(vn + vec3(0.0, 0.0, 1e-4));
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
#ifndef LOW_SPEC
	BACKLIGHT = c * vec3(0.55, 0.6, 0.25);
#endif
}
