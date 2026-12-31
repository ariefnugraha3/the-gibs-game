// bentuk mobil bersama: bodi berlekuk roda, kabin kaca meruncing, atap dan pilar.
// ukuran dalam meter, panjang di sumbu X (depan = +X), dasar ban di y=0.
import { hull, prism } from './meshKit.js';

const cache = new Map();

// penampang samping bodi: garis atas dari ekor ke moncong, lalu lekuk roda
function profile(o) {
    const h = o.L / 2, s = o.sill, p = [[-h + 0.1, s], [-h, s + 0.14], ...o.top, [h, s + 0.14], [h - 0.1, s]], R = o.r + 0.07;
    for (const x of [...o.wheels].sort((a, b) => b - a)) {
        const dy = Math.max(-0.95, Math.min(0.95, (s - o.r) / R)), a0 = Math.asin(dy);
        for (let i = 0; i <= 6; i++) { const a = a0 + (Math.PI - 2 * a0) * i / 6; p.push([x + Math.cos(a) * R, o.r + Math.sin(a) * R]); }
    }
    return p.map(q => ({ x: q[0], y: q[1] }));
}

const SHAPES = {
    sedan: {
        L: 4.6, W: 1.78, sill: 0.27, r: 0.35, wheels: [1.5, -1.5], bevel: 0.09,
        top: [[-2.3, 0.78], [-2.2, 0.95], [-1.45, 1.0], [0.72, 0.99], [1.75, 0.9], [2.2, 0.78], [2.3, 0.62]],
        cab: [[0.93, 1.33, 0.83, -0.32], [1.41, 0.72, 0.66, -0.4]],
    },
    suv: {
        L: 4.4, W: 1.9, sill: 0.42, r: 0.45, wheels: [1.5, -1.5], bevel: 0.1,
        top: [[-2.2, 1.2], [-2.12, 1.45], [0.95, 1.46], [1.8, 1.36], [2.12, 1.24], [2.2, 1.0]],
        cab: [[1.4, 1.62, 0.9, -0.5], [2.08, 1.12, 0.76, -0.56]],
    },
    hatch: {
        L: 4.0, W: 1.72, sill: 0.28, r: 0.33, wheels: [1.25, -1.25], bevel: 0.09,
        top: [[-2.0, 0.8], [-1.92, 1.0], [0.7, 0.98], [1.5, 0.88], [1.92, 0.74], [2.0, 0.6]],
        cab: [[0.94, 1.32, 0.8, -0.52], [1.45, 0.86, 0.65, -0.66]],
    },
    van: {
        L: 4.6, W: 1.76, sill: 0.3, r: 0.34, wheels: [1.45, -1.45], bevel: 0.09,
        top: [[-2.3, 1.0], [-2.24, 1.16], [1.72, 1.12], [2.16, 0.92], [2.3, 0.66]],
        cab: [[1.08, 2.0, 0.84, -0.22], [1.84, 1.72, 0.74, -0.42]],
    },
};

function join(list) {
    if (list.length < 2 || !list[0].attributes) return list[0];
    const g = new THREE.BufferGeometry();
    for (const n of ['position', 'normal', 'uv']) {
        const a = list.map(q => q.attributes[n]);
        if (a.every(q => q && q.array)) g.setAttribute(n, new THREE.Float32BufferAttribute(a.flatMap(q => [...q.array]), a[0].itemSize));
    }
    return g;
}

// potongan bodi, kaca dan atap sebuah bentuk; geometrinya dibagi semua mobil
export function carParts(kind) {
    let c = cache.get(kind);
    if (c) return c;
    const o = SHAPES[kind], g = new THREE.Group(), [a, b] = o.cab;
    const body = prism(g, null, profile(o), o.W, null, null, o.bevel);
    const glass = hull(g, null, [[a[0], a[1], a[2], 0.1, a[3]], [b[0], b[1], b[2], 0.16, b[3]]], null, null, 'y', 20);
    const k = 0.012, roof = hull(g, null, [
        [b[0] - 0.05, b[1] + 0.05, b[2] + 0.03, 0.16, b[3]], [b[0] + 0.015, b[1] + 0.03, b[2] + 0.015, 0.18, b[3]],
        [b[0] + 0.07, b[1] - 0.16, b[2] - 0.13, 0.2, b[3]]], null, null, 'y', 40);
    // pilar tengah dan belakang menutup sudut kaca
    const posts = [];
    const slab = (x, w) => {
        const t = (y) => (y - a[0]) / (b[0] - a[0]), half = (y) => a[2] + (b[2] - a[2]) * t(y) + k;
        posts.push(hull(g, null, [[a[0], w, half(a[0]), 0, x], [b[0], w, half(b[0]), 0, x + (b[3] - a[3]) * 0.6]], null, null, 'y', 20).geometry);
    };
    slab(a[3] + 0.02, 0.06);
    if (kind === 'suv' || kind === 'van') slab(a[3] - a[1] * 0.55, 0.12);
    c = { body: body.geometry, glass: glass.geometry, roof: roof.geometry, posts: [join(posts)], spec: o };
    cache.set(kind, c);
    return c;
}

export const CAR_KINDS = Object.freeze(Object.keys(SHAPES));

// mobil latar yang murah: M = { body, glass, trim }. ukuran asli dikali s
export function putCar(put, M, kind, x, y, z, yaw, s) {
    const c = carParts(kind), o = c.spec;
    const add = (geo, mat, px = 0, py = 0, pz = 0) => {
        const m = new THREE.Mesh(geo, mat);
        m.position.set(x + (Math.cos(yaw) * px + Math.sin(yaw) * pz) * s, y + py * s, z + (-Math.sin(yaw) * px + Math.cos(yaw) * pz) * s);
        m.rotation.y = yaw; m.scale.set(s, s, s);
        m.castShadow = false; m.receiveShadow = false;
        put(m); return m;
    };
    add(c.body, M.body); add(c.glass, M.glass); add(c.roof, M.body);
    if (!cache.has('w' + kind)) {
        const w = new THREE.CylinderGeometry(o.r, o.r, 0.24, 10);
        w.rotateX(Math.PI / 2);
        cache.set('w' + kind, w);
    }
    for (const wx of o.wheels) for (const wz of [-1, 1]) add(cache.get('w' + kind), M.trim, wx, o.r, wz * (o.W / 2 - 0.08));
}
