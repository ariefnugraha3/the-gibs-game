shader_type spatial;
#ifdef LOW_SPEC
render_mode diffuse_lambert, specular_disabled;
#else
render_mode diffuse_burley, specular_schlick_ggx;
#endif

// gedung MultiMesh: fasad prosedural berskala dunia dengan kusen menjorok dan ruangan
// semu (interior mapping) di balik jendela yang menyala

uniform sampler2D tex_macro : filter_linear_mipmap, repeat_enable;
uniform float glow = 1.0;
uniform float lit_ratio = 0.3;

varying vec3 lp;
varying flat vec3 ln;
varying flat vec3 dims;
varying flat float seed;
varying vec3 ldir;
#ifdef DIM
instance uniform float fade = 1.0;
#endif

float hash1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	dims = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	ln = NORMAL;
	lp = (VERTEX + vec3(0.5)) * dims;
	seed = COLOR.a < 0.995 ? COLOR.a : hash1(floor(MODEL_MATRIX[3].xz * 0.37));
	// sumbu gedung ortogonal: proyeksi biasa menggantikan inverse() yang mahal
	vec3 rel = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - INV_VIEW_MATRIX[3].xyz;
	ldir = vec3(dot(rel, MODEL_MATRIX[0].xyz) / dims.x, dot(rel, MODEL_MATRIX[1].xyz) / dims.y, dot(rel, MODEL_MATRIX[2].xyz) / dims.z);
}

void fragment() {
#ifdef DIM
	if (fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584)))) > fade) {
		discard;
	}
