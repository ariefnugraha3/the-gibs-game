// bentuk pesawat: badan loft, tambalan yang menempel di kulit badan, dan sayap
// berpenampang airfoil. hidung = +z, satuan = satuan pemanggil.
import { finish, place, quad, tri } from './meshKit.js';

const v3 = (x, y, z) => new THREE.Vector3(x, y, z);
const D = Math.PI / 180;

// secs: [z, jari-jari, geser y] dari ekor ke hidung
export function fuselage(secs, seg = 24) {
    const at = (z) => {
        let i = 1;
        while (i < secs.length - 1 && z > secs[i][0]) i++;
        const a = secs[i - 1], b = secs[i], k = Math.max(0, Math.min(1, (z - a[0]) / (b[0] - a[0])));
        return [a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k];
    };
    // a = sudut derajat, 0 = sisi +x, 90 = atas
    const skin = (z, a, lift = 0) => {
        const [r, o] = at(z), c = Math.cos(a * D), s = Math.sin(a * D);
        return v3(c * (r + lift), o + s * (r + lift), z);
    };
    return {
        at, skin,
        body(g, mat) {
            const t = [];
            for (let i = 0; i < secs.length - 1; i++) for (let k = 0; k < seg; k++) {
                const a0 = 360 * k / seg, a1 = 360 * (k + 1) / seg, z0 = secs[i][0], z1 = secs[i + 1][0];
                const m = (a0 + a1) / 2 * D;
                quad(t, skin(z0, a0), skin(z0, a1), skin(z1, a1), skin(z1, a0), v3(Math.cos(m), Math.sin(m), 0));
            }
            for (const [e, h] of [[secs[0], -1], [secs[secs.length - 1], 1]])
                for (let k = 0; k < seg; k++)
                    tri(t, v3(0, e[2], e[0]), skin(e[0], 360 * k / seg), skin(e[0], 360 * (k + 1) / seg), v3(0, 0, h));
            return place(g, finish(t, 40), mat);
        },
        // bidang yang mengikuti lengkung kulit; slant memiringkan tepinya terhadap tinggi
        patch(g, mat, z0, z1, a0, a1, lift, slant = 0) {
            const t = [], zs = [z0, ...secs.map(s => s[0]).filter(z => z > z0 + 0.05 && z < z1 - 0.05), z1];
            const n = Math.max(1, Math.ceil(Math.abs(a1 - a0) / 15));
            const p = (z, a) => skin(z + slant * Math.sin(a * D), a, lift);
            for (let i = 0; i < zs.length - 1; i++) for (let k = 0; k < n; k++) {
                const b0 = a0 + (a1 - a0) * k / n, b1 = a0 + (a1 - a0) * (k + 1) / n, m = (b0 + b1) / 2 * D;
                quad(t, p(zs[i], b0), p(zs[i], b1), p(zs[i + 1], b1), p(zs[i + 1], b0), v3(Math.cos(m), Math.sin(m), 0));
            }
            return place(g, finish(t, 40), mat);
        },
    };
}

const UP = [[0, 0], [0.03, 0.3], [0.13, 0.72], [0.34, 1], [0.6, 0.76], [0.84, 0.32], [1, 0.05]];

// st: { p: tepi depan, c: panjang ke -z, t: tebal }. side membalik arah punggung sayap
export function wing(st, side = 1, belly = 0.6) {
    const N = st.map((s, i) => {
        const d = st[Math.min(i + 1, st.length - 1)].p.clone().sub(st[Math.max(i - 1, 0)].p);
        return v3(-d.y, d.x, 0).multiplyScalar(side).normalize();
    });
    const ring = st.map((s, i) => [
        ...UP.map(([f, h]) => s.p.clone().addScaledVector(N[i], h * s.t * 0.5).add(v3(0, 0, -f * s.c))),
        ...UP.slice(1, -1).reverse().map(([f, h]) => s.p.clone().addScaledVector(N[i], -h * s.t * 0.5 * belly).add(v3(0, 0, -f * s.c))),
    ]);
    // titik di punggung sayap: k = posisi rentang 0..1, f = posisi tali busur 0..1
    const top = (k, f, lift = 0) => {
        const x = k * (st.length - 1), i = Math.min(st.length - 2, x | 0), w = x - i;
        let j = 1;
        while (j < UP.length - 1 && f > UP[j][0]) j++;
        const h = UP[j - 1][1] + (UP[j][1] - UP[j - 1][1]) * (f - UP[j - 1][0]) / (UP[j][0] - UP[j - 1][0]);
        const q = (s, n) => s.p.clone().addScaledVector(n, h * s.t * 0.5 + lift).add(v3(0, 0, -f * s.c));
        return q(st[i], N[i]).lerp(q(st[i + 1], N[i + 1]), w);
    };
    return {
        top,
        body(g, mat) {
            const t = [], L = ring[0].length;
            const mid = (r) => r.reduce((a, p) => a.add(p), v3(0, 0, 0)).multiplyScalar(1 / L);
            for (let i = 0; i < ring.length - 1; i++) {
                const m = mid(ring[i]).add(mid(ring[i + 1])).multiplyScalar(0.5);
                for (let k = 0; k < L; k++) {
                    const j = (k + 1) % L, a = ring[i][k], b = ring[i][j], c = ring[i + 1][j], d = ring[i + 1][k];
                    const h = a.clone().add(b).add(c).add(d).multiplyScalar(0.25).sub(m);
                    // pelat tipis: arah keluar ditentukan punggung atau perut, bukan jarak ke tengah
                    const n = N[i].clone().multiplyScalar(k < UP.length - 1 ? 1 : -1);
                    if (k > 1 && k < UP.length - 2 || k > UP.length && k < L - 2) h.copy(n); else h.addScaledVector(n, 0.2);
                    quad(t, a, b, c, d, h);
                }
            }
            for (const [r, i, s] of [[ring[0], 0, -1], [ring[ring.length - 1], ring.length - 1, 1]]) {
                const e = st[Math.min(i + 1, st.length - 1)].p.clone().sub(st[Math.max(i - 1, 0)].p).multiplyScalar(s);
                for (let k = 1; k < L - 1; k++) tri(t, r[0], r[k], r[k + 1], e);
            }
            return place(g, finish(t, 38), mat);
        },
        // garis tipis di punggung sayap dari k0 ke k1 pada tali busur f..f+w
        line(g, mat, k0, k1, f, w, lift) {
            const t = [], n = Math.max(1, Math.round((k1 - k0) * (st.length - 1) * 2));
            for (let i = 0; i < n; i++) {
                const a = k0 + (k1 - k0) * i / n, b = k0 + (k1 - k0) * (i + 1) / n;
                quad(t, top(a, f, lift), top(b, f, lift), top(b, f + w, lift), top(a, f + w, lift), N[Math.round(a * (st.length - 1))]);
            }
            return place(g, finish(t, 40), mat);
        },
    };
}
