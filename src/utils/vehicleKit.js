// perkakas kendaraan bersama: bodi berlekuk roda, kabin kaca berpilar, badan
// bersudut bulat, ban + pelek, dan penggabung potongan per bahan.
// ukuran meter, depan = +X, dasar ban di y=0.
import { finish, lathe } from './meshKit.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z);
const c01 = (v) => (v < 0 ? 0 : v > 1 ? 1 : v);
const lerp = (a, b, k) => a + (b - a) * k;
export function lin(p, x) {
    if (x <= p[0][0]) return p[0][1];
    for (let i = 1; i < p.length; i++) if (x <= p[i][0]) return lerp(p[i - 1][1], p[i][1], (x - p[i - 1][0]) / (p[i][0] - p[i - 1][0]));
    return p[p.length - 1][1];
}

const _a = V(0, 0, 0), _b = V(0, 0, 0), _n = V(0, 0, 0);
function tri(t, a, b, c, out) {
    _n.crossVectors(_a.subVectors(b, a), _b.subVectors(c, a));
    if (_n.lengthSq() < 1e-11) return;
    if (_n.dot(out) < 0) t.push(a, c, b); else t.push(a, b, c);
}
function quad(t, a, b, c, d, out) { tri(t, a, b, c, out); tri(t, a, c, d, out); }

// ===== PENGGABUNG ==========================================================
const boxes = new Map(), drums = new Map();
export function boxGeo(x, y, z) {
    const k = x + '|' + y + '|' + z;
    if (!boxes.has(k)) boxes.set(k, new THREE.BoxGeometry(x, y, z));
    return boxes.get(k);
}
// tanpa sisi bawah: kamera selalu lebih tinggi dari kendaraan
function lidGeo(x, y, z) {
    const k = 'lid' + x + '|' + y + '|' + z;
    if (!boxes.has(k)) {
        const g = new THREE.BoxGeometry(x, y, z);
        if (g.attributes) { const i = Array.from(g.index.array); i.splice(18, 6); g.setIndex(i); }
        boxes.set(k, g);
    }
    return boxes.get(k);
}
export function cylGeo(r0, r1, h, s = 12) {
    const k = r0 + '|' + r1 + '|' + h + '|' + s;
    if (!drums.has(k)) drums.set(k, new THREE.CylinderGeometry(r0, r1, h, s));
    return drums.get(k);
}

// putar (urutan XYZ seperti Mesh.rotation) lalu geser
function join(list) {
    const bare = list.find(q => !q[0].attributes);
    if (bare) return bare[0];
    if (list.length === 1 && list[0].slice(1).every(v => !v)) return list[0][0];
    let n = 0;
    for (const q of list) n += q[0].attributes.position.count;
    const pos = new Float32Array(n * 3), nor = new Float32Array(n * 3), uv = new Float32Array(n * 2), idx = [];
    let v = 0;
    for (const [g, x, y, z, rx, ry, rz] of list) {
        const p = g.attributes.position.array, q = g.attributes.normal.array, w = g.attributes.uv, c = g.attributes.position.count;
        const a = Math.cos(rx), b = Math.sin(rx), e = Math.cos(ry), d = Math.sin(ry), f = Math.cos(rz), h = Math.sin(rz);
        const m = [e * f, -e * h, d, a * h + b * f * d, a * f - b * h * d, -b * e, b * h - a * f * d, b * f + a * h * d, a * e];
        for (let i = 0; i < c; i++) {
            const j = i * 3, k = (v + i) * 3;
            for (let r = 0; r < 3; r++) {
                pos[k + r] = m[r * 3] * p[j] + m[r * 3 + 1] * p[j + 1] + m[r * 3 + 2] * p[j + 2] + (r ? r > 1 ? z : y : x);
                nor[k + r] = m[r * 3] * q[j] + m[r * 3 + 1] * q[j + 1] + m[r * 3 + 2] * q[j + 2];
            }
            if (w) { uv[(v + i) * 2] = w.array[i * 2]; uv[(v + i) * 2 + 1] = w.array[i * 2 + 1]; }
        }
        if (g.index) for (const i of g.index.array) idx.push(i + v); else for (let i = 0; i < c; i++) idx.push(i + v);
        v += c;
    }
    const out = new THREE.BufferGeometry();
    out.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    out.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
    out.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    out.setIndex(idx);
    return out;
}

