// Kendaraan sipil/niaga mogok: pikap, truk kontainer, truk pasir, bus, tangki.
// Tiap jenis dibangun sekali per bahan lalu dibagi; panjang lokal di sumbu +X, dasar ban di y=0, dan ukuran meter nyata
// yang juga menjadi sumber footprint collision di index.js.

import { PAL, skin } from '../../../../world/palette.js';
import { hull, lathe, prism } from '../../../../utils/meshKit.js';
import { Weld, archTrim, bend, bodyShell, cabinShell, capGeo, fenderGeo, mount, sideSeam, surf, topSeam, tower, wheelGeos } from '../../../../utils/vehicleKit.js';
import { carMats, carPaint, mirror } from '../../../../utils/carKit.js';

export const STAGE7_ROAD_VEHICLE_SPECS = Object.freeze({
    sedan: Object.freeze({ length: 4.8, width: 2.0, height: 1.55 }),
    suv: Object.freeze({ length: 4.8, width: 2.2, height: 2.2 }),
    pickup: Object.freeze({ length: 5.3, width: 2.2, height: 2.05 }),
    'container-truck': Object.freeze({ length: 12.0, width: 2.5, height: 4.0 }),
    'dump-truck': Object.freeze({ length: 8.5, width: 2.5, height: 3.45 }),
    bus: Object.freeze({ length: 12.0, width: 2.5, height: 3.35 }),
    'tanker-truck': Object.freeze({ length: 10.5, width: 2.5, height: 3.6 }),
});

export const STAGE7_EXTRA_VEHICLE_TYPES = Object.freeze([
    'container-truck', 'dump-truck', 'bus', 'tanker-truck', 'pickup',
]);

// Bahan: cat mobil dan kaca memantul dari carKit, bak dan rangka dari lapis bahan.
let shared = null;
function materials(bodyColor) {
    const lam = (color) => new THREE.MeshLambertMaterial({ color });
    if (!shared) shared = {
        body2: carPaint(lam(PAL.panel)), pale: skin(lam(PAL.concrete), 'steel', [0.62, 0.5, 0.35, 0.8], -1),
        crate: skin(lam(PAL.panel), 'paint', [0.42, 0.2, 0.5, 0.9], -1), load: skin(lam(PAL.wood), 'soil', [0.15, 0, 0, 0], 'soil'),
        frame: skin(lam(PAL.gunmetal), 'paint', [0.4, 0.4, 0.5, 0.9], -1),
    };
    return { ...carMats(bodyColor), ...shared };
}

// roda: ban sebagai simpul, pelek menempel padanya supaya ikut lepas/berputar
function wheel(group, M, x, z, r, w, style) {
    const g = wheelGeos(r, w, style), t = new THREE.Mesh(g.tyre, M.tyre), k = new THREE.Mesh(g.rim, M.steel);
    t.position.set(x, r, z); t.rotation.y = z > 0 ? 0 : Math.PI;
    for (const m of [t, k]) { m.castShadow = true; m.receiveShadow = true; }
    t.add(k); group.add(t);
    // Semantic only: Stage 11's armed pickup animates these as breakaway wreckage.
    t.userData.stage7WreckLoose = 'wheel';
    return t;
}
const axles = (g, M, list, z, r, w, style = 'truck') => { for (const x of list) for (const s of [-1, 1]) wheel(g, M, x, s * z, r, w, style); };

// bagian lepas: geometrinya dipusatkan supaya berputar di titik beratnya sendiri
function loose(group, M, role, geos, x, y, z) {
    const out = mount(group, geos, M, x, y, z);
    for (const m of Object.values(out)) m.userData.stage7WreckLoose = role;
}

const P = (x, y) => ({ x, y });
const plateGeo = (pts, depth, bevel = 0.02) => prism(new THREE.Group(), null, pts, depth, null, null, bevel).geometry;
const memo = new Map();
const once = (k, f) => { if (!memo.has(k)) memo.set(k, f()); return memo.get(k); };
const chips = (w, k, xs, y, z, s) => { for (const x of xs) w.box(k, s[0], s[1], s[2], x, y, z); };

