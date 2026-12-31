// tajuk pohon tropis: gumpalan daun berkelopak, satu geometri murah yang bisa
// menggantikan kerucut/bola di kotak ukuran yang sama. normalnya digembungkan
// keluar supaya cahaya jatuh lembut di atas facet yang tetap tegas.
const cache = new Map();
const wave = (x, y, z, s) => Math.sin(x * 3.1 + s) * Math.sin(y * 2.7 + s * 1.7) + Math.sin(z * 3.4 + s * 2.3) * Math.cos(x * 2.2 - s) * 0.8
    + 0.45 * Math.sin((x + z) * 6.1 + s * 3.1) * Math.sin(y * 5.3 - s);

const TUFTS = 22;

function lump(seed, detail) {
    const g = new THREE.IcosahedronGeometry(1, detail), p = g.attributes && g.attributes.position;
    if (!p || !g.attributes.normal || !g.setAttribute) return g;
    const pos = [], nor = [], uv = [], P = p.array, ix = g.index;
    const put = (x, y, z, nx, ny, nz) => {
        const l = Math.hypot(nx, ny, nz) || 1;
        pos.push(x, y, z); nor.push(nx / l, ny / l, nz / l); uv.push(0.5, 0.5);
    };
    const n = ix ? ix.count : p.count, V = [];
    for (let k = 0; k < n; k++) {
        const i = (ix ? ix.getX(k) : k) * 3, l = Math.hypot(P[i], P[i + 1], P[i + 2]) || 1, x = P[i] / l, y = P[i + 1] / l, z = P[i + 2] / l;
        // bawah tajuk rata, tepinya bergelombang
        const r = (0.84 + 0.085 * wave(x, y, z, seed)) * (y < -0.25 ? 1 - (-0.25 - y) * 0.42 : 1);
        V.push([x * r, y * r, z * r]);
    }
    for (let i = 0; i < V.length; i += 3) {
        const [a, b, c] = [V[i], V[i + 1], V[i + 2]];
        const u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], w = [c[0] - a[0], c[1] - a[1], c[2] - a[2]];
        const f = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]], l = Math.hypot(f[0], f[1], f[2]) || 1;
        for (const q of [a, b, c]) put(q[0], q[1], q[2], f[0] / l * 0.22 + q[0], f[1] / l * 0.22 + q[1] + 0.2, f[2] / l * 0.22 + q[2]);
    }
    // rumpun daun: belah ketupat yang mencuat supaya tepi tajuk tidak bulat licin
    for (let k = 0; k < TUFTS; k++) {
        const y = 0.92 - 1.5 * (k + 0.5) / TUFTS, a = k * 2.39996 + seed, q = Math.sqrt(1 - y * y), x = Math.cos(a) * q, z = Math.sin(a) * q;
        const j = Math.sin(k * 5.1 + seed * 3) * 0.5 + 0.5, r0 = 0.66, r1 = 0.96 + 0.12 * j, rm = 0.86, w = 0.2 + 0.08 * j;
        const tx = -Math.sin(a), tz = Math.cos(a), dip = -0.08 - 0.1 * j;
        const A = [x * r0, y * r0, z * r0], B = [x * rm + tx * w, y * rm + 0.05, z * rm + tz * w], C = [x * r1, y * r1 + dip, z * r1], D = [x * rm - tx * w, y * rm + 0.05, z * rm - tz * w];
        for (const t of [[A, B, C], [A, C, D], [A, C, B], [A, D, C]]) for (const v of t) put(v[0], v[1], v[2], x, y + 0.35, z);
    }
    const o = new THREE.BufferGeometry();
    o.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    o.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
    o.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    return o;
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