// kumpulkan potongan per nama bahan; `done` menghasilkan satu geometri per bahan
export class Weld {
    constructor() { this.bins = {}; }
    add(k, g, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) { (this.bins[k] = this.bins[k] || []).push([g, x, y, z, rx, ry, rz]); return this; }
    box(k, a, b, c, ...p) { return this.add(k, p[3] || p[5] ? boxGeo(a, b, c) : lidGeo(a, b, c), ...p); }
    cyl(k, r0, r1, h, s, ...p) { return this.add(k, cylGeo(r0, r1, h, s), ...p); }
    parts(geos, ...p) { for (const k of Object.keys(geos)) this.add(k, geos[k], ...p); return this; }
    done() { const o = {}; for (const k of Object.keys(this.bins)) o[k] = join(this.bins[k]); return o; }
}
export function mount(parent, geos, M, x = 0, y = 0, z = 0) {
    const out = {};
    for (const k of Object.keys(geos)) {
        const m = new THREE.Mesh(geos[k], M[k]);
        m.position.set(x, y, z);
        m.castShadow = true; m.receiveShadow = true;
        parent.add(m); out[k] = m;
    }
    return out;
}

// balok yang melengkung mengikuti muka kendaraan: x bergeser menurut fx(z)
export function bend(d, h, w, n, fx, z0 = 0) {
    const g = new THREE.BoxGeometry(d, h, w);
    if (!g.attributes) return g;
    const t = [], s = Math.sign(fx(0)) || 1, at = (i) => { const z = z0 + w * Math.sin((i / n - 0.5) * Math.PI) / 2; return [z, fx(z) + s * d / 2, fx(z) - s * d / 2]; };
    for (let i = 0; i < n; i++) {
        const [z, a, b] = at(i), [y, c, e] = at(i + 1), H = h / 2;
        quad(t, V(a, -H, z), V(c, -H, y), V(c, H, y), V(a, H, z), V(s, 0, 0));
        quad(t, V(a, H, z), V(c, H, y), V(e, H, y), V(b, H, z), V(0, 1, 0));
    }
    for (const [i, u] of [[0, -1], [n, 1]]) { const [z, a, b] = at(i); quad(t, V(a, -h / 2, z), V(b, -h / 2, z), V(b, h / 2, z), V(a, h / 2, z), V(0, 0, u)); }
    return finish(t, 30);
}

