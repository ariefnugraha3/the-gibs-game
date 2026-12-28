// dipakai wall.gdshader (padat) dan wall_ghost.gdshader (sel yang menutupi kamera)

uniform sampler2D tex_wall : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tex_fade : filter_nearest, repeat_disable;
uniform vec3 accent : source_color = vec3(0.18, 0.72, 0.65);
uniform float accent_energy = 0.9;
uniform vec3 top_color : source_color = vec3(0.25, 0.255, 0.27);
uniform vec3 trim_color : source_color = vec3(0.62, 0.6, 0.55);

varying vec2 cell_uv;
varying flat vec2 kind; // x: 1 = sisi atas, y: bendera tepi terbuka
varying flat vec2 cell_id;
varying float height_k;

float cell_fade(ivec2 c) {
	return texelFetch(tex_fade, c, 0).r;
}

float wh(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// plenum di puncak dinding: rak kabel dan pipa mengikuti arah dinding, unit kipas dan
// palka di persimpangan. tilt = kemiringan normal (x,z)
void plenum(int f, inout vec3 col, inout float rough_out, out vec2 tilt) {
	tilt = vec2(0.0);
	bool ox = (f & 3) == 3;
	bool oz = (f & 12) == 12;
	float h = wh(cell_id);
	vec2 q = cell_uv;
	col *= 0.86 + 0.14 * step(0.5, fract(q.x * 2.0)) * step(0.5, fract(q.y * 2.0)) + (h - 0.5) * 0.12;
	if (ox != oz) {
		float a = ox ? q.x : q.y;
		float l = ox ? q.y : q.x;
		vec2 across = ox ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
		float d = a - 0.42;
		if (abs(d) < 0.15) {
			// seberkas kabel beda warna di palung, diikat klem tiap setengah sel
			float ci = floor((d + 0.15) / 0.05);
			float cd = fract((d + 0.15) / 0.05) - 0.5;
			float hc = wh(vec2(ci, 3.0 + (ox ? cell_id.x : cell_id.y) * 0.0));
			vec3 cc = mix(vec3(0.02, 0.022, 0.026), vec3(0.075, 0.08, 0.088), hc);
			cc = mix(cc, vec3(0.17, 0.075, 0.025), step(0.8, hc));
			col = cc * (1.0 - 1.7 * cd * cd);
			tilt = across * cd * 1.5;
			rough_out = 0.5;
			float clampx = step(abs(fract(l * 2.0 + 0.25) - 0.5), 0.05);
			col = mix(col, vec3(0.15, 0.155, 0.16), clampx);
			tilt *= 1.0 - clampx;
		}
		float p = (a - 0.71) / 0.055;
		if (abs(p) < 1.0) {
			float band = step(0.93, fract(l + h * 0.4));
			col = mix(vec3(0.24, 0.225, 0.2), vec3(0.32, 0.14, 0.05), step(0.62, wh(vec2(ox ? cell_id.x : cell_id.y, 9.0)))) * (1.0 - band * 0.5);
			rough_out = 0.4;
			tilt = across * p * 1.1;
		} else if (abs(p) < 1.5) {
			col *= 0.45;
		}
	} else if (h > 0.55 && f == 0) {
		vec2 c = q - 0.5;
		float r = length(c);
		if (max(abs(c.x), abs(c.y)) < 0.4) {
			col = vec3(0.13, 0.135, 0.14);
			tilt = -c * step(0.36, max(abs(c.x), abs(c.y))) * 2.0;
			if (r < 0.32) {
				float an = atan(c.y, c.x) + r * 2.6;
				col = mix(vec3(0.012), vec3(0.1, 0.105, 0.11), smoothstep(-0.1, 0.35, sin(an * 6.0)));
				if (r < 0.07 || r > 0.29) { col = vec3(0.17, 0.175, 0.18); }
			}
		} else if (max(abs(c.x), abs(c.y)) < 0.45) {
			col *= 0.4;
		}
	} else if (h < 0.3) {
		vec2 c = abs(q - 0.5);
		float m = max(c.x, c.y);
		col *= m < 0.28 ? 1.25 : (m < 0.31 ? 0.4 : 1.0);
	}
}

void surface(out vec3 col, out float glow, out float rough_out, out vec2 tilt) {
	tilt = vec2(0.0);
	if (kind.x > 0.5) {
		int f = int(kind.y + 0.5);
		float e = 10.0;
		if ((f & 1) != 0) { e = min(e, cell_uv.x); }
		if ((f & 2) != 0) { e = min(e, 1.0 - cell_uv.x); }
		if ((f & 4) != 0) { e = min(e, cell_uv.y); }
		if ((f & 8) != 0) { e = min(e, 1.0 - cell_uv.y); }
		float w = max(fwidth(cell_uv.x) + fwidth(cell_uv.y), 0.004) * 0.7;
		float t = 1.0 - smoothstep(0.085 - w, 0.085 + w, e);
		float lip = (1.0 - smoothstep(0.13 - w, 0.13 + w, e)) * (1.0 - t);
		vec3 deck = top_color * 0.62;
		rough_out = 0.82;
		vec2 tl;
		plenum(f, deck, rough_out, tl);
		tilt = tl * (1.0 - t);
		col = mix(deck, trim_color, t) * (1.0 - lip * 0.6);
		rough_out = mix(rough_out, 0.6, t);
		glow = 0.0;
	} else {
		vec4 t = texture(tex_wall, cell_uv);
		glow = t.a;
		col = mix(t.rgb, accent, t.a);
		col *= mix(0.42, 1.0, smoothstep(0.0, 0.34, height_k));
		col *= 0.88 + 0.24 * wh(cell_id + floor(cell_uv.x * 8.0));
		rough_out = 0.58;
	}
}