// ===== PIKAP KABIN GANDA =====
const PICKUP = {
    L: 5.2, W: 2.06, sill: 0.5, r: 0.43, x0: -0.78, x1: 2.6, cut: true, gap: 0.08, crown: 0.05, nose: 0.12, flare: 0.05, wheels: [1.62],
    deck: [[-0.78, 1.26], [1.2, 1.24], [1.7, 1.2], [2.3, 1.1], [2.6, 0.98]], waist: [[-0.78, 0.98], [2.6, 0.88]],
    cab: [[1.2, 1.29, 0.96, 0.52], [1.93, 0.84, 0.79, 0.2]], win: [[-0.62, 0.3], [0.38, 1.4]], bow: 0.09,
    lampY: 1.0, grille: 0.72, plate: 0.6, tailY: 1.2,
};
function pickupParts() {
    const o = PICKUP, B = bodyShell(o), C = cabinShell(o, B), w = new Weld(), t = [];
    w.add('body', B.geo).parts(C.geos).box('trim', 4.7, 0.42, 1.5, 0, 0.62, 0);
    const fx = B.noseX;
    // muka: kisi besar berbilah, lampu, bumper baja, pelat
    w.add('trim', bend(0.08, 0.3, 1.24, 8, z => fx(z) - 0.03), 0, 0.92);
    for (let i = 0; i < 5; i++) w.add('steel', bend(0.03, 0.02, 1.18, 6, z => fx(z) + 0.004), 0, 0.81 + i * 0.054);
    w.add('head', bend(0.05, 0.04, 1.86, 12, z => fx(z) - 0.012), 0, 1.09);
    w.add('steel', bend(0.16, 0.2, 1.96, 10, z => fx(z) - 0.03), 0, 0.62).add('trim', bend(0.14, 0.12, 1.5, 8, z => fx(z) - 0.02), 0, 0.46);
    w.box('trim', 0.03, 0.14, 0.5, 2.67, 0.62, 0).box('plate', 0.03, 0.105, 0.45, 2.676, 0.62, 0);
    for (const s of [1, -1]) {
        w.add('trim', bend(0.07, 0.2, 0.34, 4, z => fx(z) - 0.02, s * 0.82), 0, 0.96);
        for (const y of [0.92, 1.0]) w.add('head', bend(0.05, 0.05, 0.24, 3, z => fx(z) + 0.004, s * 0.82), 0, y);
        w.box('trim', 1.7, 0.07, 0.2, 0.25, 0.42, s * 1.0);
        for (const x of [-0.4, 0.62]) w.box('steel', 0.18, 0.028, 0.03, x, 1.12, s * (B.sideZ(x, 1.12) + 0.012));
        for (const x of [0.9, -0.15]) w.box('trim', 0.05, 0.05, 0.05, C.r1 + 0.9 + x * 0.6, C.y1 + 0.05, s * 0.66);
        w.box('steel', 1.3, 0.035, 0.04, 0.16, C.y1 + 0.1, s * 0.66);
    }
    for (const x of [-0.36, 0.16, 0.68]) w.box('steel', 0.04, 0.03, 1.32, x, C.y1 + 0.1, 0);
    archTrim(t, B, o, 0.09, 0.016);
    for (const d of [[[1.06, 0.56], [1.08, 0.86], [1.0, 1.2]], [[0.34, 0.56], [0.34, 1.21]], [[-0.62, 0.56], [-0.62, 1.22]]]) sideSeam(t, B, d);
    for (const s of [1, -1]) topSeam(t, B, [[1.78, s * 0.86], [2.44, s * 0.78]]);
    w.add('trim', surf(t));
    mirror(w, 1.42, 1.38, 1.0, 1.25);
    for (const z of [0.14, -0.5]) w.box('trim', 0.02, 0.014, 0.56, C.f0 - 0.1, C.roof(C.f0 - 0.1) + 0.012, z, 0.1, 0, -C.rake);
    // lantai bak berusuk, spatbor dalam, bumper belakang
    w.box('frame', 1.9, 0.08, 1.8, -1.7, 0.94, 0).box('trim', 0.1, 0.16, 2.0, -2.56, 0.66, 0).box('steel', 0.14, 0.08, 1.9, -2.6, 0.76, 0);
    for (let i = 0; i < 7; i++) w.box('trim', 1.8, 0.025, 0.05, -1.7, 0.99, -0.72 + i * 0.24);
    for (const s of [1, -1]) w.box('frame', 0.9, 0.3, 0.26, -1.72, 1.08, s * 0.78);
    w.box('trim', 0.03, 0.14, 0.5, -2.665, 0.66, 0).box('plate', 0.03, 0.105, 0.45, -2.672, 0.66, 0);
    // bagian yang bisa lepas
    const hd = new Weld().add('body', capGeo(B, 1.8, 2.42, 0.78, 0.022, 2.1, 1.16, 1)).box('trim', 0.26, 0.02, 0.44, 0, 0.09, 0);
    const R = 0.51, side = [P(-0.95, -0.42), P(-0.95, 0.42), P(0.95, 0.42), P(0.95, -0.42)];
    for (let i = 0; i <= 8; i++) { const a = Math.PI * i / 8; side.push(P(-0.05 + Math.cos(a) * R, -0.42 + Math.sin(a) * R * 0.88)); }
    const bs = new Weld().add('body', plateGeo(side, 0.1, 0.03)).box('trim', 1.88, 0.05, 0.14, 0, 0.44, 0);
    const tg = new Weld().box('body', 0.1, 0.62, 1.84, 0, 0, 0).box('trim', 0.03, 0.1, 0.34, -0.05, 0.18, 0).box('body', 0.03, 0.26, 1.4, -0.055, -0.08, 0);
    for (const s of [1, -1]) tg.box('tail', 0.05, 0.34, 0.1, -0.04, 0.08, s * 0.95);
    return { main: w.done(), hood: hd.done(), side: bs.done(), gate: tg.done() };
}
function buildPickup(group, M) {
    const g = once('pickup', pickupParts);
    mount(group, g.main, M);
    loose(group, M, 'hood', g.hood, 2.1, 1.16, 0);
    for (const s of [1, -1]) loose(group, M, 'bed-side', g.side, -1.7, 0.92, s * 0.98);
    loose(group, M, 'tailgate', g.gate, -2.6, 1.04, 0);
    axles(group, M, [-1.75, 1.62], 0.94, 0.43, 0.28, 'alloy');
}

