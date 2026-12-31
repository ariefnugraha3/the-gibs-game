// bentuk mobil bersama: bodi berlekuk roda, kabin kaca berpilar, lampu, kisi,
// spion, gagang, sambungan pintu, pelat dan roda berpelek. semua potongan satu
// bahan dilebur jadi satu geometri dan dibagi ke setiap mobil sejenis.
// ukuran dalam meter, panjang di sumbu X (depan = +X), dasar ban di y=0.
import { PAL, skin } from '../world/palette.js';
import { hull } from './meshKit.js';
import { Weld, bend, bodyShell, cabinShell, sideSeam, topSeam, archTrim, surf, boxGeo, mount, wheelGeos } from './vehicleKit.js';

// cab: [y, setengah panjang, setengah lebar, x tengah] di kaki lalu puncak kaca
export const SHAPES = {
    sedan: {
        L: 4.6, W: 1.78, sill: 0.24, r: 0.35, w: 0.24, wheels: [1.45, -1.45], rim: 'alloy',
        deck: [[-2.3, 0.88], [-2.2, 0.98], [-1.5, 1.0], [-0.3, 0.98], [0.95, 0.955], [1.55, 0.9], [2.05, 0.8], [2.3, 0.68]],
        waist: [[-2.3, 0.76], [0, 0.7], [2.3, 0.6]],
        cab: [[0.93, 1.36, 0.83, -0.33], [1.41, 0.68, 0.65, -0.42]],
        win: [[-1.36, -0.98], [-0.92, -0.2], [-0.12, 0.86]], skyroof: [-0.62, 0.02],
        doors: [[[0.9, 0.3], [0.93, 0.62], [0.84, 0.93]], [[-0.16, 0.3], [-0.16, 0.94]], [[-0.98, 0.34], [-1.06, 0.72], [-1.16, 0.94]]],
        knob: [-0.05, -1.0], lampY: 0.68, tailY: 0.84, grille: 0.4, plate: 0.47,
    },
    suv: {
        L: 4.4, W: 1.9, sill: 0.42, r: 0.45, w: 0.28, wheels: [1.4, -1.4], rim: 'aero', gap: 0.075, crown: 0.045, nose: 0.14, tail: 0.1,
        deck: [[-2.2, 1.22], [-2.1, 1.32], [-1, 1.3], [0.9, 1.26], [1.5, 1.22], [2.0, 1.12], [2.2, 1.0]],
        waist: [[-2.2, 1.04], [0, 0.98], [2.2, 0.9]],
        cab: [[1.24, 1.64, 0.9, -0.51], [2.04, 1.14, 0.75, -0.6]],
        win: [[-2.02, -1.46], [-1.36, -0.52], [-0.44, 0.92]], skyroof: [-1.3, 0.2],
        doors: [[[0.84, 0.5], [0.88, 0.86], [0.8, 1.24]], [[-0.48, 0.5], [-0.48, 1.25]], [[-0.88, 0.56], [-1.0, 1.0], [-1.4, 1.26]]],
        knob: [-0.36, -1.28], lampY: 1.0, tailY: 1.1, grille: 0.66, plate: 0.74, clad: true, rails: 1.95,
    },
    hatch: {
        L: 4.0, W: 1.72, sill: 0.25, r: 0.33, w: 0.22, wheels: [1.25, -1.25], rim: 'alloy',
        deck: [[-2.0, 0.92], [-1.9, 1.02], [-1.2, 1.02], [0.75, 0.97], [1.35, 0.89], [1.8, 0.77], [2.0, 0.64]],
        waist: [[-2.0, 0.8], [0, 0.72], [2.0, 0.58]],
        cab: [[0.95, 1.34, 0.8, -0.5], [1.47, 0.86, 0.64, -0.68]],
        win: [[-1.68, -1.2], [-1.12, -0.42], [-0.34, 0.68]],
        doors: [[[0.72, 0.31], [0.75, 0.62], [0.66, 0.95]], [[-0.38, 0.31], [-0.38, 0.97]], [[-0.84, 0.36], [-0.94, 0.74], [-1.14, 0.98]]],
        knob: [-0.27, -1.02], lampY: 0.67, tailY: 0.92, grille: 0.4, plate: 0.5,
    },
    van: {
        L: 4.6, W: 1.76, sill: 0.28, r: 0.34, w: 0.22, wheels: [1.45, -1.45], rim: 'aero', nose: 0.13, tail: 0.07, arch: 0.045,
        deck: [[-2.3, 1.06], [-2.2, 1.12], [1.55, 1.08], [1.95, 0.98], [2.2, 0.86], [2.3, 0.72]],
        waist: [[-2.3, 0.84], [0, 0.8], [2.3, 0.64]],
        cab: [[1.05, 2.04, 0.84, -0.18], [1.84, 1.62, 0.72, -0.44]],
        win: [[-2.05, -1.42], [-1.32, -0.42], [-0.34, 0.38], [0.48, 1.5]],
        doors: [[[1.02, 0.34], [1.05, 0.7], [1.0, 1.04]], [[0.42, 0.34], [0.42, 1.05]], [[-0.9, 0.34], [-0.9, 1.06]]],
        knob: [0.55, 0.28], lampY: 0.78, tailY: 0.98, grille: 0.46, plate: 0.5,
    },
};
export const CAR_KINDS = Object.freeze(Object.keys(SHAPES));