// ===== BODI MOBIL ==========================================================
// o: L, W, sill, r, wheels[x], deck[[x,y]] garis atas, waist[[x,y]] garis pinggang
export function bodyShell(o) {
    const X0 = o.x0 ?? -o.L / 2, X1 = o.x1 ?? o.L / 2, W = o.W / 2, R = o.r + (o.gap ?? 0.065), fine = o.fine !== false;
    const nose = o.nose ?? 0.2, tail = o.tail ?? 0.16, nr = o.noseR || 1, tr = o.tailR || 0.8, crown = o.crown ?? 0.035;
    const top = (x) => lin(o.deck, x);
    const plan = (x) => W * (1 - nose * (1 - c01((X1 - x) / nr)) ** 2.6 - (o.cut ? 0 : tail * (1 - c01((x - X0) / tr)) ** 2.6));
    const edge = (x, w) => (1 - c01(Math.min(X1 - x, o.cut ? 9 : x - X0) / w)) ** 2;
    const arch = (x) => { let y = 0; for (const w of o.wheels) { const d = x - w; if (Math.abs(d) < R) y = Math.max(y, o.r + Math.sqrt(R * R - d * d)); } return y; };
    const memo = new Map(), BAND = fine ? [0, 2, 3, 4, 5, 7, 9] : [0, 2, 4, 5, 7, 9], nb = BAND.length - 1, roofBand = nb - 3;
    const sec = (x) => {
        let s = memo.get(x);
        if (s) return s;
        const ar = arch(x), y0 = Math.max(o.sill + 0.1 * edge(x, 0.2), ar), yT = top(x) - 0.1 * edge(x, 0.16), c = lin(o.waist, x);
        let h = plan(x), fl = 0;
        for (const w of o.wheels) fl += (o.flare ?? 0.028) * Math.exp(-(((x - w) / 0.44) ** 2));
        const ys = [y0, y0 + 0.055, lerp(o.sill, c, 0.55), c - 0.03, c + 0.035, yT - 0.055, yT - 0.012, yT + crown * 0.6, yT + crown * 0.92, yT + crown];
        for (let k = 1; k < 7; k++) ys[k] = Math.max(ys[k], ys[k - 1] + 0.005);
        const t = ar > o.sill + 0.02 ? 0.985 : 0.9;
        const zs = [h * t + fl, h * Math.max(t, 0.965) + fl, h * 0.99 + fl, h + fl * 0.8, h * 0.98 + fl * 0.4, h * 0.955, h * 0.9, h * 0.62, h * 0.3, 0];
        memo.set(x, s = { ys: BAND.map(k => ys[k]), zs: BAND.map(k => zs[k]) });
        return s;
    };
    const xs = [], put = (x) => { if (x > X0 - 1e-6 && x < X1 + 1e-6) xs.push(x); };
    for (const e of fine ? [0, 0.03, 0.1, 0.26, 0.6] : [0, 0.12]) { put(X1 - e); if (!o.cut) put(X0 + e); }
    if (o.cut) put(X0);
    const na = fine ? 7 : 4;
    for (const w of o.wheels) {
        for (let i = 0; i <= na; i++) put(w + Math.cos(Math.PI * i / na) * R * 0.9995);
        put(w + R + 0.004); put(w - R - 0.004);
    }
    for (const p of o.deck) if (fine || !xs.some(q => Math.abs(q - p[0]) < 0.24)) put(p[0]);
    for (let x = X0; x < X1; x += 0.5) if (!xs.some(q => Math.abs(q - x) < (fine ? 0.3 : 0.6))) put(x);
    xs.sort((a, b) => a - b);
    const st = xs.filter((x, i) => !i || x - xs[i - 1] > 0.0018);
    const t = [], pt = (x, k, s) => { const q = sec(x); return V(x, q.ys[k], q.zs[k] * s); };
    for (let i = 0; i < st.length - 1; i++) for (let k = 0; k < nb; k++) for (const s of [1, -1])
        quad(t, pt(st[i], k, s), pt(st[i + 1], k, s), pt(st[i + 1], k + 1, s), pt(st[i], k + 1, s), V(0, k > roofBand ? 1 : 0.15, k > roofBand ? 0.05 * s : s));
    for (const [x, d] of o.cut ? [[X1, 1]] : [[X1, 1], [X0, -1]]) {
        const q = sec(x), mid = V(x, (q.ys[0] + q.ys[nb]) / 2, 0), out = V(d, 0, 0);
        for (const s of [1, -1]) for (let k = 0; k < nb; k++) tri(t, mid, pt(x, k, s), pt(x, k + 1, s), out);
        tri(t, mid, pt(x, 0, 1), pt(x, 0, -1), out);
    }
    const sideZ = (x, y) => {
        const { ys, zs } = sec(x);
        if (y <= ys[0]) return zs[0];
        for (let k = 1; k <= nb; k++) if (y <= ys[k]) return lerp(zs[k - 1], zs[k], (y - ys[k - 1]) / Math.max(1e-6, ys[k] - ys[k - 1]));
        return 0;
    };
    const topY = (x, z) => {
        const { ys, zs } = sec(x); z = Math.abs(z);
        for (let k = nb; k > 0; k--) if (z <= zs[k - 1]) return lerp(ys[k], ys[k - 1], (z - zs[k]) / Math.max(1e-6, zs[k - 1] - zs[k]));
        return ys[roofBand + 1];
    };
    const at = (dir) => (z) => {
        const E = dir > 0 ? X1 : X0; z = Math.abs(z) / 0.985;
        if (z <= plan(E)) return E;
        let a = 0, b = 1.4;
        for (let i = 0; i < 18; i++) { const m = (a + b) / 2; if (plan(E - dir * m) < z) a = m; else b = m; }
        return E - dir * b;
    };
    return { geo: finish(t, 34), sideZ, topY, noseX: at(1), tailX: at(-1), plan, top, sec, R, X0, X1 };
}