// ===== KABIN TRUK =====
// siluet melengkung, kaca depan membungkus sudut, kisi berbilah, tangga, spion
function truckCab(w, x) {
    w.parts(tower([[0.6, -1.12, 1.24, 1.1, 0.14], [0.96, -1.2, 1.33, 1.17, 0.2], [1.64, -1.2, 1.33, 1.18, 0.22], [1.7, -1.2, 1.32, 1.18, 0.22],
        [2.7, -1.2, 1.12, 1.13, 0.24], [2.94, -1.2, 0.98, 1.06, 0.3], [3.08, -1.08, 0.72, 0.9, 0.34]],
    (i, f) => i === 3 && (f === 'f' || f === 'c') ? 'glass' : i === 0 ? 'trim' : 'body', 4), x);
    w.box('trim', 0.05, 0.56, 1.5, x + 1.33, 1.3, 0);
    for (let i = 0; i < 6; i++) w.box('steel', 0.03, 0.03, 1.4, x + 1.36, 1.08 + i * 0.088, 0);
    w.box('trim', 0.3, 0.36, 2.44, x + 1.28, 0.66, 0).box('steel', 0.05, 0.05, 2.0, x + 1.44, 0.76, 0);
    w.box('trim', 0.02, 0.13, 0.5, x + 1.44, 0.62, 0).box('plate', 0.02, 0.1, 0.45, x + 1.448, 0.62, 0);
    w.box('trim', 0.34, 0.05, 2.0, x + 1.24, 2.82, 0, 0, 0, -0.35);
    for (const z of [-0.7, -0.35, 0, 0.35, 0.7]) w.box('accent', 0.05, 0.05, 0.12, x + 0.9, 3.02, z);
    for (const z of [0.2, -0.62]) w.box('trim', 0.02, 0.02, 0.8, x + 1.33, 1.76, z, 0.12);
    for (const s of [1, -1]) {
        w.box('trim', 0.06, 0.24, 0.42, x + 1.44, 0.72, s * 0.96);
        for (const k of [0, 1]) w.box('head', 0.03, 0.12, 0.15, x + 1.47, 0.74, s * (0.86 + k * 0.18));
        w.box('glass', 1.02, 0.78, 0.03, x + 0.34, 2.2, s * 1.158, -s * 0.05).box('glass', 0.5, 0.6, 0.03, x - 0.78, 2.22, s * 1.158, -s * 0.05);
        for (const dx of [-0.24, 0.92]) w.box('trim', 0.028, 1.9, 0.02, x + dx, 1.76, s * 1.172, -s * 0.02);
        w.box('trim', 1.18, 0.028, 0.02, x + 0.34, 0.98, s * 1.18).box('steel', 0.2, 0.04, 0.04, x - 0.08, 1.52, s * 1.2);
        for (const y of [0.42, 0.72]) w.box('steel', 0.5, 0.05, 0.22, x + 0.1 - (y - 0.42) * 0.2, y, s * 1.1);
        w.add('trim', once('fender', () => fenderGeo(0.6, 0.42)), x - 0.43, 0.52, s * 1.02);
        w.box('trim', 0.32, 0.05, 0.05, x + 1.18, 2.66, s * 1.24, 0, s * 0.5).box('trim', 0.12, 0.62, 0.26, x + 1.3, 2.24, s * 1.36).box('glass', 0.02, 0.52, 0.2, x + 1.232, 2.24, s * 1.36);
    }
    // pipa gas, saringan udara dan pengarah angin di belakang kabin
    w.cyl('steel', 0.08, 0.08, 1.9, 10, x - 1.36, 2.1, 0.95).cyl('trim', 0.13, 0.13, 0.8, 10, x - 1.36, 1.5, 0.95).cyl('trim', 0.2, 0.2, 0.9, 12, x - 1.36, 1.6, -0.86);
}
function chassis(w, x0, x1, axle) {
    const L = x1 - x0, c = (x0 + x1) / 2;
    for (const s of [1, -1]) {
        w.box('frame', L, 0.24, 0.12, c, 0.86, s * 0.42);
        for (const x of axle) w.box('trim', 0.05, 0.5, 0.52, x - 0.68, 0.5, s * 1.0).add('trim', once('fender', () => fenderGeo(0.6, 0.42)), x, 0.54, s * 1.0);
        w.box('trim', 0.06, 0.26, 0.5, x0 - 0.02, 0.8, s * 0.86).box('tail', 0.05, 0.12, 0.3, x0 - 0.05, 0.84, s * 0.9).box('head', 0.05, 0.07, 0.12, x0 - 0.05, 0.72, s * 0.76);
    }
    for (let x = x0 + 0.4; x < x1; x += 1.1) w.box('frame', 0.12, 0.16, 0.8, x, 0.86, 0);
    for (const x of axle) w.cyl('trim', 0.11, 0.11, 1.9, 8, x, 0.52, 0, Math.PI / 2).cyl('trim', 0.24, 0.24, 0.3, 10, x, 0.52, 0, 0, 0, Math.PI / 2);
    w.box('steel', 0.1, 0.12, 2.3, x0 - 0.02, 0.56, 0).box('plate', 0.02, 0.11, 0.45, x0 - 0.08, 0.72, 0);
}
const sideGear = (w, x) => {
    w.cyl('steel', 0.3, 0.3, 1.1, 14, x, 0.78, 0.86, 0, 0, Math.PI / 2).box('trim', 0.05, 0.62, 0.62, x + 0.3, 0.78, 0.86).box('trim', 0.05, 0.62, 0.62, x - 0.3, 0.78, 0.86);
    w.box('trim', 0.7, 0.42, 0.42, x, 0.76, -0.92);
    for (const k of [-1, 1]) w.cyl('frame', 0.13, 0.13, 0.6, 10, x + k * 0.72, 0.72, -0.92, 0, 0, Math.PI / 2);
};

