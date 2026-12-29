shader_type spatial;
#ifdef LOW_SPEC
render_mode diffuse_lambert, specular_disabled;
#else
render_mode diffuse_burley, specular_schlick_ggx;
#endif

// petak lahan dan atap kecil dari udara: warna petak dengan alur tanam, genangan, dan
// noda berskala dunia; benih acak per instans

uniform vec3 tint : source_color = vec3(0.4);
uniform float rows = 0.0;
uniform float flood = 0.0;
uniform sampler2D tex_macro : filter_linear_mipmap, repeat_enable;

varying vec3 lp;
varying float up;
varying flat float seed;

void vertex() {
	vec3 dims = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * dims;
	up = NORMAL.y;
	seed = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 p = lp.xz + seed * 91.0;
	vec3 a = texture(tex_macro, p * 0.011).rgb;
	vec3 b = texture(tex_macro, p * 0.06).rgb;
	float dir = step(0.5, fract(seed * 7.3));
	float q = mix(lp.x, lp.z, dir);
	float line = 0.5 + 0.5 * cos(q * 0.95);
	vec3 c = tint * (0.62 + 0.3 * seed) * (0.6 + a.r * 0.5 + b.g * 0.35);
	float grow = smoothstep(0.25, 0.75, line * 0.6 + b.r * 0.55);
	c = mix(c, c * mix(0.42, 1.18, grow), rows);
	float wet = flood * (1.0 - smoothstep(0.4, 0.62, line * 0.35 + b.g * 0.6));
	vec3 pond = mix(vec3(0.035, 0.055, 0.06), vec3(0.09, 0.12, 0.115), a.g);
	ALBEDO = mix(c, pond, wet) * mix(0.5, 1.0, clamp(up, 0.0, 1.0));
	ROUGHNESS = mix(0.86, 0.14, wet);
	SPECULAR = 0.4;
}
