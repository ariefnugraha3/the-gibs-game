shader_type spatial;
#ifdef LOW_SPEC
render_mode diffuse_lambert, specular_disabled;
#else
render_mode diffuse_burley, specular_schlick_ggx;
#endif

// permukaan tanah: uv planar dunia, variasi makro anti-ubin, lapisan basah, genangan
// berpantul, riak hujan, dan ao denah

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_macro : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_ao : hint_default_white, filter_linear, repeat_disable;

uniform float uv_scale = 0.02;
uniform float macro_scale = 0.0031;
uniform vec3 tint_a : source_color = vec3(1.0);
uniform vec3 tint_b : source_color = vec3(1.0);
uniform float macro_strength = 0.5;
uniform float normal_strength = 0.7;
uniform float rough = 0.9;
uniform float wetness = 0.0;
uniform float damp = 0.0;
uniform float rain = 0.0;
uniform vec4 ao_rect = vec4(0.0);
uniform float ao_strength = 0.0;
uniform float cell_variation = 0.0;
uniform float polish = 0.0;
uniform vec3 emis_color : source_color = vec3(0.0);
uniform float emis_energy = 0.0;
uniform vec2 scroll = vec2(0.0);
uniform float side_shade = 0.62;
#ifdef EDGE_CUT
uniform vec4 edge_rect = vec4(0.0, 0.0, 1.0, 1.0);
#endif

#ifdef SLIDE
instance uniform vec2 slide_off = vec2(0.0);
#endif

varying vec3 wpos;
varying flat vec3 wn;
#ifdef SLIDE
varying flat vec3 ln;
#endif

void vertex() {
#ifdef SLIDE
	vec3 dims = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	wpos = VERTEX * dims;
	ln = normalize(NORMAL);
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
#else
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
#endif
}

vec2 ripple(vec2 p, float t) {
	vec2 c = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
	float k = fract(t * 0.9 + h);
	vec2 o = f - (vec2(fract(h * 17.3), fract(h * 57.7)) - 0.5) * 0.5;
	float d = length(o);
	float ring = sin((d - k * 0.42) * 46.0) * smoothstep(0.09, 0.0, abs(d - k * 0.42)) * (1.0 - k);
	return o / max(d, 0.001) * ring;
}

void fragment() {
	vec3 an = abs(wn);
	bool top = an.y > 0.6;
#ifdef SLIDE
	vec3 aln = abs(ln);
	vec2 p = aln.y > 0.6 ? wpos.xz : (aln.x > aln.z ? wpos.zy : wpos.xy);
	p += scroll + slide_off;
#else
	vec2 p = top ? wpos.xz : (an.x > an.z ? wpos.zy : wpos.xy);
	p += scroll;
#endif
	vec2 uv = p * uv_scale;
	vec4 det = texture(tex_albedo, uv);
	vec3 m1 = texture(tex_macro, p * macro_scale).rgb;
#ifdef LOW_SPEC
	vec3 m2 = m1.gbr;
#else
	vec3 m2 = texture(tex_macro, p * macro_scale * 4.7 + vec2(0.37, 0.61)).rgb;
#endif

#ifdef EDGE_CUT
	vec2 ed = edge_rect.zw - abs(wpos.xz - edge_rect.xy);
	float en = texture(tex_macro, p * 0.021).g * 0.7 + texture(tex_macro, p * 0.083).r * 0.3;
	float ek = min(ed.x, ed.y) - en * 13.0;
	if (ek < 0.0) {
		discard;
	}
#endif

	float blend = clamp(m1.r * 0.65 + m2.g * 0.35, 0.0, 1.0);
	vec3 col = det.rgb * mix(tint_a, tint_b, smoothstep(0.32, 0.68, blend));
	float ms = macro_strength * (polish > 0.0 ? 0.45 : 1.0);
	col *= 1.0 + (m1.g * 0.6 + m2.r * 0.4 - 0.5) * ms;
#ifndef LOW_SPEC
	// lecet dan noda halus supaya kotoran tidak terbaca sebagai awan
	vec3 fx = texture(tex_macro, p * vec2(0.071, 0.017) + 0.13).rgb;
	vec3 fy = texture(tex_macro, p * vec2(0.013, 0.083) + 0.57).rgb;
	float scuff = smoothstep(0.62, 0.7, fx.g) * 0.55 + smoothstep(0.64, 0.72, fy.r) * 0.45;
	col *= 1.0 - scuff * (0.22 * polish + 0.1);
#endif

	float cell_h = 0.0;
	if (cell_variation > 0.0) {
		vec2 id = floor(uv);
		cell_h = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
		col *= 1.0 + (cell_h - 0.5) * cell_variation;
	}

#ifdef EDGE_CUT
	col *= mix(vec3(0.42, 0.46, 0.3), vec3(1.0), smoothstep(0.0, 3.4, ek));
#endif

	float lake = m1.b * 0.8 + m2.g * 0.2;
	float puddle = wetness * smoothstep(0.6, 0.632, lake);
	float film = clamp(damp * (0.45 + 0.9 * smoothstep(0.3, 0.6, lake)) + wetness * smoothstep(0.5, 0.6, lake) * 0.6, 0.0, 1.0);
	col *= mix(1.0, 0.68, film) * mix(1.0, 0.72, puddle);

	if (ao_strength > 0.0 && top) {
		vec2 auv = (wpos.xz - ao_rect.xy) * ao_rect.zw;
		col *= mix(1.0, texture(tex_ao, auv).r, ao_strength);
	}
	if (!top) {
		col *= side_shade;
	}

	ALBEDO = col;
	float r = mix(rough, 0.42 + m2.r * 0.14, film);
	r = mix(r, rough * (0.45 + 0.5 * m2.g) + cell_h * 0.08, polish);
	ROUGHNESS = top ? mix(r, 0.045, puddle) : rough;
	// air sedikit dilebihkan pantulannya karena kamera melihat dari atas (fresnel kecil)
	SPECULAR = top ? mix(0.3, 0.95, max(puddle, film * 0.5)) : 0.25;
	METALLIC = 0.0;
	if (emis_energy > 0.0) {
		EMISSION = emis_color * det.a * emis_energy;
	}
#ifndef LOW_SPEC
	if (top) {
		vec2 n = (texture(tex_normal, uv).xy * 2.0 - 1.0) * normal_strength * (1.0 - puddle * 0.97) * (1.0 - film * 0.35);
		if (rain > 0.0) {
			vec2 rp = ripple(p * 0.21, TIME) + ripple(p * 0.29 + 7.3, TIME * 1.13 + 0.5);
			n += rp * rain * (0.05 + puddle * 0.22);
		}
#ifdef SLIDE
		vec3 bx = normalize(MODEL_MATRIX[0].xyz);
		vec3 by = normalize(MODEL_MATRIX[1].xyz);
		vec3 bz = normalize(MODEL_MATRIX[2].xyz);
		vec3 wn_pert = aln.y > 0.6 ? (bx * n.x + by + bz * n.y) : (bx * n.x + by * n.y + bz);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn_pert), 0.0)).xyz);
#else
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, n.y)), 0.0)).xyz);
#endif
	}
#endif
}