function containerParts() {
    const w = new Weld(), cx = -1.72, L = 7.75, H = 2.62, y = 2.42;
    chassis(w, -5.65, 4.6, [-4.35, -3.15]); truckCab(w, 4.38); sideGear(w, 1.3);
    w.box('crate', L - 0.1, H - 0.1, 2.3, cx, y, 0);
    // dinding bergelombang, rangka sudut, coran sudut
    for (let i = 0; i < 25; i++) for (const s of [1, -1]) w.box('crate', 0.16, H - 0.34, 0.05, cx - L / 2 + 0.24 + i * 0.303, y, s * 1.17);
    for (let i = 0; i < 13; i++) w.box('crate', 0.3, 0.03, 2.1, cx - L / 2 + 0.38 + i * 0.58, y + H / 2 - 0.04, 0);
    for (const s of [1, -1]) {
        for (const k of [1, -1]) {
            w.box('frame', L, 0.12, 0.1, cx, y + k * (H / 2 - 0.05), s * 1.17).box('frame', 0.14, H, 0.12, cx + k * (L / 2 - 0.06), y, s * 1.16);
            for (const q of [1, -1]) w.box('steel', 0.19, 0.15, 0.17, cx + k * (L / 2 - 0.07), y + q * (H / 2 - 0.05), s * 1.16);
        }
        // pintu belakang: palang kunci dan gagang
        for (const z of [0.28, 0.82]) w.cyl('steel', 0.025, 0.025, H - 0.3, 6, cx - L / 2 - 0.05, y, s * z).box('steel', 0.05, 0.04, 0.3, cx - L / 2 - 0.08, y - 0.3, s * (z - 0.1));
        for (const q of [-0.8, 0, 0.8]) w.box('trim', 0.04, 0.16, 0.08, cx - L / 2 - 0.02, y + q, s * 1.1);
    }
    w.box('trim', 0.03, H - 0.2, 0.03, cx - L / 2 - 0.03, y, 0);
    return w.done();
}