// garis tipis yang menempel di permukaan: pts = [{p, n}]
export function ribbon(t, pts, w, lift = 0.004) {
    const e = pts.map((q, i) => {
        const T = pts[Math.min(i + 1, pts.length - 1)].p.clone().sub(pts[Math.max(i - 1, 0)].p);
        const s = T.cross(q.n).normalize().multiplyScalar(w / 2), m = q.p.clone().addScaledVector(q.n, lift);
        return [m.clone().add(s), m.clone().sub(s)];
    });
    for (let i = 0; i < e.length - 1; i++) quad(t, e[i][0], e[i][1], e[i + 1][1], e[i + 1][0], pts[i].n);
}
const dense = (l) => l.flatMap((p, i) => {
    if (!i) return [p];
    const q = l[i - 1], n = Math.max(1, Math.ceil(Math.hypot(p[0] - q[0], p[1] - q[1]) / 0.15));
    return Array.from({ length: n }, (_, k) => [lerp(q[0], p[0], (k + 1) / n), lerp(q[1], p[1], (k + 1) / n)]);
});
// sambungan panel di sisi (kedua sisi) dan di bidang atas bodi
export function sideSeam(t, B, line, w = 0.032, lift = 0.011) {
    for (const s of [1, -1]) ribbon(t, dense(line).map(([x, y]) => {
        const z = B.sideZ(x, y), dy = (B.sideZ(x, y + 0.02) - B.sideZ(x, y - 0.02)) / 0.04;
        return { p: V(x, y, z * s), n: V(0, -dy, s).normalize() };
    }), w, lift);
}
export function topSeam(t, B, line, w = 0.032) {
    ribbon(t, dense(line).map(([x, z]) => ({ p: V(x, B.topY(x, z), z), n: V(-(B.topY(x + 0.03, z) - B.topY(x - 0.03, z)) / 0.06, 1, 0).normalize() })), w, 0.011);
}
// pelat timbul yang mengikuti bidang atas bodi (kap mesin), dipusatkan di (cx, cy)
export function capGeo(B, x0, x1, hz, lift, cx = 0, cy = 0, taper = 0.9) {
    const t = [], N = 6, P = (i, k, l = lift) => {
        const u = i / 5, x = lerp(x0, x1, u), z = hz * lerp(1, taper, u) * (k / N * 2 - 1);
        return V(x - cx, B.topY(x, z) + l - cy, z);
    };
    for (let i = 0; i < 5; i++) {
        for (let k = 0; k < N; k++) quad(t, P(i, k), P(i, k + 1), P(i + 1, k + 1), P(i + 1, k), V(0, 1, 0));
        for (const k of [0, N]) quad(t, P(i, k), P(i + 1, k), P(i + 1, k, -0.03), P(i, k, -0.03), V(0, 0, k ? 1 : -1));
    }
    for (const i of [0, 5]) for (let k = 0; k < N; k++) quad(t, P(i, k), P(i, k + 1), P(i, k + 1, -0.03), P(i, k, -0.03), V(i ? 1 : -1, 0, 0));
    return finish(t, 34);
}
// lis hitam lengkung di bibir lubang roda
export function archTrim(t, B, o, w = 0.06, lift = 0.012) {
    for (const wx of o.wheels) for (const s of [1, -1]) for (let i = 0; i < 8; i++) {
        const q = [i, i + 1].map(j => {
            const a = 0.04 + (Math.PI - 0.08) * j / 8, c = Math.cos(a), d = Math.sin(a);
            return [B.R - 0.012, B.R + w].map(r => { const x = wx + c * r, y = o.r + d * r; return V(x, y, (B.sideZ(x, y) + lift) * s); });
        });
        quad(t, q[0][0], q[0][1], q[1][1], q[1][0], V(0, 0, s));
    }
}
export const surf = (t, crease = 30) => finish(t, crease);