const cache = new Map();

// muka depan/belakang: lampu, kisi, pelat, bumper mengikuti lengkung bodi
export function faceParts(w, o, B, fine = true) {
    const fx = (z) => B.noseX(z), bx = (z) => B.tailX(z), W = o.W, H = W / 2;
    w.add('head', bend(0.07, 0.036, W * 0.88, fine ? 10 : 5, z => fx(z) - 0.02), 0, o.lampY + 0.04);
    w.add('tail', bend(0.07, 0.06, W * 0.9, fine ? 10 : 5, z => bx(z) + 0.02), 0, o.tailY + 0.03);
    if (!fine) {
        w.add('trim', bend(0.06, 0.18, W * 0.62, 4, z => fx(z) - 0.015), 0, o.grille);
        return;
    }
    for (const s of [1, -1]) {
        w.add('trim', bend(0.08, 0.15, 0.42, 6, z => fx(z) - 0.034, s * H * 0.7), 0, o.lampY - 0.035);
        for (const k of [0, 1]) w.add('head', bend(0.05, 0.055, 0.14, 2, z => fx(z), s * H * (0.62 + k * 0.2)), 0, o.lampY - 0.045);
        w.add('accent', bend(0.05, 0.018, 0.34, 5, z => fx(z) + 0.004, s * H * 0.7), 0, o.lampY - 0.098);
        w.add('trim', bend(0.08, 0.1, 0.24, 4, z => fx(z) - 0.03, s * H * 0.78), 0, o.grille - 0.02);
        w.add('tail', bend(0.06, 0.13, 0.3, 5, z => bx(z) + 0.012, s * H * 0.76), 0, o.tailY - 0.04);
        w.add('trim', bend(0.03, 0.02, 0.3, 4, z => bx(z) - 0.02, s * H * 0.76), 0, o.tailY - 0.03);
    }
    // kisi bawah berbilah, bibir bumper dan pelat nomor
    w.add('trim', bend(0.08, 0.19, W * 0.56, 8, z => fx(z) - 0.03), 0, o.grille);
    for (let i = 0; i < 4; i++) w.add('steel', bend(0.03, 0.014, W * 0.54, 6, z => fx(z) + 0.002), 0, o.grille - 0.066 + i * 0.044);
    w.add('trim', bend(0.16, 0.045, W * 0.84, 10, z => fx(z) - 0.05), 0, o.sill + 0.06);
    w.add('trim', bend(0.13, 0.16, W * 0.7, 8, z => bx(z) + 0.05), 0, o.sill + 0.13);
    for (const s of [1, -1]) w.add('steel', bend(0.05, 0.03, 0.2, 2, z => bx(z) - 0.005, s * H * 0.46), 0, o.sill + 0.11);
    w.box('trim', 0.03, 0.15, 0.5, fx(0) + 0.008, o.plate, 0).box('plate', 0.03, 0.11, 0.45, fx(0) + 0.014, o.plate, 0);
    w.box('trim', 0.03, 0.15, 0.5, bx(0) - 0.008, o.plate + 0.1, 0).box('plate', 0.03, 0.11, 0.45, bx(0) - 0.014, o.plate + 0.1, 0);
}

