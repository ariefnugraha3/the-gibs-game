shader_type canvas_item;

// latar menu: jakarta malam berlapis kabut, monas menyala, lampu sorot, dan pantulan kolam

uniform sampler2D tex_macro : filter_linear_mipmap, repeat_enable;
uniform float aspect = 1.777;
uniform vec2 parallax = vec2(0.0);

const float WATER = 0.165;

float h1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// satu deret gedung: x = topeng siluet, y = jendela menyala, z = sisi terang
vec3 row(vec2 p, float cw, float seed, float lo, float hi, float px) {
	float x = p.x / cw + seed * 7.31;
	float c = floor(x);
	float f = x - c;
	float r = h1(c + seed);
	float r2 = h1(c * 1.7 + seed + 3.1);
	float m = 0.03 + 0.13 * r2;
	float top = mix(lo, hi, r * r);
	float mid = abs(f - 0.5);
	if (r2 > 0.45) {
		top += 0.022 * step(mid, 0.3) + 0.018 * step(mid, 0.17);
	}
	if (r > 0.62) {
		top += 0.075 * step(mid, 0.012 * (0.06 / cw));
	}
	float inside = smoothstep(0.5 - m + px / cw, 0.5 - m - px / cw, mid);
	float body = inside * smoothstep(top + px, top - px, p.y);
	vec2 g = vec2(f * floor(cw * 150.0), p.y * 105.0);
	vec2 gi = floor(g);
	vec2 gf = fract(g);
	float on = step(0.78 + 0.12 * r2, h2(gi + c * 13.7 + seed * 31.0));
	float w = on * step(0.2, gf.x) * step(gf.x, 0.72) * step(0.25, gf.y) * step(gf.y, 0.7);
	w *= step(p.y, top - 0.03) * step(mid, 0.44 - m);
	return vec3(body, w * body * (0.45 + 0.55 * h2(gi + 5.0)), smoothstep(0.2, -0.45, f - 0.5));
}

