shader_type spatial;
#ifdef LOW_SPEC
render_mode diffuse_lambert, specular_disabled;
#else
render_mode diffuse_burley, specular_schlick_ggx;
#endif

// prop & karakter hasil MeshBaker: warna di COLOR, roughness/metal di UV. Kotoran dan
// goresan dari derau ruang objek memecah bidang polos.

uniform sampler2D tex_macro : filter_linear_mipmap, repeat_enable;
uniform float rim_energy = 0.0;
uniform vec3 rim_color : source_color = vec3(0.62, 0.74, 1.0);
uniform float grime = 0.5;
uniform float grime_scale = 0.06;
uniform vec4 tint : source_color = vec4(1.0);

varying vec3 op;
varying flat vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
}

void fragment() {
	vec3 c = clamp(COLOR.rgb, 0.0, 1.0);
	c = mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
	c *= tint.rgb;
	float r = clamp(UV.x, 0.05, 1.0);
	float m = clamp(UV.y, 0.0, 1.0);
#ifndef LOW_SPEC
	vec3 an = abs(on);
	vec2 q = an.y > 0.6 ? op.xz : (an.x > an.z ? op.zy : op.xy);
	vec3 n1 = texture(tex_macro, q * grime_scale + 0.31).rgb;
	vec3 n2 = texture(tex_macro, q * grime_scale * vec2(5.3, 3.1)).rgb;
	float low = 1.0 - smoothstep(0.0, 9.0, op.y);
	float dirt = smoothstep(0.36, 0.78, n1.r * 0.72 + n2.g * 0.16 + low * 0.16);
	float scratch = smoothstep(0.7, 0.78, n2.b) * step(0.2, m);
	c = mix(c, c * 0.45 + vec3(0.012, 0.01, 0.008), dirt * grime);
	c = mix(c, c * 1.3 + vec3(0.03), scratch * grime * 0.5);
	r = clamp(r + (n2.r - 0.5) * 0.35 * grime + dirt * grime * 0.25 - scratch * 0.15, 0.08, 1.0);
#endif
	// renderer web menulis warna apa adanya, jadi hasil hitungan linear dikodekan di sini
	if (OUTPUT_IS_SRGB) {
		c = mix(vec3(0.0), pow(max(c, vec3(1e-5)), vec3(1.0 / 2.2)), greaterThan(c, vec3(0.0)));
	}
	ALBEDO = c;
	ROUGHNESS = r;
	METALLIC = m;
	SPECULAR = 0.5;
	vec3 e = vec3(0.0);
	if (rim_energy > 0.0) {
		float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float up = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.6 + 0.55, 0.0, 1.0);
		e += rim_color * f * f * f * up * rim_energy;
	}
	EMISSION = e;
}