// ===== KABIN KACA ==========================================================
// o.cab = [[y, setengah panjang, setengah lebar, x tengah] kaki, puncak]; o.win = jendela sisi [x0,x1]
export function cabinShell(o, B) {
    const [a, b] = o.cab, y0 = a[0], y1 = b[0], r0 = a[3] - a[1], f0 = a[3] + a[1], r1 = b[3] - b[1], f1 = b[3] + b[1];
    const bulge = (k) => { k = c01(k); return k + 0.16 * k * (1 - k); }, arch = o.arch ?? 0.03;
    const roof = (x) => x < r1 ? lerp(y0, y1, bulge((x - r0) / (r1 - r0))) : x > f1 ? lerp(y0, y1, bulge((f0 - x) / (f0 - f1))) : y1 + arch * (1 - ((x - b[3]) / b[1]) ** 2);
    const wide = (y) => lerp(a[2], b[2], c01((y - y0) / (y1 - y0)));
    const fine = o.fine !== false, xs = [];
    for (const k of fine ? [0, 0.1, 0.4, 0.7, 0.93, 1] : [0, 0.1, 0.93, 1]) { xs.push(lerp(r0, r1, k), lerp(f0, f1, k)); }
    if (fine) for (let i = 1; i < 5; i++) xs.push(lerp(r1, f1, i / 5));
    for (const w of [...o.win, ...(o.skyroof ? [o.skyroof] : [])]) xs.push(w[0], w[1]);
    xs.sort((p, q) => p - q);
    const st = xs.filter((x, i) => !i || x - xs[i - 1] > 0.004), bow = o.bow ?? 0.1;
    const sec = (x) => {
        const yb = B.top(x) - 0.03, yr = Math.max(roof(x), yb), q1 = Math.min(yb + 0.055, Math.max(yb, yr - 0.09)), q2 = Math.max(q1, yr - 0.085), q3 = Math.max(q2, yr - 0.03);
        return [[wide(yb), yb], [wide(q1), q1], [wide(q2), q2], [wide(q3) - 0.006, q3], [wide(yr) - 0.07, Math.max(q3, yr - 0.002)], [wide(yr) * 0.5, yr + 0.02], [0, yr + 0.026]];
    };
    const pt = (x, k, s) => {
        const [z, y] = sec(x)[k], u = (z / a[2]) ** 2;
        const k1 = c01((x - f1) / (f0 - f1)), k0 = c01((r1 - x) / (r1 - r0));
        return V(x - bow * u * k1 + bow * 0.7 * u * k0, y, z * s);
    };
    const out = { body: [], glass: [], trim: [] };
    for (let i = 0; i < st.length - 1; i++) {
        const m = (st[i] + st[i + 1]) / 2, kf = (f0 - m) / (f0 - f1), kr = (m - r0) / (r1 - r0);
        const pane = o.win.some(w => m > w[0] && m < w[1]);
        const up = kf < 1 ? (kf < 0.1 ? 'trim' : kf < 0.93 ? 'glass' : 'body') : kr < 1 ? (kr < 0.1 ? 'body' : kr < 0.93 && o.rear !== false ? 'glass' : 'body')
            : o.skyroof && m > o.skyroof[0] && m < o.skyroof[1] ? 'glass' : 'body';
        for (let k = 0; k < 6; k++) {
            const key = k === 0 ? 'trim' : k === 1 ? (pane ? 'glass' : o.pillar || 'body') : k < 4 ? 'body' : up;
            for (const s of [1, -1]) quad(out[key], pt(st[i], k, s), pt(st[i + 1], k, s), pt(st[i + 1], k + 1, s), pt(st[i], k + 1, s), V(0, k > 3 ? 1 : 0.2, k > 3 ? 0 : s));
        }
    }
    const geos = {};
    for (const k of Object.keys(out)) if (out[k].length) geos[k] = finish(out[k], 38);
    return { geos, roof, f0, f1, r0, r1, y0, y1, rake: Math.atan2(y1 - y0, f0 - f1), wide };
}

