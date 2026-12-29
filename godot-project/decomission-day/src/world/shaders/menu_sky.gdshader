shader_type canvas_item;

// latar menu: gambar jakarta malam 2045 dengan gerak halus pada asap, api, kabut, dan genangan

uniform sampler2D tex_photo : source_color, filter_linear_mipmap, repeat_disable;
// r = genangan, g = asap
uniform sampler2D tex_mask : filter_linear, repeat_disable;
uniform sampler2D tex_macro : filter_linear_mipmap, repeat_enable;
uniform float aspect = 1.777;
uniform vec2 parallax = vec2(0.0);

const float PHOTO_ASPECT = 2.2222;
const float HORIZON = 0.72;
const float MONAS_X = 0.635;
const vec2 FIRE_L = vec2(0.268, 0.480);
const vec2 FIRE_R = vec2(0.840, 0.565);

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float fire(vec2 p, vec2 at, float seed) {
	vec2 d = (p - at) * vec2(PHOTO_ASPECT, 1.0);
	float f = sin(TIME * 7.3 + seed) * 0.5 + sin(TIME * 12.7 + seed * 2.3) * 0.3 + sin(TIME * 3.1 + seed) * 0.4;
	return exp(-dot(d, d) * 190.0) * f;
}

void fragment() {
	// isi layar penuh, monas tetap di kanan pada semua rasio
	float k = aspect / PHOTO_ASPECT;
	vec2 sc = k < 1.0 ? vec2(k, 1.0) : vec2(1.0, 1.0 / k);
	vec2 of = vec2(clamp(MONAS_X - 0.70 * sc.x, 0.0, 1.0 - sc.x), (1.0 - sc.y) * 0.35);
	vec2 p = (of + UV * sc - 0.5) * 0.965 + 0.5;
	p += parallax * vec2(0.012, 0.007) * (1.0 + 1.8 * smoothstep(HORIZON, 1.0, p.y));

	vec2 mask = texture(tex_mask, p).rg;
	float near = clamp((p.y - HORIZON) / (1.0 - HORIZON), 0.0, 1.0);
	vec2 rip = texture(tex_macro, vec2(p.x * 5.0, p.y * 26.0 + TIME * 0.045)).rg
			+ texture(tex_macro, vec2(p.x * 9.0 - TIME * 0.02, p.y * 40.0)).gr - 1.0;
	p += rip * vec2(0.0045, 0.0022) * mask.r * (0.25 + near);
	vec3 c = texture(tex_photo, p).rgb;

	if (mask.g > 0.01) {
		float base = p.x < 0.5 ? 0.45 : 0.54;
		float s = min(mask.g * 1.6, 1.0) * smoothstep(0.0, 0.10, base - p.y);
		vec2 dir = vec2(-0.19, -1.0) * 0.050 * s;
		float a = fract(TIME * 0.045);
		float b = fract(a + 0.5);
		vec3 ca = texture(tex_photo, p - dir * (a - 0.5)).rgb;
		vec3 cb = texture(tex_photo, p - dir * (b - 0.5)).rgb;
		c = mix(c, mix(ca, cb, abs(a * 2.0 - 1.0)), smoothstep(0.0, 0.05, s));
	}

	c *= 1.0 + 0.20 * fire(p, FIRE_L, 0.0) + 0.24 * fire(p, FIRE_R, 4.0);

	// kabut tipis yang bergeser di cakrawala
	float hd = (p.y - HORIZON + 0.03) * 11.0;
	float hz = exp(-(hd * hd));
	float mist = texture(tex_macro, vec2(p.x * 1.3 - TIME * 0.006, p.y * 2.2)).r;
	c += vec3(0.105, 0.062, 0.036) * hz * mist;

	// kolom kiri diredam agar logo dan tombol terbaca
	float left = 1.0 - smoothstep(0.04, 0.60, UV.x);
	c = mix(c, vec3(dot(c, vec3(0.30, 0.59, 0.11))) * vec3(0.80, 0.95, 1.18), left * 0.38);
	c *= 1.0 - 0.52 * left;

	c += (h2(floor(FRAGCOORD.xy) + floor(fract(TIME * 0.37) * 60.0) * 17.0) - 0.5) * 0.030;
	COLOR = vec4(c, 1.0);
}
