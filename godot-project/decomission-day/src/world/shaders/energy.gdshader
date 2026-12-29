shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// sinar & perisai energi. mode 0 = sinar listrik memanjang z, 1 = perisai heksagon

uniform vec4 col : source_color = vec4(0.33, 0.72, 1.0, 1.0);
uniform float energy = 2.0;
uniform float mode = 0.0;
uniform vec3 half_size = vec3(6.0, 1.5, 260.0);

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

float h1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float vn(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(h1(i), h1(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	float a;
	if (mode < 0.5) {
		float t = TIME * 26.0;
		float u = lp.x / half_size.x;
		float arc = 0.0;
		for (int k = 0; k < 3; k++) {
			float s = float(k) * 19.7;
			float path = (vn(lp.z * 0.11 + t * (0.6 + float(k) * 0.23) + s) - 0.5) * 1.3 + (vn(lp.z * 0.43 - t + s) - 0.5) * 0.4;
			arc += 0.035 / (abs(u - path) + 0.03);
		}
		float core = 0.16 / (abs(u) + 0.09);
		float edge = 1.0 - smoothstep(0.55, 1.0, abs(u));
		float head = 1.0 - smoothstep(half_size.z * 0.86, half_size.z, abs(lp.z));
		a = (arc * 0.55 + core * 0.7) * edge * head;
	} else {
		vec2 p = lp.zy * 0.34;
		vec2 r = vec2(1.0, 1.732);
		vec2 g1 = mod(p, r) - r * 0.5;
		vec2 g2 = mod(p - r * 0.5, r) - r * 0.5;
		vec2 g = dot(g1, g1) < dot(g2, g2) ? g1 : g2;
		vec2 id = p - g;
		vec2 q = abs(g);
		float hx = max(dot(q, vec2(0.5, 0.866)), q.x);
		float cell = smoothstep(0.4, 0.49, hx);
		float pulse = 0.5 + 0.5 * sin(TIME * 3.0 + h1(id.x * 3.1 + id.y * 7.7) * 6.28);
		vec2 e = abs(lp.zy) / half_size.zy;
		float rim = smoothstep(0.7, 1.0, max(e.x, e.y));
		a = cell * 0.5 + pulse * 0.14 + rim * 0.5 + 0.05;
	}
	ALBEDO = col.rgb * energy;
	ALPHA = clamp(a, 0.0, 1.0) * col.a;
}
