// tajuk pohon tropis: gumpalan daun berkelopak, satu geometri murah yang bisa
// menggantikan kerucut/bola di kotak ukuran yang sama. normalnya digembungkan
// keluar supaya cahaya jatuh lembut di atas facet yang tetap tegas.
const cache = new Map();
const wave = (x, y, z, s) => Math.sin(x * 3.1 + s) * Math.sin(y * 2.7 + s * 1.7) + Math.sin(z * 3.4 + s * 2.3) * Math.cos(x * 2.2 - s) * 0.8
    + 0.45 * Math.sin((x + z) * 6.1 + s * 3.1) * Math.sin(y * 5.3 - s);

function lump(seed, detail) {
    const g = new THREE.IcosahedronGeometry(1, detail), p = g.attributes && g.attributes.position;
    if (!p || !g.attributes.normal) return g;
    const P = p.array, N = g.attributes.normal.array;
    for (let i = 0; i < P.length; i += 3) {
        const l = Math.hypot(P[i], P[i + 1], P[i + 2]) || 1, x = P[i] / l, y = P[i + 1] / l, z = P[i + 2] / l;
        // bawah tajuk rata, tepinya bergelombang
        const r = (0.86 + 0.13 * wave(x, y, z, seed)) * (y < -0.25 ? 1 - (-0.25 - y) * 0.42 : 1);
        P[i] = x * r; P[i + 1] = y * r; P[i + 2] = z * r;
    }
    for (let i = 0; i < P.length; i += 9) {
        const ax = P[i + 3] - P[i], ay = P[i + 4] - P[i + 1], az = P[i + 5] - P[i + 2];
        const bx = P[i + 6] - P[i], by = P[i + 7] - P[i + 1], bz = P[i + 8] - P[i + 2];
        let nx = ay * bz - az * by, ny = az * bx - ax * bz, nz = ax * by - ay * bx;
        const l = Math.hypot(nx, ny, nz) || 1; nx /= l; ny /= l; nz /= l;
        for (let k = i; k < i + 9; k += 3) {
            const x = nx * 0.55 + P[k] * 0.6, y = ny * 0.55 + P[k + 1] * 0.6 + 0.18, z = nz * 0.55 + P[k + 2] * 0.6, q = Math.hypot(x, y, z) || 1;
            N[k] = x / q; N[k + 1] = y / q; N[k + 2] = z / q;
        }
    }
    return g;
}

// tajuk setinggi h dan selebar 2r, berpusat di titik nol seperti ConeGeometry(r, h)
export function crownGeometry(r = 1, h = 1, seed = 0, detail = 1) {
    const s = Math.abs(Math.round(seed)) % 5, key = s + ':' + detail;
    if (!cache.has(key)) cache.set(key, lump(s * 1.9 + 0.7, detail));
    const g = cache.get(key).clone();
    if (g.scale) g.scale(r, h * 0.5, r);
    // skala tak seragam memiringkan normal; cukup dinormalkan ulang
    if (g.normalizeNormals) g.normalizeNormals();
    return g;
}

// daun lebar melengkung keluar dari pangkal; dipakai tanaman pot & semak
export function frondGeometry(count = 9, len = 1, wide = 0.26, rise = 0.9, seed = 0) {
    const pos = [], idx = [], uv = [], T = 4;
    for (let k = 0; k < count; k++) {
        const a = k * 2.39996 + seed, j = Math.sin(k * 7.3 + seed) * 0.5 + 0.5, L = len * (0.72 + 0.28 * j), up = rise * (1.1 - 0.75 * (k / count));
        const cx = Math.cos(a), cz = Math.sin(a), base = pos.length / 3;
        for (let t = 0; t <= T; t++) {
            const u = t / T, out = L * u, y = up * Math.sin(u * 2.2) * 0.9 - 0.22 * L * u * u * u, w = wide * Math.sin(Math.PI * Math.min(0.96, 0.12 + u * 0.86));
            for (const [q, lift] of [[-1, 0.3], [0, 0], [1, 0.3]]) {
                pos.push(cx * out - cz * w * q, y + w * lift, cz * out + cx * w * q);
                uv.push((q + 1) / 2, u);
            }
        }
        for (let t = 0; t < T; t++) for (const c of [0, 1]) {
            const i = base + t * 3 + c;
            idx.push(i, i + 1, i + 3, i + 1, i + 4, i + 3, i, i + 3, i + 1, i + 1, i + 3, i + 4);
        }
    }
    const g = new THREE.BufferGeometry(), n = [];
    for (let i = 0; i < pos.length; i += 3) { const l = Math.hypot(pos[i] * 0.5, 0.8, pos[i + 2] * 0.5); n.push(pos[i] * 0.5 / l, 0.8 / l, pos[i + 2] * 0.5 / l); }
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(n, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.setIndex(idx);
    return g;
}
