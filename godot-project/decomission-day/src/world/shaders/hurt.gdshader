shader_type canvas_item;

// kilat luka: merah di tepi layar, pusat tetap terbaca. alpha dari ColorRect.color

void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(1.12, 1.0);
	COLOR.a *= 0.14 + 1.25 * smoothstep(0.22, 0.74, length(d));
}
