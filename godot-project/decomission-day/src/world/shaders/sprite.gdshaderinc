// partikel MultiMesh: custom = (frame atlas 0..7, 1 = searah gerak, rasio panjang / pijar, umur 0..1)
// basis.y memuat arah gerak dunia, basis.x.x memuat ukuran, basis.x.y memuat rotasi

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float energy = 1.0;

varying vec2 lq;
varying float age;
varying float extra;
varying flat float kind;

void vertex() {
	float size = MODEL_MATRIX[0].x;
	float rot = MODEL_MATRIX[0].y;
	vec3 dir = MODEL_MATRIX[1].xyz;
	vec3 center = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec2 q = VERTEX.xy;
	if (INSTANCE_CUSTOM.y > 0.5) {
		vec2 a = normalize((VIEW_MATRIX * vec4(dir, 0.0)).xy + vec2(0.0001));
		q = a * q.y * INSTANCE_CUSTOM.z + vec2(-a.y, a.x) * q.x;
	} else {
		float s = sin(rot);
		float c = cos(rot);
		q = vec2(q.x * c - q.y * s, q.x * s + q.y * c);
	}
	lq = q * 2.0;
	age = INSTANCE_CUSTOM.w;
	extra = INSTANCE_CUSTOM.z;
	// ditarik ke arah kamera agar tidak terpotong lantai, ukuran layar tetap
	float dist = max(length(center), 0.001);
	float pull = min(size * 0.6, dist * 0.4);
	center *= (dist - pull) / dist;
	VERTEX = center + vec3(q * size * (dist - pull) / dist, 0.0);
	float f = floor(INSTANCE_CUSTOM.x + 0.5);
	kind = f;
	UV = (UV + vec2(mod(f, 4.0), floor(f * 0.25))) * vec2(0.25, 0.5);
}