function dumpParts() {
    const w = new Weld(), M4 = new THREE.Group();
    chassis(w, -4.1, 3.0, [-2.75, -1.65]); truckCab(w, 2.75); sideGear(w, 0.5);
    // bak: lantai V, dinding miring berusuk, kanopi pelindung kabin, muatan tanah
    w.box('crate', 4.7, 0.16, 2.0, -1.55, 1.4, 0, 0, 0, -0.03);
    for (const s of [1, -1]) {
        w.box('crate', 4.8, 1.42, 0.1, -1.6, 2.1, s * 1.12, s * 0.07).box('frame', 4.9, 0.14, 0.18, -1.6, 2.82, s * 1.17).box('frame', 4.8, 0.14, 0.16, -1.6, 1.46, s * 1.08);
        for (let i = 0; i < 7; i++) w.box('crate', 0.14, 1.3, 0.12, -3.76 + i * 0.72, 2.1, s * 1.18, s * 0.07);
        w.box('frame', 0.16, 0.5, 0.16, -4.04, 1.56, s * 0.9);
    }
    w.box('crate', 0.12, 1.4, 2.24, -4.02, 2.1, 0, 0, 0, 0.08).box('crate', 0.12, 1.5, 2.24, 0.84, 2.16, 0, 0, 0, -0.1);
    for (const z of [-0.7, 0, 0.7]) w.box('frame', 0.1, 1.3, 0.14, -4.12, 2.1, z, 0, 0, 0.08);
    w.box('crate', 1.3, 0.1, 2.3, 1.42, 3.16, 0, 0, 0, 0.05).box('frame', 0.1, 0.16, 2.3, 2.04, 3.2, 0);
    w.add('load', hull(M4, null, [[1.5, 2.2, 1.02, 0.2, -1.6], [2.5, 2.1, 1.0, 0.3, -1.6], [2.86, 1.4, 0.62, 0.5, -1.7], [3.04, 0.6, 0.26, 0.6, -1.5]], null, null, 'y', 60).geometry);
    w.cyl('steel', 0.09, 0.09, 1.4, 10, -0.2, 1.24, 0, 0, 0, -0.75).cyl('frame', 0.14, 0.14, 0.8, 10, 0.1, 1.04, 0, 0, 0, -0.75);
    return w.done();
}

