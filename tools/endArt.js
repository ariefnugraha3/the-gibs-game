// Pembuat gambar layar akhir (assets/images/hud/{blood,crack,chain}.webp). Bukan bagian game.
// Tempel seluruh berkas ini di konsol browser lalu jalankan ART.save().
// Darah = tetesan yang menyatu (bidang tebal) diberi cahaya; retak = pecahan kaca
// menyebar dari satu titik benturan; rantai = mata rantai baja yang bisa diulang.
const ART = {};
ART.rng = s => () => { s = (s + 0x6d2b79f5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
ART.noise = seed => {
    const h = (x, y) => { let n = Math.imul(x, 374761393) ^ Math.imul(y, 668265263) ^ Math.imul(seed, 974711); n = Math.imul(n ^ (n >>> 13), 1274126177); return ((n ^ (n >>> 16)) >>> 0) / 4294967296; };
    const v = (x, y) => { const i = Math.floor(x), j = Math.floor(y); let a = x - i, b = y - j; a = a * a * (3 - 2 * a); b = b * b * (3 - 2 * b); return (h(i, j) * (1 - a) + h(i + 1, j) * a) * (1 - b) + (h(i, j + 1) * (1 - a) + h(i + 1, j + 1) * a) * b; };
    return (x, y, o = 4) => { let s = 0, a = 0.5, t = 0; for (let k = 0; k < o; k++) { s += a * v(x + k * 17.3, y - k * 9.1); t += a; a *= 0.55; x *= 2; y *= 2; } return s / t; };
};
const step01 = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const canvas = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; };

ART.blood = () => {
    const W = 1600, H = 900, R = ART.rng(41), f = new Float32Array(W * H), N = ART.noise(5);
    const drop = (x, y, r, sx = 1, sy = 1, ang = 0) => {
        const c = Math.cos(ang), s = Math.sin(ang), e = r * Math.max(sx, sy);
        for (let j = Math.max(0, y - e | 0); j <= Math.min(H - 1, y + e + 1); j++) for (let i = Math.max(0, x - e | 0); i <= Math.min(W - 1, x + e + 1); i++) {
            const dx = i - x, dy = j - y, u = (dx * c + dy * s) / sx, v = (-dx * s + dy * c) / sy, q = 1 - (u * u + v * v) / (r * r);
            if (q > 0) f[j * W + i] += q * q;
        }
    };
    const inside = (x, y, m) => Math.hypot((x - 800) / 640, (y - 470) / 330) < m;
    const run = (x, y, r, len) => { let w = 0; for (let k = 0; k < len; k += 2) { w += (R() - 0.5) * 0.5; w *= 0.96; x += w * 0.5; drop(x, y + k, r * (1 - 0.35 * k / len) * (0.9 + 0.2 * N(k * 0.05, x)), 1, 1.2); } drop(x, y + len, r * 1.35, 1, 1.45); };
    // tiap percikan: genangan inti, sinar tetes memanjang, kabut halus, aliran turun
    for (const [cx, cy, size, a0, a1, rays] of [[-40, 730, 1.3, -1.35, 0.4, 50], [1645, 110, 1.15, 1.9, 3.5, 44], [250, -30, 0.6, 0.2, 1.7, 22], [1530, 925, 0.8, 3.2, 4.5, 26]]) {
        for (let i = 0; i < 26; i++) { const a = a0 + (a1 - a0) * R(), d = 120 * size * Math.pow(R(), 1.2); drop(cx + Math.cos(a) * d, cy + Math.sin(a) * d, (16 + 40 * R() * R()) * size, 1 + R() * 0.7, 1, a); }
        for (let i = 0; i < rays; i++) {
            const a = a0 + (a1 - a0) * R(), far = (190 + 420 * R() * R()) * size; let d = 80 * size;
            while (d < far) { const x = cx + Math.cos(a) * d, y = cy + Math.sin(a) * d, r = (4 + 17 * R() * R()) * size * (1.15 - 0.7 * d / far); if (!inside(x, y, r > 5 ? 0.98 : 0.74)) drop(x, y, r * 1.35, 1.2 + 2.4 * R() * R(), 1, a); d += r * 2 + 6 + 46 * R(); }
        }
        for (let i = 0; i < 520 * size; i++) { const a = a0 - 0.3 + (a1 - a0 + 0.6) * R(), d = (70 + 620 * Math.pow(R(), 1.5)) * size, x = cx + Math.cos(a) * d, y = cy + Math.sin(a) * d; if (!inside(x, y, 0.7)) drop(x, y, 1.8 + 3.6 * R() * R() * R() + 0.6, 1 + R(), 1, a); }
        for (let i = 0; i < 7 * size; i++) { const a = a0 + (a1 - a0) * R(), d = 150 * size * R(), x = Math.max(12, Math.min(W - 12, cx + Math.cos(a) * d)); run(x, cy + Math.sin(a) * d + 6, (6 + 5 * R()) * size, 70 + 260 * R()); }
    }
    const c = canvas(W, H), g = c.getContext('2d'), im = g.createImageData(W, H), th = 0.3;
    const t = new Float32Array(W * H); for (let i = 0; i < t.length; i++) t[i] = f[i] > th ? 0.62 * Math.log(1 + Math.sqrt(f[i] - th) * 3.2) : 0;
    for (let y = 1; y < H - 1; y++) for (let x = 1; x < W - 1; x++) {
        const i = y * W + x, cov = step01(th - 0.05, th + 0.09, f[i]); if (cov <= 0) continue;
        const nx = (t[i - 1] - t[i + 1]) * 3.4 + (N(x * 0.09, y * 0.09, 2) - 0.5) * 0.22, ny = (t[i - W] - t[i + W]) * 3.4 + (N(x * 0.09 + 40, y * 0.09, 2) - 0.5) * 0.22, l = 1 / Math.hypot(nx, ny, 1), ax = nx * l, ay = ny * l, az = l;
        const thick = step01(0.1, 1.3, t[i]), rim = 1 - step01(0.05, 0.42, t[i]);
        const key = Math.pow(Math.max(0, ax * -0.42 + ay * -0.62 + az * 0.66), 46), win = Math.pow(Math.max(0, ax * 0.55 + ay * 0.5 + az * 0.67), 9), dif = 0.55 + 0.45 * Math.max(0, ax * -0.4 + ay * -0.6 + az * 0.7);
        const clot = 0.75 + 0.5 * N(x * 0.03, y * 0.03);
        let r = (172 - 112 * thick - 50 * rim) * dif * clot + 78 * win, gr = (12 - 9 * thick) * dif + 6 * win, b = (14 - 9 * thick) * dif + 7 * win;
        const s = key * 235 * (0.35 + thick); r += s; gr += s * 0.93; b += s * 0.9;
        const o = i * 4; im.data[o] = Math.min(255, r); im.data[o + 1] = Math.min(255, gr); im.data[o + 2] = Math.min(255, b); im.data[o + 3] = 255 * cov * Math.min(1, 0.74 + 0.24 * thick + 0.14 * rim);
    }
    g.putImageData(im, 0, 0); return [c, 0.78];
};

ART.crack = () => {
    const W = 1600, H = 900, K = 0.8, R = ART.rng(77), c = canvas(W * K, H * K), g = c.getContext('2d'), I = [1150, 372], TAU = Math.PI * 2;
    g.scale(K, K); g.lineCap = 'round'; g.lineJoin = 'round';
    const n = 17, rays = [], rings = [26, 58, 104, 172, 268, 400, 575];
    for (let i = 0; i < n; i++) {
        const a = (i + (R() - 0.5) * 0.72) / n * TAU, pts = [[I[0], I[1], 0]]; let d = 0, b = a;
        while (d < 1500) { d += 9 + 34 * R() * Math.min(1, 0.25 + d / 300); b += (R() - 0.5) * 0.045; const o = (R() - 0.5) * Math.min(5, d * 0.03); pts.push([I[0] + Math.cos(b) * d - Math.sin(b) * o, I[1] + Math.sin(b) * d + Math.cos(b) * o, d]); }
        pts.len = i % 3 ? 330 + 560 * R() : 1500; rays.push(pts);
    }
    const at = (p, d) => { for (let i = 1; i < p.length; i++) if (p[i][2] >= d) { const k = (d - p[i - 1][2]) / (p[i][2] - p[i - 1][2]); return [p[i - 1][0] + (p[i][0] - p[i - 1][0]) * k, p[i - 1][1] + (p[i][1] - p[i - 1][1]) * k]; } return p[p.length - 1]; };
    // pecahan: tiap keping memantulkan cahaya sedikit berbeda
    for (let i = 0; i < n; i++) for (let k = -1; k < rings.length; k++) {
        const A = rays[i], B = rays[(i + 1) % n], r0 = k < 0 ? 0 : rings[k], r1 = k + 1 < rings.length ? rings[k + 1] : 1500, p = [at(A, r0), at(A, (r0 + r1) / 2), at(A, r1), at(B, r1), at(B, (r0 + r1) / 2), at(B, r0)];
        // alfa rata per keping: tampak seperti faset, dan berkasnya jauh lebih kecil
        if (k > 4) continue;
        const s = R(), w = (s > 0.7 ? 0.13 : s < 0.34 ? 0.22 : 0.045) * [1.7, 1.5, 1.2, 1, 0.7, 0.4][k + 1];
        g.fillStyle = `rgba(${s < 0.34 ? '6,9,12' : '214,228,232'},${Math.round(w * (0.6 + R() * 0.6) * 50) / 50})`; g.beginPath(); p.forEach((q, j) => g[j ? 'lineTo' : 'moveTo'](q[0], q[1])); g.closePath(); g.fill();
    }
    // satu retakan = bayangan, dinding pecahan, dan kilau putih yang terputus-putus
    const line = (pts, w0, w1, al) => {
        const m = pts.length - 1, ph = R() * 9;
        for (const [ox, oy, k, col, a] of [[1.6, 2, 1.7, '4,7,9', 0.5], [0.5, 0.6, 1.2, '120,140,148', 0.5], [0, 0, 0.62, '244,250,252', 1]]) for (let i = 0; i < m; i++) {
            const w = w0 + (w1 - w0) * i / m, fl = k < 1 ? 0.28 + 0.72 * Math.pow(Math.abs(Math.sin(ph + i * 1.7)), 1.5) : 1;
            g.strokeStyle = `rgba(${col},${a * al * fl * (1 - 0.45 * i / m)})`; g.lineWidth = Math.max(0.5, w * k); g.beginPath(); g.moveTo(pts[i][0] + ox, pts[i][1] + oy); g.lineTo(pts[i + 1][0] + ox, pts[i + 1][1] + oy); g.stroke();
        }
    };
    for (const p of rays) {
        const v = p.filter(q => q[2] <= p.len); line(v, 3, 0.9, 1);
        for (let i = 3; i < v.length - 1; i++) if (R() < 0.09) { let [x, y] = v[i], a = Math.atan2(v[i + 1][1] - y, v[i + 1][0] - x) + (R() < 0.5 ? -1 : 1) * (0.32 + 0.4 * R()); const b = [[x, y]], L = 60 + 300 * R(); for (let d = 0; d < L;) { const s = 10 + 24 * R(); d += s; a += (R() - 0.5) * 0.12; x += Math.cos(a) * s; y += Math.sin(a) * s; b.push([x, y]); } line(b, 1.9, 0.6, 0.8); }
    }
    for (let i = 0; i < n; i++) rings.forEach((r, k) => {
        if (R() > [1, 0.96, 0.86, 0.72, 0.5, 0.34, 0.2][k]) return;
        const j = r * (0.88 + 0.24 * R()), A = at(rays[i], j), B = at(rays[(i + 1) % n], r * (0.88 + 0.24 * R())), p = [A]; for (let s = 1; s < 5; s++) { const q = s / 5, sag = 1 - 0.07 * Math.sin(Math.PI * q), x = A[0] + (B[0] - A[0]) * q, y = A[1] + (B[1] - A[1]) * q; p.push([I[0] + (x - I[0]) / sag * 0.985 + (R() - 0.5) * r * 0.03, I[1] + (y - I[1]) / sag * 0.985 + (R() - 0.5) * r * 0.03]); } p.push(B); line(p, k < 3 ? 2.6 : 1.7, k < 3 ? 2.2 : 1.2, k < 4 ? 0.95 : 0.7);
    });
    // kaca remuk di titik benturan
    for (let i = 0; i < 420; i++) { const a = R() * TAU, d = 52 * Math.pow(R(), 0.8), x = I[0] + Math.cos(a) * d, y = I[1] + Math.sin(a) * d, s = 2 + 8 * R(), q = R(); g.fillStyle = q < 0.3 ? `rgba(6,9,11,${0.25 + 0.4 * R()})` : `rgba(${225 + 30 * R()},${235 + 20 * R()},245,${0.10 + 0.6 * R() * R()})`; g.beginPath(); for (let k = 0; k < 3; k++) { const b = R() * TAU; g[k ? 'lineTo' : 'moveTo'](x + Math.cos(b) * s, y + Math.sin(b) * s * 0.8); } g.fill(); }
    g.fillStyle = 'rgba(3,4,5,0.9)'; g.beginPath(); for (let k = 0; k < 11; k++) { const a = k / 11 * TAU, r = 7 + 7 * R(); g.lineTo(I[0] + Math.cos(a) * r, I[1] + Math.sin(a) * r); } g.fill();
    return [c, 0.8];
};

ART.chain = () => {
    const S = 4, W = 34, P = 74, w = W * S, h = P * S, tube = 3.7, a = 12.5, r0 = 9, N = ART.noise(9), c = canvas(w, h), g = c.getContext('2d'), im = g.createImageData(w, h);
    const seg = (x, y, L) => Math.hypot(x, y - Math.max(-L, Math.min(L, y)));
    const wrap = y => y - P * Math.round(y / P);
    // tinggi permukaan: mata rantai menghadap depan di y=0, yang menyamping di y=P/2
    const at = (px, py) => { const x = px - W / 2, y1 = wrap(py - P / 4), y2 = wrap(py - P * 3 / 4); let z = -99, id = 0; const d1 = Math.abs(seg(x, y1, a) - r0); if (d1 < tube) { z = Math.sqrt(tube * tube - d1 * d1); id = 1; } const L = a + r0, d2 = seg(x, y2, L); if (d2 < tube) { const e = Math.max(0, Math.abs(y2) - a) / r0, q = Math.sqrt(tube * tube - d2 * d2) + r0 * Math.sqrt(Math.max(0, 1 - e * e)) + 0.4; if (q > z) { z = q; id = 2; } } return [z, id, Math.min(tube - d1, 9), tube - d2]; };
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
        let R = 0, G = 0, B = 0, A = 0;
        for (let q = 0; q < 4; q++) {
            const x = (i + (q & 1) * 0.5 + 0.25) / S, y = (j + (q >> 1) * 0.5 + 0.25) / S, [z, id, e1, e2] = at(x, y); if (!id) continue;
            const e = 0.12, zx = at(x + e, y), zy = at(x, y + e), nx = zx[1] === id ? (z - zx[0]) / e : 1.6, ny = zy[1] === id ? (z - zy[0]) / e : 1.6, l = 1 / Math.hypot(nx, ny, 1);
            const yw = Math.min(y, P - y) , m = N(x * 0.32 + 5, yw * 0.32, 4), X = nx * l + (m - 0.5) * 0.25, Y = ny * l + (m - 0.5) * 0.2, Z = l;
            const top = step01(0.05, 0.75, -Y), side = step01(0.25, 0.8, -X), low = step01(0.35, 0.95, Y); let k = 0.035 + 0.13 * Z * Z + 0.62 * top * (1 - step01(0.7, 1, -Y)) + 0.34 * side * (1 - step01(0.8, 1, -X)) + 0.05 * low;
            let ao = 1; if (id === 1) { const y2 = wrap(y - P * 3 / 4); ao *= 1 - 0.62 * Math.exp(-Math.max(0, seg(x - W / 2, y2, a + r0) - tube) / 1.7); }
            const ru = step01(0.50, 0.70, N(x * 0.22 + 31, yw * 0.22, 5) + (id === 1 && ao < 0.8 ? 0.08 : 0)); k *= ao;
            const s = [0.94, 0.96, 0.97], t = [0.62 * m, 0.27 * m, 0.11 * m]; const v = u => 255 * Math.pow(Math.min(1, k * (s[u] * (1 - ru) + t[u] * ru) * 1.02), 1 / 1.7);
            R += v(0); G += v(1); B += v(2); A++;
        }
        if (A) { const o = (j * w + i) * 4; im.data[o] = R / A; im.data[o + 1] = G / A; im.data[o + 2] = B / A; im.data[o + 3] = 255 * A / 4; }
    }
    g.putImageData(im, 0, 0); return [c, 0.86];
};

ART.data = n => { const [c, q] = ART[n](); return c.toDataURL('image/webp', q); };
ART.save = () => { for (const n of ['blood', 'crack', 'chain']) { const l = document.createElement('a'); l.href = ART.data(n); l.download = n + '.webp'; l.click(); } };