// ===== BADAN BERSUDUT BULAT ===============================================
// secs: [y, x0, x1, setengah lebar, jari-jari sudut]; pick(pita, muka) -> nama bahan
// muka: f depan, s sisi, b belakang, c sudut depan, d sudut belakang
export function tower(secs, pick, n = 3, crease = 36) {
    const ring = ([y, x0, x1, hz, r]) => {
        const p = [];
        [[x1 - r, hz - r], [x0 + r, hz - r], [x0 + r, r - hz], [x1 - r, r - hz]].forEach(([cx, cz], q) => {
            for (let i = 0; i <= n; i++) { const a = (q + i / n) * Math.PI / 2; p.push(V(cx + Math.cos(a) * r, y, cz + Math.sin(a) * r)); }
        });
        return p;
    };
    const R = secs.map(ring), N = R[0].length, bins = {}, FACE = ['s', 'b', 's', 'f'], CORN = ['c', 'd', 'd', 'c'];
    const bin = (k) => (bins[k] = bins[k] || []);
    for (let i = 0; i < R.length - 1; i++) for (let j = 0; j < N; j++) {
        const e = (j + 1) % N, q = Math.floor(j / (n + 1)), face = j % (n + 1) === n ? FACE[q] : CORN[q], k = pick(i, face);
        if (!k) continue;
        const m = R[i][j].clone().add(R[i][e]).multiplyScalar(0.5), cx = (secs[i][1] + secs[i][2]) / 2;
        const out = V(m.x - cx, 0, m.z);
        if (face === 's') out.set(0, 0, m.z); else if (face === 'f' || face === 'b') out.set(m.x - cx, 0, 0);
        const lean = R[i + 1][j].y - R[i][j].y;
        if (lean < 0.02) out.set(0, secs[i + 1][3] < secs[i][3] ? 1 : -1, 0); else out.y = out.length() * 0.2;
        quad(bin(k), R[i][j], R[i + 1][j], R[i + 1][e], R[i][e], out);
    }
    const L = R.length - 1, kt = pick(L, 't');
    if (kt) { const c = V((secs[L][1] + secs[L][2]) / 2, secs[L][0], 0), up = V(0, 1, 0); for (let j = 0; j < N; j++) tri(bin(kt), c, R[L][j], R[L][(j + 1) % N], up); }
    const geos = {};
    for (const k of Object.keys(bins)) geos[k] = finish(bins[k], crease);
    return geos;
}

