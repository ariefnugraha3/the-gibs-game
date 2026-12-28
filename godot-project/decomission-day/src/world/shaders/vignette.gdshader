shader_type canvas_item;

uniform float strength = 0.42;

void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(1.12, 1.0);
	COLOR = vec4(0.008, 0.01, 0.016, smoothstep(0.34, 0.86, length(d)) * strength);
}