// spion: badan sewarna cat, cermin, dan tangkai
export function mirror(w, x, y, z, k = 1) {
    const g = new THREE.Group();
    const pod = hull(g, null, [[0, 0.04 * k, 0.03 * k, 0.4], [0.05 * k, 0.07 * k, 0.062 * k, 0.4], [0.19 * k, 0.06 * k, 0.056 * k, 0.45], [0.23 * k, 0.03 * k, 0.03 * k, 0.45]], null, null, 'z').geometry;
    for (const s of [1, -1]) {
        w.add('body', pod, x, y, s * z, 0, s > 0 ? 0 : Math.PI);
        w.box('trim', 0.05 * k, 0.03 * k, 0.16 * k, x, y - 0.05 * k, s * (z - 0.02));
        w.box('glass', 0.012, 0.085 * k, 0.14 * k, x - 0.068 * k, y, s * (z + 0.12 * k));
    }
}

function build(kind, fine) {
    const o = { ...SHAPES[kind], fine }, B = bodyShell(o), C = cabinShell(o, B), w = new Weld(), H = o.W / 2;
    w.add('body', B.geo).parts(C.geos);
    // kolong gelap menutup rongga di balik lubang roda
    w.box('trim', o.L - 0.5, 0.5, o.W - 0.52, 0, o.sill + 0.27, 0);
    faceParts(w, o, B, fine);
    if (!fine) return w.done();
    const t = [];
    for (const d of o.doors) sideSeam(t, B, d);
    const lo = o.sill + 0.085, a = o.doors[0][0][0], b = o.doors[2][0][0];
    sideSeam(t, B, [[b, lo], [(a + b) / 2, lo], [a, lo]]);
    // kap mesin dan pintu bagasi
    const hx = C.f0 - 0.02, nx = B.X1 - 0.2;
    for (const s of [1, -1]) topSeam(t, B, [0, 0.33, 0.66, 1].map(k => [hx + (nx - hx) * k, s * H * (0.86 - 0.1 * k)]));
    topSeam(t, B, [-1, -0.6, 0, 0.6, 1].map(k => [nx, k * H * 0.76]));
    if (kind === 'sedan') topSeam(t, B, [-1, -0.5, 0, 0.5, 1].map(k => [C.r0 - 0.05, k * H * 0.82]));
    sideSeam(t, B, [[-o.L / 2 + 0.52, o.sill + 0.16], [-o.L / 2 + 0.42, B.top(-o.L / 2 + 0.42) - 0.12]]);
    if (o.clad) {
        archTrim(t, B, o, 0.075, 0.014);
        sideSeam(t, B, [[-0.9, o.sill + 0.07], [0, o.sill + 0.07], [0.9, o.sill + 0.07]], 0.13, 0.012);
    } else archTrim(t, B, o, 0.02, 0.005);
    w.add('trim', surf(t));
    for (const x of o.knob) for (const s of [1, -1]) {
        const y = B.top(x) - 0.13;
        w.box('steel', 0.17, 0.026, 0.03, x, y, s * (B.sideZ(x, y) + 0.012));
    }
    mirror(w, C.f0 - 0.36, B.top(C.f0) + 0.09, C.wide(B.top(C.f0) + 0.09) + 0.03);
    // penyeka kaca, sirip antena, rel atap
    const u = 0.2, wx = C.f0 + (C.f1 - C.f0) * u, wy = C.roof(wx);
    for (const z of [0.12, -0.44]) w.add('trim', boxGeo(0.02, 0.014, 0.52), wx - 0.02, wy + 0.012, z, 0.12, 0, -C.rake);
    w.box('trim', 0.2, 0.05, 0.03, C.r1 + 0.22, C.y1 + 0.06, 0, 0, 0, -0.18).box('trim', 0.26, 0.05, 0.26, C.f1 - 0.03, C.y1 + 0.03, 0);
    if (o.rails) for (const s of [1, -1]) {
        w.box('steel', o.rails, 0.035, 0.04, C.r1 + 1.12, C.y1 + 0.1, s * 0.62);
        for (const x of [0.2, 1.12, 2.04]) w.box('trim', 0.12, 0.08, 0.05, C.r1 + x, C.y1 + 0.05, s * 0.63);
    }
    return w.done();
}

// seluruh potongan sebuah bentuk per bahan: body, glass, trim, steel, head, tail, accent, plate
export function carParts(kind, fine = true) {
    const key = kind + fine;
    if (!cache.has(key)) cache.set(key, { geos: build(kind, fine), spec: SHAPES[kind] });
    return cache.get(key);
}