// ===== RODA ================================================================
// poros di sumbu z, muka pelek ke +z. gaya: alloy | aero | truck | field
const wheelsMade = new Map();
export function wheelGeos(r, w, style = 'alloy', seg = 14, both = false) {
    const key = [r, w, style, seg, both].join();
    if (wheelsMade.has(key)) return wheelsMade.get(key);
    const plain = new THREE.CylinderGeometry(r, r, w, seg);
    plain.rotateX(Math.PI / 2);
    let out;
    if (!plain.attributes) out = { tyre: plain, rim: new THREE.CylinderGeometry(r * 0.6, r * 0.6, w * 1.05, 10) };
    else {
        const g = new THREE.Group(), T = new Weld(), S = new Weld(), h = w / 2, turn = (p, s = seg, c = 40) => lathe(g, null, p, s, null, null, c).geometry;
        const deep = style === 'truck' ? 0.1 : 0.14;
        if (style === 'plain') {
            // mobil latar: ban dan piringan pelek saja
            T.add('t', turn([[r * 0.98, -h], [r, h * 0.7], [r * 0.9, h], [r * 0.64, h * 0.8]]), 0, 0, 0, Math.PI / 2);
            S.add('s', turn([[r * 0.66, h * 0.84], [r * 0.5, h * 0.55], [0, h * 0.8]]), 0, 0, 0, Math.PI / 2);
            out = { tyre: T.done().t, rim: S.done().s };
            wheelsMade.set(key, out);
            return out;
        }
        const wall = [...(both || style === 'field' ? [[r * 0.64, -h * 0.84]] : []), [r * 0.92, -h], [r * 0.99, -h * 0.72], ...(style === 'field' ? [[r, -h * 0.3], [r * 0.95, -h * 0.26], [r * 0.95, h * 0.26], [r, h * 0.3]] : []), [r * 0.99, h * 0.72], [r * 0.92, h], [r * 0.64, h * 0.84]];
        T.add('t', turn(wall), 0, 0, 0, Math.PI / 2);
        const face = (f) => {
            const rx = f > 0 ? Math.PI / 2 : -Math.PI / 2;
            T.add('t', turn([[r * 0.66, h * deep], [0, h * deep + 0.001]]), 0, 0, 0, rx);
            if (style === 'truck') {
                S.add('s', turn([[r * 0.67, h * 0.86], [r * 0.6, h * 0.96], [r * 0.38, h * 0.24], [r * 0.28, h * 0.3], [r * 0.24, h * 0.88], [0, h * 0.94]], seg), 0, 0, 0, rx);
                for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3; S.box('s', 0.045, 0.045, 0.05, Math.cos(a) * r * 0.42, Math.sin(a) * r * 0.42, f * h * 0.42); }
                return;
            }
            S.add('s', turn([[r * 0.67, h * 0.84], [r * 0.62, h * 0.94], [r * 0.56, h * 0.8], [r * 0.55, h * 0.3]], seg), 0, 0, 0, rx);
            S.add('s', turn([[r * 0.17, h * 0.4], [r * 0.15, h * 0.78], [0, h * 0.84]], 8), 0, 0, 0, rx);
            const n = style === 'aero' ? 7 : style === 'field' ? 8 : 5, two = style === 'alloy' ? [-0.13, 0.13] : [0], t = [];
            const wi = style === 'aero' ? 0.1 : 0.055, wo = style === 'aero' ? 0.16 : style === 'field' ? 0.09 : 0.075;
            for (let i = 0; i < n; i++) for (const d of two) {
                const a = i / n * Math.PI * 2 + 0.3, P = (q, off, z) => { const u = a + d * (q > 0.3 ? 1 : 1.6); return V(Math.cos(u) * r * q - Math.sin(u) * r * off, Math.sin(u) * r * q + Math.cos(u) * r * off, f * h * z); };
                const A = P(0.12, wi, 0.74), B = P(0.12, -wi, 0.74), C = P(0.58, -wo, 0.84), D = P(0.58, wo, 0.84), up = V(0, 0, f);
                quad(t, A, B, C, D, up);
                for (const s of [1, -1]) {
                    const e0 = s > 0 ? A : B, e1 = s > 0 ? D : C, lo = (q) => V(q.x, q.y, f * h * 0.3);
                    quad(t, e0, e1, lo(e1), lo(e0), V(-Math.sin(a) * s, Math.cos(a) * s, 0));
                }
            }
            S.add('s', finish(t, 20));
        };
        face(1); if (both) face(-1);
        if (style === 'field') for (let i = 0; i < 12; i++) for (const s of [1, -1]) {
            const a = (i + (s > 0 ? 0.5 : 0)) / 12 * Math.PI * 2;
            T.box('t', 0.05, r * 0.2, h * 0.74, Math.cos(a) * r * 0.995, Math.sin(a) * r * 0.995, s * h * 0.56, 0, 0, a);
        }
        out = { tyre: T.done().t, rim: S.done().s };
    }
    wheelsMade.set(key, out);
    return out;
}

// spatbor lengkung di atas roda: busur a0..a1 berjari-jari r, lebar w
export function fenderGeo(r, w, a0 = 0.1, a1 = Math.PI - 0.1, th = 0.05, n = 9, lip = 0.09) {
    const t = [], P = (a, q, z) => V(Math.cos(a) * q, Math.sin(a) * q, z), h = w / 2;
    for (let i = 0; i < n; i++) {
        const a = lerp(a0, a1, i / n), b = lerp(a0, a1, (i + 1) / n), m = (a + b) / 2, out = V(Math.cos(m), Math.sin(m), 0);
        quad(t, P(a, r + th, -h), P(b, r + th, -h), P(b, r + th, h), P(a, r + th, h), out);
        quad(t, P(a, r, -h), P(b, r, -h), P(b, r, h), P(a, r, h), out.clone().negate());
        for (const s of [1, -1]) quad(t, P(a, r + th, h * s), P(b, r + th, h * s), P(b, r - lip, h * s), P(a, r - lip, h * s), V(0, 0, s));
    }
    for (const [a, d] of [[a0, 1], [a1, -1]]) quad(t, P(a, r, -h), P(a, r, h), P(a, r + th, h), P(a, r + th, -h), V(Math.sin(a) * d, -Math.cos(a) * d, 0));
    return finish(t, 30);
}
