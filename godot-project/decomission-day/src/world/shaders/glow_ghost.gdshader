shader_type spatial;
render_mode blend_mix, depth_draw_always, unshaded, shadows_disabled;

instance uniform float fade = 1.0;

void fragment() {
	vec3 c = clamp(COLOR.rgb, 0.0, 1.0);
	c = mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
	c *= 0.35 + clamp(COLOR.a, 0.0, 1.0) * 4.0;
	// renderer web menulis warna apa adanya, jadi hasil hitungan linear dikodekan di sini
	if (OUTPUT_IS_SRGB) {
		c = mix(vec3(0.0), pow(max(c, vec3(1e-5)), vec3(1.0 / 2.2)), greaterThan(c, vec3(0.0)));
	}
	ALBEDO = c;
	ALPHA = fade;
}