#endif
	float mac = texture(tex_macro, (abs(ln.x) > 0.5 ? lp.zy : lp.xy) * 0.017 + seed * 7.0).r;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
	if (ln.y > 0.5) {
		vec2 e2 = min(lp.xz, dims.xz - lp.xz);
		float e = min(e2.x, e2.y);
		vec3 g = texture(tex_macro, lp.xz * 0.013 + seed).rgb;
		vec3 roof = mix(vec3(0.03, 0.032, 0.036), vec3(0.075, 0.074, 0.074), g.r) * (0.6 + COLOR.r * 1.2);
		float seam = step(0.96, fract(lp.x / 11.0)) + step(0.96, fract(lp.z / 11.0));
		roof *= 1.0 - 0.25 * min(seam, 1.0);
		float wet = smoothstep(0.55, 0.63, g.b);
		ALBEDO = mix(roof * mix(1.0, 0.5, wet), COLOR.rgb * 0.7, 1.0 - step(1.5, e));
		ROUGHNESS = e < 1.5 ? 0.8 : mix(0.8, 0.12, wet);
		SPECULAR = 0.4;
		if (e > 1.5 && e < 3.4) { ALBEDO *= 0.45; }
	} else {
		bool side = abs(ln.x) > 0.5;
		float width = side ? dims.z : dims.x;
		float u = side ? lp.z : lp.x;
		vec3 d = normalize(ldir);
		float du = side ? d.z : d.x;
		float dw = max(-dot(d, ln), 0.05);
		float dv = d.y;

		// bobot gaya fasad 0..3; ternary vec4 bertingkat membuat compiler Vulkan Intel crash
		float sk = floor(seed * 3.99);
		vec4 w = vec4(1.0) - min(abs(vec4(0.0, 1.0, 2.0, 3.0) - sk), 1.0);
		float fh = 13.0 - 1.5 * w.y;
		float bays = max(2.0, round(width / dot(w, vec4(9.5, 6.6, 8.0, 8.0))));
		float bw = width / bays;
		vec2 size = vec2(bw, fh);
		vec2 g = vec2(u / bw, lp.y / fh);
		vec2 id = floor(g);
		vec2 f = fract(g) * size;
		bool ground = id.y < 0.5;

		// bukaan jendela per gaya: (kiri, bawah, kanan, atas)
		float gk = ground ? 1.0 : 0.0;
		float mx = mix(dot(w, vec4(1.5, 0.35, 0.0, 2.0)), 0.9, gk);
		float mb = mix(dot(w, vec4(3.4, 1.7, 4.2, 3.6)), 0.4, gk);
		float mt = mix(dot(w, vec4(2.2, 0.4, 2.0, 2.8)), 3.2, gk);
		vec4 op = vec4(mx, mb, bw - mx, fh - mt);

		vec3 wall = COLOR.rgb * (0.78 + mac * 0.45);
		float streak = texture(tex_macro, vec2(u * 0.09 + seed, lp.y * 0.006)).g;
		wall *= mix(0.72, 1.06, smoothstep(0.3, 0.62, streak));
		wall *= mix(1.0, 0.7, 1.0 - smoothstep(0.0, 1.4, f.y));
		wall *= mix(0.4, 1.0, smoothstep(0.0, 20.0, lp.y));
		if (f.y > fh - 0.9) { wall *= 1.22; }

		// kusen menjorok: geser titik ke bidang kaca sesuai arah pandang
		float rec = 1.1 - 0.75 * w.y;
		vec2 q = f + vec2(du, dv) / dw * rec;
		bool face = f.x > op.x && f.x < op.z && f.y > op.y && f.y < op.w;
		if (!face) {
			ALBEDO = wall;
		} else if (q.x < op.x || q.x > op.z || q.y < op.y || q.y > op.w) {
			ALBEDO = wall * (q.y > op.w ? 0.28 : 0.5);
		} else {
			float h = hash1(id + seed * 91.0 + (side ? 40.0 : 0.0));
			float h2 = hash1(id * 1.7 + 13.0 + seed * 37.0);
			float mid = abs(q.x - (op.x + op.z) * 0.5);
			bool mull = mid < 0.16 || (w.y < 0.5 && abs(q.y - (op.w - 2.2)) < 0.14) || q.x < op.x + 0.18 || q.x > op.z - 0.18 || q.y < op.y + 0.2;
			bool lit = h < (ground ? 0.5 : lit_ratio);
			vec3 warm = h2 < 0.72 ? vec3(1.0, 0.63, 0.3) : (h2 < 0.9 ? vec3(1.0, 0.86, 0.66) : vec3(0.5, 0.78, 0.86));
			ALBEDO = vec3(0.012, 0.015, 0.02);
			ROUGHNESS = 0.07;
			SPECULAR = 0.7;
			if (mull) {
				ALBEDO = COLOR.rgb * 0.32;
				ROUGHNESS = 0.6;
			} else if (lit) {
#ifdef LOW_SPEC
				EMISSION = warm * glow * (0.25 + 0.75 * smoothstep(op.y, op.w, q.y));
#else
				// kotak ruangan: sinar terhadap dinding samping, lantai/plafon, dan belakang
				float depth = 9.0;
				vec3 rd = vec3(du, dv, dw);
				vec3 rp = vec3(q, 0.0);
				float tx = (du > 0.0 ? bw - rp.x : -rp.x) / (abs(du) < 0.001 ? 0.001 : du);
				float ty = (dv > 0.0 ? fh - rp.y : -rp.y) / (abs(dv) < 0.001 ? -0.001 : dv);
				float tz = depth / dw;
				float t = min(tz, min(tx, ty));
				vec3 hp = rp + rd * t;
				vec3 room = mix(vec3(0.62, 0.55, 0.46), vec3(0.42, 0.47, 0.5), h2);
				if (t == tz) {
					float shelf = step(hp.y, fh * (0.3 + 0.35 * h2)) * step(0.3, fract(hp.x * 0.21 + h));
					room *= mix(1.0, 0.25, shelf);
				} else if (t == ty) {
					room *= dv < 0.0 ? 0.42 : 1.5;
				} else {
					room *= 0.7;
				}
				float fall = 1.25 / (1.0 + 0.012 * dot(hp - vec3(bw * 0.5, fh, depth * 0.5), hp - vec3(bw * 0.5, fh, depth * 0.5)));
				vec3 e = room * warm * fall * 1.5;
				float blind = step(0.55, h2) * step(op.w - (op.w - op.y) * fract(h2 * 7.0) * 0.8, q.y);
				float slat = 0.6 + 0.4 * step(0.35, fract(q.y * 1.4));
				e = mix(e, warm * 0.42 * slat, blind);
				EMISSION = e * glow;
#endif
			} else if (h > 0.94) {
				EMISSION = warm * 0.05;
			}
		}
	}
	// renderer web menulis warna apa adanya, jadi hasil hitungan linear dikodekan di sini
	if (OUTPUT_IS_SRGB) {
		ALBEDO = mix(vec3(0.0), pow(max(ALBEDO, vec3(1e-5)), vec3(1.0 / 2.2)), greaterThan(ALBEDO, vec3(0.0)));
		EMISSION = mix(vec3(0.0), pow(max(EMISSION, vec3(1e-5)), vec3(1.0 / 2.2)), greaterThan(EMISSION, vec3(0.0)));
	}
}