// cat mobil mengkilap dengan debu jalan; kaca gelap yang memantul
export const carPaint = (m) => skin(m, 'carpaint', [0.86, 0.12, 0.2, 0.8], -1);
export const carGlass = (m) => skin(m, 'carglass', [0.96, 0.1, 0, 0.15], -1);
// bahan rig tempur: selalu instance baru, karena bangkainya digosongkan per rig
export function rigMats(bodyColor, panel = PAL.steel) {
    const own = (color, tex, surf, o) => skin(lam(color, o), tex, surf, -1);
    return {
        body: own(bodyColor, 'carpaint', [0.62, 0.2, 0.25, 0.95]), panel: own(panel, 'armor', [0.5, 0.3, 0.4, 0.9]),
        ink: own(PAL.ink, -1, [0.42, 0.1, 0.1, 0.6]), steel: own(PAL.steel, 'steel', [0.66, 0.7, 0.35, 0.6]), rubber: own(PAL.rubber, 'rubber', [0.28, 0, 0, 0.8]),
        glass: own(PAL.screenBg, 'carglass', [0.96, 0.1, 0, 0.2], { emissive: PAL.techDim, emissiveIntensity: 0.08 }),
    };
}
const lam = (color, o = {}) => new THREE.MeshLambertMaterial({ color, ...o });
let common = null;
export function carMats(bodyColor, glow = 1) {
    if (!common) common = {
        glass: carGlass(lam(PAL.screenBg)), trim: skin(lam(PAL.ink), -1, [0.5, 0.05, 0.1, 0.5], -1),
        steel: skin(lam(PAL.steel), 'steel', [0.72, 0.7, 0.2, 0.4], -1), plate: skin(lam(PAL.white), -1, [0.5, 0, 0, 0.5]),
        tyre: skin(lam(PAL.rubber), 'rubber', [0.3, 0, 0, 0.7], -1),
        head: lam(PAL.white, { emissive: PAL.white, emissiveIntensity: 0.42 }), tail: lam(PAL.hazard, { emissive: PAL.hazard, emissiveIntensity: 0.55 }),
        accent: lam(PAL.tech, { emissive: PAL.tech, emissiveIntensity: 0.4 }),
        headOff: skin(lam(PAL.concrete), -1, [0.9, 0.2, 0, 0.2]), tailOff: skin(lam(0x4a1a16), -1, [0.9, 0.1, 0, 0.2]), accentOff: skin(lam(PAL.techDim), -1, [0.8, 0.1, 0, 0.2]),
    };
    const c = common;
    return { ...c, body: carPaint(lam(bodyColor)), ...(glow ? {} : { head: c.headOff, tail: c.tailOff, accent: c.accentOff }) };
}

// pasang satu mobil lengkap di `group`; mengembalikan keempat bannya
export function mountCar(group, kind, M) {
    const c = carParts(kind), o = c.spec, g = wheelGeos(o.r, o.w, o.rim), tyres = [];
    mount(group, c.geos, M);
    for (const x of o.wheels) for (const s of [1, -1]) {
        const z = s * (o.W / 2 - o.w / 2 + 0.015);
        for (const [geo, mat] of [[g.tyre, M.tyre], [g.rim, M.steel]]) {
            const m = new THREE.Mesh(geo, mat);
            m.position.set(x, o.r, z); m.rotation.y = s > 0 ? 0 : Math.PI;
            m.castShadow = true; m.receiveShadow = true;
            group.add(m); if (geo === g.tyre) tyres.push(m);
        }
    }
    group.userData.carShape = o;
    return tyres;
}

// mobil latar yang murah: M = { body, glass, trim }. ukuran asli dikali s
export function putCar(put, M, kind, x, y, z, yaw, s) {
    const c = carParts(kind, false), o = c.spec, L = carMats(0, 1), g = wheelGeos(o.r, o.w, 'plain', 8);
    const add = (geo, mat, px = 0, py = 0, pz = 0, turn = 0) => {
        const m = new THREE.Mesh(geo, mat);
        m.position.set(x + (Math.cos(yaw) * px + Math.sin(yaw) * pz) * s, y + py * s, z + (-Math.sin(yaw) * px + Math.cos(yaw) * pz) * s);
        m.rotation.y = yaw + turn; m.scale.set(s, s, s);
        m.castShadow = false; m.receiveShadow = false;
        put(m); return m;
    };
    for (const k of Object.keys(c.geos)) add(c.geos[k], M[k] || L[k]);
    for (const wx of o.wheels) for (const e of [-1, 1]) {
        const pz = e * (o.W / 2 - o.w / 2 + 0.015);
        add(g.tyre, M.trim, wx, o.r, pz, e > 0 ? 0 : Math.PI); add(g.rim, M.steel || L.steel, wx, o.r, pz, e > 0 ? 0 : Math.PI);
    }
}
