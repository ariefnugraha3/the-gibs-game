// Rantai dan roda tank. Mata rantai berjalan di lintasan tertutup yang membungkus
// roda gigi depan, roda jalan, dan idler belakang; gerakannya diambil dari
// perpindahan nyata badan tank, jadi tapak yang menyentuh tanah tidak meluncur
// dan kedua sisi berlawanan arah saat tank berputar di poros.
// Moncong = -X lokal. Semua ukuran sebelum skala tank.
import { batchRig } from '../utils/rigBatch.js';
import { lathe } from '../utils/meshKit.js';
import { Weld, cylGeo } from '../utils/vehicleKit.js';

const TAU = Math.PI * 2;
export const TRACK_Z = 13.5;
const WIDE = 8.4, PITCH = 4.2, HALF = 0.5;
const ROAD_R = 3.9, ROAD_Y = 0.1 + HALF * 2 + ROAD_R, ROAD_X = [-19, -11, -3, 5, 13, 21];
const FRONT = { x: -26.6, y: 6.9, r: 4.6 }, REAR = { x: 28.4, y: 6.7, r: 4.6 };

// Lintasan = selubung cembung semua lingkaran roda, disampel rata per jarak.
const LOOP = (() => {
    const discs = [FRONT, REAR, ...ROAD_X.map(x => ({ x, y: ROAD_Y, r: ROAD_R + HALF }))];
    const pts = [];
    for (let i = 0; i < 720; i++) {
        const a = i / 720 * TAU, c = Math.cos(a), s = Math.sin(a);
        let best = discs[0], far = -Infinity;
        for (const d of discs) { const v = d.x * c + d.y * s + d.r; if (v > far) { far = v; best = d; } }
        pts.push([best.x + c * best.r, best.y + s * best.r]);
    }
    const acc = [0];
    for (let i = 0; i < 720; i++) { const p = pts[i], q = pts[(i + 1) % 720]; acc.push(acc[i] + Math.hypot(q[0] - p[0], q[1] - p[1])); }
    const len = acc[720], n = Math.round(len / PITCH / 3) * 3, K = 600, tab = new Float32Array(K * 2);
    for (let i = 0, j = 0; i < K; i++) {
        const s = i / K * len;
        while (acc[j + 1] < s) j++;
        const k = (s - acc[j]) / (acc[j + 1] - acc[j] || 1), p = pts[j], q = pts[(j + 1) % 720];
        tab[i * 2] = p[0] + (q[0] - p[0]) * k; tab[i * 2 + 1] = p[1] + (q[1] - p[1]) * k;
    }
    return { len, n, K, tab, pitch: len / n };
})();
const _pt = [0, 0];
function onLoop(s) {
    let u = s / LOOP.len % 1; if (u < 0) u += 1;
    u *= LOOP.K;
    const i = Math.floor(u) % LOOP.K, j = (i + 1) % LOOP.K, k = u - Math.floor(u), t = LOOP.tab;
    _pt[0] = t[i * 2] + (t[j * 2] - t[i * 2]) * k; _pt[1] = t[i * 2 + 1] + (t[j * 2 + 1] - t[i * 2 + 1]) * k;
    return _pt;
}

const cache = {};
const once = (key, make) => cache[key] || (cache[key] = make());
const turn = (prof, seg) => lathe(new THREE.Group(), null, prof, seg, null, null, 40).geometry;

// satu mata rantai: +X = arah jalan, -Y = sisi yang menapak
const linkGeos = (worn) => once('link' + worn, () => {
    const w = new Weld(), L = LOOP.pitch;
    w.box('pad', L * 0.74, 0.8, WIDE - 1.6, 0, 0, 0, 0, 0, 0.0001);
    for (const z of [-1, 1]) w.box('iron', L * 0.98, 0.62, 0.7, 0, 0.02, z * (WIDE / 2 - 0.42), 0, 0, 0.0001);
    w.box(worn ? 'iron' : 'pad', 0.7, 0.55, WIDE - 0.9, -L * 0.16, -0.55, 0, 0, 0, 0.0001);
    w.box('iron', 0.42, 0.5, WIDE - 0.5, L * 0.44, 0, 0, 0, 0, 0.0001);
    for (const z of [-0.9, 0.9]) w.box('iron', 1.1, 1.0, 0.36, 0, 0.8, z, 0, 0, 0.0001);
    return w.done();
});
// roda menghadap +Z; sisi seberang memakai geometri yang diputar setengah lingkaran
const wheelGeos = (kind, side) => once(kind + side, () => {
    const w = new Weld(), r = kind === 'road' ? ROAD_R : 4.1, h = kind === 'road' ? 2.7 : 2.4, face = side > 0 ? 0 : Math.PI;
    const at = (k, g, x, y, z, rz = 0) => face ? w.add(k, g, -x, y, -z, 0, face, -rz) : w.add(k, g, x, y, z, 0, 0, rz);
    const disc = (k, prof, seg) => w.add(k, turn(prof, seg), 0, 0, 0, side * Math.PI / 2);
    if (kind === 'road') {
        disc('pad', [[r * 0.72, -h], [r * 0.97, -h], [r, -h * 0.86], [r, h * 0.86], [r * 0.97, h], [r * 0.76, h]], 22);
        disc('iron', [[r * 0.78, h * 0.98], [r * 0.7, h * 0.92], [r * 0.64, h * 0.5]], 22);
        disc('dark', [[r * 0.72, h * 0.46], [0, h * 0.46]], 16);
    } else {
        disc('dark', [[r * 0.86, -h], [r * 0.86, h * 0.9], [0, h * 0.9]], 18);
        disc('iron', [[r * 0.9, h * 0.6], [r * 0.9, h * 1.0], [r * 0.7, h * 1.06], [r * 0.66, h * 0.92]], 18);
    }
    const n = kind === 'road' ? 6 : 5, base = kind === 'road' ? h * 0.62 : h * 0.98;
    for (let i = 0; i < n; i++) {
        const a = i / n * TAU, c = Math.cos(a), s = Math.sin(a);
        at('iron', new THREE.BoxGeometry(r * 0.5, r * 0.24, h * 0.4), c * r * 0.46, s * r * 0.46, base, a);
        const b = a + Math.PI / n;
        at('iron', new THREE.BoxGeometry(0.42, 0.42, 0.4), Math.cos(b) * r * 0.32, Math.sin(b) * r * 0.32, base + h * 0.24, b);
    }
    disc('iron', [[r * 0.4, h * 0.5], [r * 0.38, h * 0.82], [r * 0.2, h * 0.9], [r * 0.18, h * 1.12], [0, h * 1.16]], 14);
    if (kind === 'gear') {
        const t = Math.round(TAU * FRONT.r / LOOP.pitch) * 2;
        for (let i = 0; i < t; i++) for (const z of [-0.8, 0.94]) {
            const a = i / t * TAU;
            at('iron', new THREE.BoxGeometry(1.5, 0.8, 0.6), Math.cos(a) * (r + 0.2), Math.sin(a) * (r + 0.2), h * z, a);
        }
    }
    return w.done();
});