function busParts() {
    const w = new Weld();
    w.parts(tower([[0.36, -5.74, 5.7, 1.14, 0.24], [0.62, -5.94, 5.92, 1.21, 0.34], [1.6, -5.94, 5.95, 1.22, 0.36], [1.74, -5.94, 5.95, 1.22, 0.36], [2.68, -5.94, 5.8, 1.19, 0.38],
        [2.92, -5.94, 5.68, 1.15, 0.42], [3.12, -5.8, 5.5, 1.02, 0.5], [3.2, -5.5, 5.2, 0.8, 0.5]],
    (i, f) => i === 3 && f !== 'd' ? 'glass' : i === 0 ? 'trim' : i === 2 || i > 4 ? 'body2' : 'body', 4));
    w.box('trim', 11.2, 0.3, 1.7, 0, 0.42, 0);
    for (const s of [1, -1]) {
        for (let i = 0; i < 9; i++) w.box('body', 0.09, 1.0, 0.04, -5.2 + i * 1.22, 2.2, s * 1.2, -s * 0.03);
        for (let i = 0; i < 8; i++) w.box('trim', 1.1, 0.025, 0.03, -4.59 + i * 1.22, 2.46, s * 1.21);
        // lambung: sambungan panel, pintu bagasi, garis aksen
        for (let i = 0; i < 7; i++) if (i !== 1 && i !== 5) w.box('trim', 0.024, 0.86, 0.02, -4.8 + i * 1.5, 1.08, s * 1.222);
        w.box('trim', 7.0, 0.024, 0.02, 0, 0.7, s * 1.222).box('steel', 10.9, 0.05, 0.02, 0, 1.56, s * 1.226);
        for (const x of [-4.05, 4.18]) w.cyl('trim', 0.66, 0.66, 0.02, 20, x, 0.56, s * 1.222, Math.PI / 2).add('trim', once('busfender', () => fenderGeo(0.64, 0.05, 0.02, Math.PI - 0.02, 0.05, 11, 0)), x, 0.56, s * 1.232);
        // lampu depan bertumpuk, lampu belakang, spion bertanduk
        w.box('trim', 0.1, 0.34, 0.5, 5.89, 0.98, s * 0.86);
        for (const k of [0, 1]) w.box('head', 0.03, 0.12, 0.17, 5.95, 1.04, s * (0.76 + k * 0.2));
        w.box('accent', 0.03, 0.05, 0.36, 5.95, 0.88, s * 0.86).box('tail', 0.05, 0.5, 0.14, -5.95, 1.24, s * 0.96).box('head', 0.05, 0.1, 0.14, -5.95, 0.9, s * 0.96);
        w.cyl('trim', 0.03, 0.03, 0.62, 6, 6.0, 2.8, s * 1.08, 0, 0, -1.1).box('trim', 0.14, 0.5, 0.24, 6.18, 2.4, s * 1.14).box('glass', 0.02, 0.42, 0.19, 6.105, 2.4, s * 1.14);
    }
    // pintu penumpang di sisi kiri
    for (const [x, n] of [[4.92, 1], [0.2, 2]]) {
        w.box('trim', n * 0.62 + 0.1, 2.16, 0.05, x, 1.52, -1.212, 0.012);
        for (let i = 0; i < n; i++) w.box('glass', 0.5, 1.92, 0.05, x + (i - (n - 1) / 2) * 0.62, 1.54, -1.226, 0.012).box('steel', 0.03, 0.8, 0.05, x + (i - (n - 1) / 2) * 0.62 + 0.18, 1.5, -1.26);
    }
    w.box('trim', 0.08, 0.3, 1.9, 5.88, 2.84, 0, 0, 0, 0.1).box('trim', 0.14, 0.3, 2.2, 5.93, 0.52, 0).box('steel', 0.05, 0.04, 1.7, 5.97, 1.24, 0);
    w.box('trim', 0.03, 0.14, 0.5, 6.0, 0.56, 0).box('plate', 0.03, 0.105, 0.45, 6.006, 0.56, 0);
    for (const z of [0.3, -0.5]) w.box('trim', 0.02, 0.02, 0.9, 5.98, 1.8, z, 0.3);
    // buritan: kisi mesin
    w.box('trim', 0.04, 0.6, 1.5, -5.95, 1.04, 0).box('trim', 0.16, 0.24, 2.2, -5.95, 0.52, 0).box('plate', 0.03, 0.105, 0.45, -6.03, 0.56, 0);
    for (let i = 0; i < 6; i++) w.box('steel', 0.03, 0.03, 1.4, -5.975, 0.82 + i * 0.09, 0);
    // atap: dua mesin AC berkipas, palka darurat, rusuk
    for (const x of [-3.2, 1.8]) {
        w.parts(tower([[3.14, x - 1.1, x + 1.1, 0.8, 0.14], [3.34, x - 1.06, x + 1.04, 0.76, 0.16], [3.4, x - 0.9, x + 0.86, 0.62, 0.16]], () => 'body2', 2));
        for (const q of [-0.5, 0.5]) w.cyl('trim', 0.27, 0.27, 0.03, 14, x + q, 3.41, 0).cyl('steel', 0.07, 0.07, 0.05, 8, x + q, 3.42, 0);
    }
    for (const x of [-0.7, 4.2]) w.box('trim', 0.7, 0.05, 0.7, x, 3.22, 0).box('body2', 0.6, 0.06, 0.6, x, 3.235, 0);
    return w.done();
}

