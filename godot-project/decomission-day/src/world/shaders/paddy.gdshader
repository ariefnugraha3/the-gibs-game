shader_type spatial;
#ifdef LOW_SPEC
render_mode diffuse_lambert, specular_disabled;
#else
render_mode diffuse_burley, specular_schlick_ggx;
#endif

// petak sawah: barisan rumpun padi di atas air tipis, arah baris per petak dari warna

uniform sampler2D tex_macro : filter_linear_mipmap, repeat_enable;

varying vec3 op;
varying float up;

void vertex() {
	op = VERTEX;
	up = NORMAL.y;
}

void fragment() {
	vec3 vc = clamp(COLOR.rgb, 0.0, 1.0);
	vec3 c = mix(vec3(0.0), pow(max(vc, vec3(1e-5)), vec3(2.2)), greaterThan(vc, vec3(0.0)));
	vec2 p = op.xz;
	float dir = step(0.5, fract(COLOR.g * 57.0));
	vec2 q = mix(p, p.yx, dir);
	float fw = clamp(1.0 - fwidth(q.x) * 0.55, 0.0, 1.0);
	float row = 0.5 + 0.5 * cos(q.x * 2.6);
	vec3 n = texture(tex_macro, p * 0.05).rgb;
	vec3 n2 = texture(tex_macro, p * vec2(0.21, 0.27)).rgb;
	float clump = smoothstep(0.3, 0.7, row * 0.7 + n2.r * 0.5 * (0.6 + 0.4 * sin(q.y * 3.1)));
	clump = mix(0.62, clump, fw);
	float wet = smoothstep(0.4, 0.62, n.g);
	vec3 soil = mix(vec3(0.05, 0.036, 0.02), vec3(0.03, 0.045, 0.05), wet);
	ALBEDO = mix(soil, c * (0.7 + n2.g * 0.7) * (0.75 + 0.5 * n.r), clump) * mix(0.55, 1.0, clamp(up, 0.0, 1.0));
	// renderer web menulis warna apa adanya, jadi hasil hitungan linear dikodekan di sini
	if (OUTPUT_IS_SRGB) {
		ALBEDO = mix(vec3(0.0), pow(max(ALBEDO, vec3(1e-5)), vec3(1.0 / 2.2)), greaterThan(ALBEDO, vec3(0.0)));
	}
	ROUGHNESS = mix(mix(0.8, 0.12, wet), 0.85, clump);
	SPECULAR = 0.5;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(mix(vec3(sin(q.x * 2.6), 0.0, 0.0), vec3(0.0, 0.0, sin(q.x * 2.6)), dir), 0.0)).xyz * 0.35 * fw * clump);
}
