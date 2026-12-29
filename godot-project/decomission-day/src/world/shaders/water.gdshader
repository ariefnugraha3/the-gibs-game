shader_type spatial;
#ifdef LOW_SPEC
render_mode diffuse_lambert, specular_disabled;
#else
render_mode diffuse_lambert, specular_schlick_ggx;
#endif

uniform sampler2D tex_macro : filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.03, 0.12, 0.18);
uniform vec3 shallow : source_color = vec3(0.1, 0.32, 0.4);
uniform float scale = 0.02;
uniform float foam = 0.35;
uniform vec2 scroll = vec2(0.0);

#ifdef SLIDE
instance uniform vec2 slide_off = vec2(0.0);
#endif

varying vec3 wpos;
#ifdef SLIDE
varying flat vec3 ln;
#endif

void vertex() {
#ifdef SLIDE
	vec3 dims = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	wpos = VERTEX * dims;
	ln = normalize(NORMAL);
#else
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
}

void fragment() {
#ifdef SLIDE
	vec2 wp = abs(ln.y) > 0.6 ? wpos.xz : wpos.xy;
	vec2 p = (wp + scroll + slide_off) * scale;
#else
	vec2 p = (wpos.xz + scroll) * scale;
#endif
	vec2 n1 = texture(tex_normal, p + vec2(TIME * 0.011, TIME * 0.017)).xy * 2.0 - 1.0;
	vec2 n2 = texture(tex_normal, p * 2.3 - vec2(TIME * 0.019, TIME * 0.013)).xy * 2.0 - 1.0;
	vec2 n = n1 + n2;
	float m = texture(tex_macro, p * 0.21 + n * 0.012).r;
	float c = texture(tex_macro, p * 0.9 + n * 0.05 + vec2(TIME * 0.006)).b;
	vec3 col = mix(deep, shallow, smoothstep(0.3, 0.75, m));
	float fn = texture(tex_macro, p * 6.1 + n * 0.09).r;
	float fk = smoothstep(0.58, 0.9, c * 0.62 + fn * 0.5) * smoothstep(0.02, 0.34, abs(n.x + n.y));
	col += vec3(0.42, 0.52, 0.54) * fk * foam;
	ALBEDO = col;
	ROUGHNESS = 0.22;
	SPECULAR = 0.55;
#ifdef SLIDE
	vec3 bx = normalize(MODEL_MATRIX[0].xyz);
	vec3 by = normalize(MODEL_MATRIX[1].xyz);
	vec3 bz = normalize(MODEL_MATRIX[2].xyz);
	vec3 wn_pert = abs(ln.y) > 0.6 ? (bx * (n.x * 0.35) + by + bz * (n.y * 0.35)) : (bx * (n.x * 0.35) + by * (n.y * 0.35) + bz);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn_pert), 0.0)).xyz);
#else
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x * 0.35, 1.0, n.y * 0.35)), 0.0)).xyz);
#endif
}
