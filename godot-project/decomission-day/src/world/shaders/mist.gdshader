shader_type fog;

// kabut rendah yang menipis ke atas dan bergerak pelan

uniform sampler3D noise : repeat_enable, filter_linear;
uniform float density = 0.002;
uniform float falloff = 22.0;
uniform vec3 mist_col : source_color = vec3(0.7, 0.75, 0.85);

void fog() {
	float h = exp(-max(WORLD_POSITION.y + 2.0, 0.0) / falloff);
	float n = texture(noise, WORLD_POSITION * vec3(0.0052, 0.009, 0.0052) + vec3(TIME * 0.012, -TIME * 0.004, TIME * 0.008)).r;
	DENSITY = density * h * mix(0.25, 1.9, smoothstep(0.3, 0.75, n));
	ALBEDO = mist_col;
}