export function buildTracks(group, M) {
    const root = new THREE.Group(), sides = [], wheels = [];
    root.name = 'tank-tracks';
    group.add(root);
    const fill = (node, geos) => { for (const k of Object.keys(geos)) { const m = new THREE.Mesh(geos[k], M[k]); m.castShadow = m.receiveShadow = true; node.add(m); } };
    for (const side of [-1, 1]) {
        const S = { side, travel: 0, links: [], rollers: [] };
        const wheel = (kind, x, y, r) => {
            const g = new THREE.Group();
            g.position.set(x, y, side * TRACK_Z);
            fill(g, wheelGeos(kind, side));
            root.add(g); wheels.push(g); S.rollers.push({ g, r, y, k: x });
        };
        wheel('gear', FRONT.x, FRONT.y, FRONT.r);
        wheel('idler', REAR.x, REAR.y, REAR.r);
        for (const x of ROAD_X) wheel('road', x, ROAD_Y, ROAD_R + HALF);
        for (let i = 0; i < LOOP.n; i++) {
            const g = new THREE.Group();
            g.position.z = side * TRACK_Z;
            fill(g, linkGeos(i % 3 === 0));
            root.add(g); S.links.push(g);
        }
        sides.push(S);
        pose(S, 0);
    }
    batchRig(root, { key: 'tank-tracks', rigid: true, ghost: true, cull: false });
    return { root, sides, wheels, at: null };
}

function pose(S, shake) {
    for (let i = 0; i < S.links.length; i++) {
        const s = i * LOOP.pitch + S.travel, g = S.links[i], h = LOOP.pitch * 0.42;
        const a = onLoop(s - h), ax = a[0], ay = a[1], b = onLoop(s + h);
        g.position.x = (ax + b[0]) / 2; g.position.y = (ay + b[1]) / 2;
        g.rotation.z = Math.atan2(b[1] - ay, b[0] - ax);
    }
    for (const w of S.rollers) {
        w.g.rotation.z = S.travel / w.r;
        w.g.position.y = w.y + shake * Math.max(0, Math.sin(S.travel * 0.55 + w.k * 1.7));
    }
}

// dipanggil tiap frame: jarak tempuh dibaca dari transform badan tank
export function rollTracks(T, group) {
    const yaw = group.rotation.y, x = group.position.x, z = group.position.z, was = T.at, scale = group.scale.x || 1;
    T.at = { x, z, yaw };
    if (!was) return;
    let turn = (yaw - was.yaw) % TAU;
    if (turn > Math.PI) turn -= TAU; else if (turn < -Math.PI) turn += TAU;
    const go = ((z - was.z) * Math.sin(yaw) - (x - was.x) * Math.cos(yaw)) / scale;
    if (Math.abs(go) > 90 || (!go && !turn)) return;   // dipindah paksa, atau diam
    for (const S of T.sides) {
        const d = go - turn * S.side * TRACK_Z;
        S.travel += d;
        pose(S, Math.min(0.32, Math.abs(d) * 0.3));
    }
}

export const tracksDebug = (T) => T.sides.map(S => ({
    travel: S.travel, links: S.links.length, pitch: LOOP.pitch,
    low: Math.min(...S.links.map(g => g.position.y)), wheel: S.rollers[2].g.rotation.z, radius: S.rollers[2].r,
    link0: { x: S.links[0].position.x, y: S.links[0].position.y },
}));
