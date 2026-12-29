shader_type spatial;
#ifdef LOW_SPEC
render_mode diffuse_lambert, specular_disabled;
#else
render_mode diffuse_burley, specular_schlick_ggx;
#endif

// pelataran monas: ubin radial, cincin emas, nat tajam di semua jarak, permukaan lembap

uniform sampler2D tex_macro : filter_linear_mipmap, repeat_enable;

varying vec2 lp;

void vertex() {
	lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - MODEL_MATRIX[3].xz;
}

float line(float d, float w) {
	float a = max(fwidth(d) * 1.2, 1e-4);
	return 1.0 - smoothstep(w - a, w + a, abs(d));
}

float h2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float r = length(lp);
	float ang = atan(lp.y, lp.x) / TAU + 0.5;
	float ring = floor(r / 6.0);
	float cnt = max(12.0, floor(ring * 3.0) * 2.0 + 12.0);
	float seg = ang * cnt + 0.5 * mod(ring, 2.0);
	float cell = h2(vec2(ring, floor(seg)));
	vec3 n1 = texture(tex_macro, lp * 0.011).rgb;
	vec3 n2 = texture(tex_macro, lp * 0.083).rgb;
	vec3 c = mix(vec3(0.17, 0.155, 0.13), vec3(0.27, 0.245, 0.2), cell * 0.7 + n2.r * 0.3);
	c *= 0.72 + 0.5 * n1.g;
	float wedge = step(0.5, fract(ang * 6.0)) * step(44.0, r) * step(r, 70.0);
	c = mix(c, c * vec3(0.5, 0.46, 0.44), wedge);
	float arc = (fract(seg) - 0.5) * TAU * r / cnt;
	float half_w = 0.5 * TAU * r / cnt;
	float nat = max(line(fract(r / 6.0) * 6.0, 0.16), line(half_w - abs(arc), 0.16));
	nat = max(nat, line(6.0 - fract(r / 6.0) * 6.0, 0.16));
	float gold = max(max(line(r - 20.0, 1.0), line(r - 88.0, 1.0)), line(r - 42.0, 0.6));
	float star = line((fract(ang * 8.0) - 0.5) * TAU * r / 8.0, max(0.0, 1.5 - r * 0.02)) * step(20.0, r) * step(r, 76.0);
	gold = max(gold, star);
	float damp = smoothstep(0.45, 0.75, n1.r * 0.7 + n2.b * 0.3);
	c = mix(c, vec3(0.035, 0.032, 0.028), nat * 0.8);
	c = mix(c, vec3(0.62, 0.43, 0.16), gold);
	c *= mix(1.0, 0.6, damp);
	// renderer web menulis warna apa adanya, jadi hasil hitungan linear dikodekan di sini
	if (OUTPUT_IS_SRGB) {
		c = mix(vec3(0.0), pow(max(c, vec3(1e-5)), vec3(1.0 / 2.2)), greaterThan(c, vec3(0.0)));
	}
	ALBEDO = c;
	METALLIC = gold * 0.75;
	ROUGHNESS = mix(mix(0.72, 0.2, damp), 0.3, gold) + nat * 0.25;
	SPECULAR = 0.5;
}