function tankerParts() {
    const w = new Weld(), cx = -1.45, y = 2.3, T = new THREE.Group();
    chassis(w, -5.0, 3.9, [-3.65, -2.55]); truckCab(w, 3.65); sideGear(w, 0.75);
    const prof = [[0, -3.34], [0.55, -3.3], [0.92, -3.18], [1.1, -2.98], [1.16, -2.76]];
    w.add('pale', lathe(T, null, [...prof, [1.16, 0], ...prof.map(p => [p[0], -p[1]]).reverse()], 24, null, null, 40).geometry, cx, y, 0, 0, 0, Math.PI / 2);
    for (const x of [-2.6, -1.3, 0, 1.3, 2.6]) w.cyl('steel', 1.185, 1.185, 0.07, 24, cx + x, y, 0, 0, 0, Math.PI / 2);
    // dudukan, titian atas berpagar, lubang isi, selang samping, tangga
    for (const x of [-2.4, 0, 2.4]) w.box('frame', 0.34, 0.6, 1.7, cx + x, 1.24, 0);
    w.box('trim', 5.9, 0.05, 0.5, cx, 3.5, 0);
    for (let i = 0; i < 12; i++) w.box('steel', 0.05, 0.03, 0.5, cx - 2.75 + i * 0.5, 3.53, 0);
    for (const x of [-1.9, 0, 1.9]) w.cyl('frame', 0.24, 0.27, 0.12, 14, cx + x, 3.54, 0.0).cyl('steel', 0.06, 0.06, 0.08, 8, cx + x, 3.62, 0.1);
    for (const s of [1, -1]) {
        w.cyl('steel', 0.07, 0.07, 5.4, 8, cx, 1.42, s * 1.06, 0, 0, Math.PI / 2).box('body', 5.6, 0.34, 0.05, cx, 1.16, s * 1.16).box('tailOff', 5.6, 0.07, 0.06, cx, 1.3, s * 1.165);
        for (const x of [-2.7, 2.7]) w.box('frame', 0.05, 0.3, 0.05, cx + x, 3.62, s * 0.27);
        w.box('steel', 0.05, 2.2, 0.05, cx - 3.46, 2.3, s * 0.22);
    }
    for (let i = 0; i < 7; i++) w.box('steel', 0.04, 0.04, 0.44, cx - 3.46, 1.4 + i * 0.3, 0);
    return w.done();
}

const BIG = { 'container-truck': [containerParts, [-4.35, -3.15], 3.95], 'dump-truck': [dumpParts, [-2.75, -1.65], 2.32], bus: [busParts, [-4.05], 4.18], 'tanker-truck': [tankerParts, [-3.65, -2.55], 3.22] };
function buildBig(type, group, M) {
    const [parts, rear, front] = BIG[type];
    mount(group, once(type, parts), M);
    if (type === 'bus') return axles(group, M, [...rear, front], 1.2, 0.52, 0.12);   // roda bus duduk di dalam lubang bodi
    axles(group, M, rear, 0.98, 0.52, 0.5); axles(group, M, [front], 1.08, 0.52, 0.3);
}

export function buildStage7RoadVehicle(type, bodyColor = PAL.gunmetal, scale = 1) {
    if (!STAGE7_EXTRA_VEHICLE_TYPES.includes(type)) return null;
    const group = new THREE.Group();
    group.name = `Stage7-${type}`;
    const M = materials(bodyColor);
    if (type === 'pickup') buildPickup(group, M); else buildBig(type, group, M);
    group.scale.setScalar(scale);
    group.userData.stage7VehicleType = type;
    group.userData.dimensionsMeters = STAGE7_ROAD_VEHICLE_SPECS[type];
    return group;
}
