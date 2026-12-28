shader_type sky;

// langit tidak pernah terlihat langsung dari kamera atas; tugasnya jadi sumber pantulan
// logam dan genangan: awan yang tersapu cahaya kota, cakrawala terang, dan panel lampu

uniform vec3 top : source_color = vec3(0.03, 0.04, 0.08);
uniform vec3 horizon : source_color = vec3(0.3, 0.2, 0.16);
uniform vec3 ground : source_color = vec3(0.04, 0.05, 0.05);
uniform vec3 key_col : source_color = vec3(1.0, 0.86, 0.7);
uniform vec3 rim_col : source_color = vec3(0.54, 0.64, 0.88);
uniform float city = 1.0;
uniform float clouds = 1.0;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float y = EYEDIR.y;
	vec3 c = y > 0.0 ? mix(horizon, top, smoothstep(0.0, 0.5, y)) : mix(horizon * 0.4, ground, smoothstep(0.0, 0.25, -y));
	if (y > 0.02) {
		vec2 p = EYEDIR.xz / (y + 0.25) * 2.6;
		float n = vn(p) * 0.5 + vn(p * 2.1 + 5.0) * 0.28 + vn(p * 4.3 + 9.0) * 0.15 + vn(p * 9.0) * 0.07;
		float cl = smoothstep(0.34, 0.6, n) * clouds;
		// kamera selalu memandang timur laut ke bawah, jadi genangan memantulkan langit di
		// sekitar (0.46, 0.76, -0.46); tepian awan di sana dibuat terang bulan
		float moon = smoothstep(0.55, 1.0, dot(EYEDIR, vec3(0.46, 0.76, -0.46)));
		vec3 lit = mix(horizon * 1.5, key_col * (0.12 + 0.62 * moon), smoothstep(0.1, 0.8, y));
		c = mix(c, lit * (0.35 + 1.2 * n), cl * 0.9);
	}
	float az = atan(EYEDIR.x, EYEDIR.z);
	float k = (y - 0.1) / 0.09;
	float blocks = step(0.35, fract(az * 5.1)) * step(0.3, fract(az * 11.7 + 0.4));
	c += horizon * exp(-k * k) * (0.6 + blocks * 1.6) * city;
	float key = dot(EYEDIR, normalize(vec3(-0.43, 0.72, -0.55)));
	float rim = dot(EYEDIR, normalize(vec3(0.57, 0.40, 0.72)));
	c += key_col * smoothstep(0.86, 0.96, key) * 0.9;
	c += rim_col * smoothstep(0.88, 0.97, rim) * 0.6;
	COLOR = c;
}