vec3 world(vec2 p, float mx) {
	vec2 gd = (p - vec2(mx, 0.34)) * vec2(0.62, 1.0);
	float d = length(gd);
	float halo = exp(-d * 4.2);
	vec3 col = mix(vec3(0.27, 0.125, 0.065), vec3(0.028, 0.036, 0.058), smoothstep(0.08, 0.8, p.y));
	col += vec3(0.62, 0.27, 0.09) * halo * 0.72;

	float n = texture(tex_macro, vec2(p.x * 0.16 + TIME * 0.0016, p.y * 0.52)).r;
	float n2 = texture(tex_macro, vec2(p.x * 0.43 - TIME * 0.0011, p.y * 1.25 + 0.3)).g;
	float cl = smoothstep(0.38, 0.72, n * 0.62 + n2 * 0.42) * smoothstep(0.12, 0.5, p.y);
	col = mix(col, col * 0.42 + vec3(0.34, 0.15, 0.06) * exp(-d * 2.4) * 0.5, cl * 0.85);

	// dua lampu sorot menyapu awan
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		vec2 o = p - vec2(mx - 0.62 + fi * 1.02, 0.2);
		float a = (fi == 0.0 ? 0.34 : -0.42) + 0.16 * sin(TIME * (0.13 + fi * 0.05) + fi * 2.0);
		float b = abs(o.x * cos(a) - o.y * sin(a));
		float len = o.x * sin(a) + o.y * cos(a);
		col += vec3(0.36, 0.33, 0.27) * smoothstep(0.012 + len * 0.075, 0.0, b) * smoothstep(0.0, 0.08, len) * exp(-len * 2.0) * (0.45 + 0.75 * cl);
	}

	vec3 haze = mix(vec3(0.2, 0.108, 0.07), vec3(0.62, 0.3, 0.12), halo * 0.85);
	float px = 0.0016;
	for (int i = 0; i < 4; i++) {
		float k = float(i) / 3.0;
		vec2 q = p + vec2(parallax.x * (0.008 + 0.022 * k), 0.0);
		vec3 a = row(q, mix(0.05, 0.13, k), 3.0 + float(i) * 11.0, mix(0.27, 0.19, k), mix(0.55, 0.43, k), px);
		vec3 b = row(q + vec2(0.027, 0.0), mix(0.066, 0.17, k), 41.0 + float(i) * 7.0, mix(0.25, 0.18, k), mix(0.49, 0.34, k), px);
		// pusat dibuka supaya monas berdiri bebas
		float gap = smoothstep(0.05, 0.2, abs(p.x - mx) - 0.02 * k);
		a.x *= mix(1.0, gap, k);
		b.x *= mix(1.0, gap, k);
		vec3 dark = mix(vec3(0.1, 0.085, 0.09), vec3(0.036, 0.04, 0.054), k);
		float fog = mix(0.72, 0.16, k) * smoothstep(0.62, 0.17, p.y) + mix(0.3, 0.0, k);
		vec3 wc = mix(vec3(1.0, 0.68, 0.32), vec3(0.42, 0.72, 0.68), step(0.8, h1(floor(q.x * 41.0))));
		float face = p.x < mx ? a.z * 0.2 + 0.8 : 1.12 - a.z * 0.2;
		vec3 bc = mix(dark * face + haze * halo * 0.3, haze, clamp(fog, 0.0, 1.0)) + wc * a.y * mix(0.25, 0.75, k);
		vec3 bc2 = mix(dark * 0.82 + haze * halo * 0.2, haze, clamp(fog * 0.86, 0.0, 1.0)) + wc * b.y * mix(0.25, 0.7, k);
		col = mix(col, bc, a.x);
		col = mix(col, bc2, b.x);
		float fn = texture(tex_macro, vec2(p.x * 0.3 + TIME * 0.004 * (1.0 + k), p.y * 1.4 + k)).b;
		col = mix(col, haze, smoothstep(0.36, 0.15, p.y) * fn * 0.42 * (1.0 - 0.5 * k));
	}

	// monas: cawan, tugu beralur, pelataran puncak, lidah api emas
	vec2 q = p - vec2(mx - parallax.x * 0.026, 0.2);
	float ax = abs(q.x);
	float t = clamp((q.y - 0.05) / 0.4, 0.0, 1.0);
	float shaft = smoothstep(px, -px, ax - mix(0.0165, 0.0085, pow(t, 0.7))) * step(0.04, q.y) * step(q.y, 0.45);
	float cup = smoothstep(px, -px, ax - (0.052 + 0.032 * smoothstep(0.008, 0.05, q.y))) * step(0.004, q.y) * step(q.y, 0.052);
	float base = smoothstep(px, -px, ax - 0.03) * step(-0.04, q.y) * step(q.y, 0.01) + smoothstep(px, -px, ax - 0.11) * step(-0.06, q.y) * step(q.y, -0.016);
	float cap = smoothstep(px, -px, ax - 0.021) * step(0.445, q.y) * step(q.y, 0.459);
	float up = exp(-max(q.y - 0.05, 0.0) * 4.2);
	float side = 0.62 + 0.38 * smoothstep(0.016, -0.012, q.x);
	vec3 marble = vec3(0.86, 0.72, 0.55) * (0.2 + 0.78 * up) * side * (0.88 + 0.12 * step(0.004, ax));
	col = mix(col, marble, clamp(shaft + cap, 0.0, 1.0));
	col = mix(col, vec3(0.52, 0.4, 0.28) * (0.35 + 9.0 * max(0.05 - q.y, 0.0)), clamp(cup + base, 0.0, 1.0));
	vec2 fq = vec2(q.x + (texture(tex_macro, vec2(q.y * 2.0 - TIME * 0.05, 0.3)).r - 0.5) * 0.006, q.y - 0.482);
	float fl = length(fq * vec2(1.0 + max(fq.y, 0.0) * 26.0, 0.62));
	col = mix(col, mix(vec3(1.0, 0.6, 0.16), vec3(1.0, 0.93, 0.68), smoothstep(0.017, 0.004, fl)), smoothstep(0.0195, 0.0165, fl));
	col += vec3(1.0, 0.55, 0.18) * (exp(-length(fq) * 26.0) * 0.55 + exp(-length(fq) * 7.0) * 0.17) * (0.94 + 0.06 * sin(TIME * 2.3));

	// barisan pohon taman di tepi kolam
	float tn = texture(tex_macro, vec2(p.x * 0.9, 0.17)).r * 0.6 + texture(tex_macro, vec2(p.x * 3.7, 0.61)).g * 0.4;
	float tl = WATER + 0.012 + 0.052 * tn * smoothstep(0.1, 0.34, abs(p.x - mx) + 0.1);
	col = mix(col, vec3(0.022, 0.028, 0.026) + haze * 0.1 * halo, smoothstep(px * 1.5, -px, p.y - tl));
	// lampu taman
	float lx = p.x * 7.0;
	vec2 lp = vec2((fract(lx) - 0.5) / 7.0, p.y - WATER - 0.014);
	col += vec3(1.0, 0.66, 0.3) * (smoothstep(0.0035, 0.0, length(lp)) + exp(-length(lp) * 75.0) * 0.28);
	return col;
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, 1.0 - UV.y);
	float mx = aspect * 0.69;
	vec3 col;
	if (p.y < WATER) {
		float dy = WATER - p.y;
		float s = 1.0 / (dy + 0.04);
		float r1 = texture(tex_macro, vec2(p.x * 0.5 * s * 0.12, dy * s * 1.3 + TIME * 0.012)).r - 0.5;
		float r2 = texture(tex_macro, vec2(p.x * 1.6 * s * 0.12 + 0.4, dy * s * 4.1 - TIME * 0.02)).g - 0.5;
		vec2 q = vec2(p.x + (r1 * 0.4 + r2 * 0.5) * dy * 0.34, WATER + dy * 1.9 + (r1 + r2) * dy * 0.5);
		col = world(q, mx) * mix(0.74, 0.3, smoothstep(0.0, WATER, dy)) + vec3(0.004, 0.008, 0.013);
		col += vec3(0.5, 0.28, 0.12) * smoothstep(0.2, 0.34, r2) * exp(-abs(p.x - mx) * 3.4) * 0.12;
	} else {
		col = world(p, mx);
	}
	// bara melayang
	for (int i = 0; i < 2; i++) {
		float k = 5.0 + 4.0 * float(i);
		vec2 g = p * k + vec2(TIME * 0.12, -TIME * (0.16 + 0.07 * float(i)));
		vec2 c = floor(g);
		float h = h2(c + 17.0 * float(i));
		vec2 o = fract(g) - 0.5 - 0.32 * vec2(sin(TIME * 0.7 + h * 40.0), cos(TIME * 0.5 + h * 23.0));
		col += vec3(1.0, 0.5, 0.16) * smoothstep(0.022, 0.0, length(o)) * step(0.72, h) * (0.5 + 0.5 * sin(TIME * 2.0 + h * 60.0));
	}
	// sisi kiri diteduhkan untuk teks menu
	col *= mix(0.4, 1.0, smoothstep(0.02, 0.52, UV.x)) * (1.0 - 0.34 * pow(length((UV - 0.5) * vec2(1.1, 1.0)), 2.0) * 1.6);
	col = 1.0 - exp(-col * 1.55);
	col += (h2(FRAGCOORD.xy) - 0.5) * 0.012;
	COLOR = vec4(col, 1.0);
}
