// GRD LTV-45 — kendaraan taktis hero untuk outro Stage 7 dan arena Stage 8.
// (Diganti nama 2026-08-07: nama lamanya memakai kata yang sama dengan AI musuh
// di prolog — nama AI itu TETAP, kendaraan inilah yang pindah nama.)
// Desain generik 2045 (bukan replika/merek kendaraan dunia nyata): bodi lapis
// baja bersudut, bull bar + winch, sensor atap, pintu pengemudi animatif,
// dashboard rute, dan dudukan senjata kosong. Tidak ada PointLight; seluruh
// animasi hanya mengubah transform/material yang sudah dibuat.

import { PAL, EMISSIVE_MAX } from '../world/palette.js';
import { shatterVehicle, restoreVehicle, vehicleWreckDebug } from './vehicleWreck.js';
import { makeTexture } from '../utils/textures.js';
import { batchRig } from '../utils/rigBatch.js';
import { prism } from '../utils/meshKit.js';
import { rigMats } from '../utils/carKit.js';
import { Weld, bodyShell, capGeo, fenderGeo, mount as weldTo, sideSeam, surf, tower, wheelGeos } from '../utils/vehicleKit.js';
import { hum, engLtv } from '../utils/sfx.js';

// Dimensi akhir hero vehicle dalam meter. Mesh sumber sengaja dinormalisasi
// non-uniform sekali saat build supaya seluruh detail/pintu/roda tetap satu rig.
export const TACTICAL_VEHICLE_DIMENSIONS = Object.freeze({
    length: 5.20, width: 2.20, height: 2.15,
});
const AUTHORED_DIMENSIONS = Object.freeze({ length: 6.01, width: 2.76, height: 2.84 });
const MODEL_RATIO = Object.freeze({
    x: TACTICAL_VEHICLE_DIMENSIONS.length / AUTHORED_DIMENSIONS.length,
    y: TACTICAL_VEHICLE_DIMENSIONS.height / AUTHORED_DIMENSIONS.height,
    z: TACTICAL_VEHICLE_DIMENSIONS.width / AUTHORED_DIMENSIONS.width,
});

function dashboardTexture() {
    return makeTexture(512, 160, (g, w, h) => {
        g.fillStyle = '#11130f'; g.fillRect(0, 0, w, h);
        g.strokeStyle = '#bd8b42'; g.lineWidth = 7; g.strokeRect(6, 6, w - 12, h - 12);
        g.fillStyle = '#f0dfbc'; g.textAlign = 'center'; g.textBaseline = 'middle';
        g.font = 'bold 29px "Gasalt", sans-serif'; g.fillText('CISUMDAWU', w / 2, 54);
        g.fillStyle = '#c89445'; g.font = '22px "Gasalt", sans-serif';
        g.fillText('KERTAJATI INTERNATIONAL AIRPORT', w / 2, 112);
    });
}

// Geometri daun roof hatch, dipakai bersama oleh pembangun DAN animasinya —
// dan sejak 2026-08-19 juga oleh `hatchHalfZ`, lebar bukaan tempat penembaknya
// berdiri. Itulah batas fisik yang menahan hempasan inersia avatar: Major
// Gibran harus tetap berada di dalam lubang ini.
const HATCH_LEAF_Z = 0.24, HATCH_SLIDE = 0.58, HATCH_LEAF_D = 0.46;

// Batas mekanis setir gandar depan dan kelambanannya. Dimiliki modul kendaraan,
// bukan scene: seberapa jauh rodanya BISA membelok adalah sifat kendaraannya.
const STEER_MAX = 0.52, STEER_RATE = 9;
const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);

function mk(parent, geo, mat, x, y, z, rx = 0, ry = 0, rz = 0) {
    const m = new THREE.Mesh(geo, mat);
    m.position.set(x, y, z); m.rotation.set(rx, ry, rz);
    m.castShadow = true; m.receiveShadow = true; parent.add(m); return m;
}

// Bodi lapis baja: cangkang berlubang roda, kabin meruncing, kap berkisi, pintu
// tebal berkaca, bull bar pipa, winch, rak dan jeriken. Dibangun sekali per bahan.
const SHAPE = {
    x0: -2.74, x1: 2.82, W: 2.3, sill: 0.66, r: 0.62, gap: 0.1, crown: 0.03, nose: 0.1, noseR: 0.5, tail: 0.05, tailR: 0.3, flare: 0.015, wheels: [1.72, -1.82],
    deck: [[-2.74, 1.62], [-2.6, 1.72], [-1.9, 1.74], [0.95, 1.74], [1.3, 1.73], [2.4, 1.64], [2.68, 1.56], [2.82, 1.44]], waist: [[-2.74, 1.3], [2.82, 1.22]],
};
const RAKE = 0.6435, LEAN = 0.2;
function doorParts(s) {
    const w = new Weld(), P = (x, y) => ({ x, y }), z = (q) => q * s;
    w.add('body', prism(new THREE.Group(), null, [P(0.42, -0.66), P(1.6, -0.66), P(1.6, 0.04), P(0.04, 0.04), P(0.04, -0.3)], 0.09, null, null, 0.025).geometry, 0, 0, z(0.11));
    w.box('panel', 1.1, 0.3, 0.05, 0.98, -0.36, z(0.17)).box('body', 1.54, 0.66, 0.07, 0.81, 0.39, z(-0.05), -s * LEAN);
    w.box('ink', 1.16, 0.48, 0.05, 0.84, 0.4, z(-0.012), -s * LEAN).box('glass', 1.04, 0.36, 0.05, 0.84, 0.4, z(0.004), -s * LEAN);
    w.box('steel', 0.26, 0.06, 0.05, 0.3, -0.1, z(0.18)).box('ink', 0.3, 0.12, 0.03, 0.3, -0.1, z(0.162));
    for (const y of [-0.08, -0.5]) w.cyl('steel', 0.035, 0.035, 0.2, 8, y < -0.3 ? 0.4 : 0.05, y, z(0.17));
    for (const x of [0.5, 0.98, 1.46]) for (const y of [-0.24, -0.48]) w.box('steel', 0.045, 0.045, 0.02, x, y, z(0.2));
    // spion bertangkai ganda
    w.box('steel', 0.03, 0.03, 0.26, 1.62, 0.1, z(0.12)).box('ink', 0.09, 0.32, 0.2, 1.62, 0.2, z(0.24)).box('glass', 0.02, 0.26, 0.15, 1.568, 0.2, z(0.24));
    return w.done();
}
let made = null;
function shape() {
    if (made) return made;
    const B = bodyShell(SHAPE), w = new Weld(), t = [];
    w.add('body', B.geo);
    w.parts(tower([[1.66, -2.02, 1.18, 1.06, 0.1], [1.78, -2.02, 1.1, 1.06, 0.1], [2.42, -1.92, 0.62, 0.93, 0.12], [2.54, -1.8, 0.5, 0.82, 0.14]], () => 'body', 2));
    // kaca depan terbelah berbingkai baut, jendela sudut, jendela belakang
    for (const s of [1, -1]) {
        w.box('ink', 0.05, 0.74, 0.84, 0.875, 2.115, s * 0.44, 0, 0, RAKE).box('glass', 0.05, 0.6, 0.72, 0.89, 2.125, s * 0.44, 0, 0, RAKE);
        w.box('ink', 0.02, 0.02, 0.5, 0.97, 2.03, s * 0.44, 0.1, 0, RAKE);
        for (const q of [0.08, 0.8]) for (const k of [-0.3, 0, 0.3]) w.box('steel', 0.03, 0.04, 0.04, 0.9 - k * 0.6, 2.13 + k * 0.8, s * q, 0, 0, RAKE);
        w.box('ink', 0.4, 0.44, 0.04, 0.4, 2.1, s * 1.0, -s * LEAN).box('glass', 0.28, 0.32, 0.05, 0.36, 2.12, s * 1.004, -s * LEAN);
        w.box('ink', 0.3, 0.44, 0.04, -1.72, 2.1, s * 1.0, -s * LEAN).box('glass', 0.2, 0.3, 0.05, -1.72, 2.12, s * 1.004, -s * LEAN);
        w.box('ink', 0.05, 0.4, 0.6, -1.99, 2.12, s * 0.42, 0, 0, -0.15).box('glass', 0.05, 0.28, 0.48, -2.0, 2.12, s * 0.42, 0, 0, -0.15);
        // lubang pintu gelap, spatbor tebal, pijakan pipa, pelat samping
        w.box('ink', 1.42, 0.62, 0.04, -0.62, 1.4, s * 1.14);
        for (const x of SHAPE.wheels) w.add('panel', fenderGeo(0.76, 0.4, 0.12, Math.PI - 0.12, 0.05, 9, 0.1), x, 0.62, s * 1.17);
        w.cyl('steel', 0.045, 0.045, 1.96, 8, -0.05, 0.6, s * 1.24, 0, 0, Math.PI / 2);
        for (const x of [-0.85, -0.05, 0.75]) w.box('ink', 0.09, 0.05, 0.34, x, 0.63, s * 1.08);
        w.box('ink', 0.62, 0.035, 0.24, -0.5, 0.645, s * 1.2).box('panel', 0.7, 0.44, 0.05, 0.56, 1.2, s * 1.155);
        for (const x of [0.28, 0.84]) for (const y of [1.05, 1.35]) w.box('steel', 0.045, 0.045, 0.02, x, y, s * 1.185);
        // rumah lampu dan lampu sein
        w.box('ink', 0.2, 0.3, 0.52, 2.74, 1.24, s * 0.74).box('panel', 0.3, 0.05, 0.56, 2.74, 1.415, s * 0.74);
        w.box('ink', 0.09, 0.34, 0.4, -2.74, 1.32, s * 0.84).cyl('steel', 0.055, 0.055, 0.34, 8, -2.68, 0.72, s * 0.92, 0, 0, Math.PI / 2);
        // rel atap, dudukan jeriken, antena cambuk
        w.cyl('steel', 0.03, 0.03, 1.9, 6, -0.62, 2.64, s * 0.76, 0, 0, Math.PI / 2);
        for (const x of [-1.5, -0.62, 0.26]) w.box('ink', 0.06, 0.12, 0.06, x, 2.58, s * 0.76);
        w.cyl('ink', 0.05, 0.06, 0.16, 8, -1.84, 2.52, s * 0.68).cyl('ink', 0.012, 0.018, 1.25, 5, -1.96, 3.14, s * 0.7, 0, 0, 0.18);
    }
    // muka: kisi vertikal, bibir baja, pelat pelindung kolong
    w.box('ink', 0.1, 0.34, 0.92, 2.8, 1.22, 0);
    for (let i = 0; i < 7; i++) w.box('panel', 0.05, 0.32, 0.05, 2.85, 1.22, -0.39 + i * 0.13);
    w.box('steel', 0.64, 0.1, 1.65, 2.52, 0.5, 0, 0, 0, 0.3).box('ink', 0.12, 0.2, 2.1, 2.78, 0.88, 0);
    // buritan: pintu bak, engsel, bemper, kait tarik, jeriken dan gulungan terpal
    w.box('panel', 0.06, 0.62, 1.2, -2.75, 1.24, 0).box('ink', 0.05, 0.05, 0.9, -2.79, 1.24, 0).box('steel', 0.16, 0.2, 2.1, -2.74, 0.78, 0).box('ink', 0.2, 0.14, 0.24, -2.78, 0.76, 0);
    for (const z of [-0.5, 0.5]) w.cyl('steel', 0.04, 0.04, 0.16, 8, -2.78, 1.5, z);
    for (const z of [-0.78, -0.46]) w.box('panel', 0.2, 0.46, 0.27, -2.36, 2.0, z).box('ink', 0.22, 0.05, 0.29, -2.36, 2.02, z).cyl('steel', 0.04, 0.04, 0.06, 8, -2.3, 2.25, z);
    w.cyl('ink', 0.17, 0.17, 1.0, 12, -2.38, 1.9, 0.42, Math.PI / 2).cyl('panel', 0.176, 0.176, 0.06, 12, -2.38, 1.9, 0.16, Math.PI / 2).cyl('panel', 0.176, 0.176, 0.06, 12, -2.38, 1.9, 0.68, Math.PI / 2);
    for (const x of [-1.2, 1.05]) sideSeam(t, B, [[x, 0.86], [x, 1.66]]);
    w.add('ink', surf(t));
    const u = new Weld();
    // sasis, gardan, pegas, poros penggerak
    u.box('ink', 5.2, 0.34, 1.5, 0, 0.84, 0);
    for (const x of SHAPE.wheels) {
        u.cyl('steel', 0.09, 0.09, 2.1, 8, x, 0.62, 0, Math.PI / 2).cyl('ink', 0.2, 0.2, 0.34, 10, x, 0.62, 0, 0, 0, Math.PI / 2);
        for (const s of [1, -1]) u.cyl('steel', 0.09, 0.09, 0.42, 8, x, 0.86, s * 0.72);
    }
    u.cyl('steel', 0.06, 0.06, 3.3, 8, -0.05, 0.62, 0, 0, 0, Math.PI / 2);
    // kap mesin terpisah: kisi pembuangan, gagang, lekuk tengah
    const h = new Weld().add('body', capGeo(B, 1.24, 2.62, 0.8, 0.05, 1.93, 1.66));
    for (const s of [1, -1]) {
        h.box('ink', 0.5, 0.03, 0.34, -0.12, 0.13, s * 0.42, 0, 0, -0.085);
        for (let i = 0; i < 5; i++) h.box('panel', 0.05, 0.05, 0.32, -0.32 + i * 0.1, 0.165 - i * 0.0085, s * 0.42, 0, 0, 0.5);
        h.box('steel', 0.12, 0.05, 0.05, 0.56, 0.06, s * 0.74);
    }
    h.box('panel', 1.1, 0.03, 0.22, -0.02, 0.135, 0, 0, 0, -0.085);
    // bull bar pipa, winch bertali, kait merah
    const r = new Weld();
    for (const y of [0.78, 1.1, 1.42]) r.cyl('steel', 0.05, 0.05, y > 1.3 ? 1.5 : 2.3, 10, y > 1.3 ? 0.04 : 0.06, y, 0, Math.PI / 2);
    for (const s of [1, -1]) {
        r.box('ink', 0.12, 0.86, 0.09, 0, 1.0, s * 0.5).cyl('steel', 0.045, 0.045, 0.5, 8, 0.02, 1.26, s * 0.92, -s * 0.72).box('ink', 0.26, 0.16, 0.12, -0.1, 0.8, s * 0.72);
        r.cyl('hot', 0.07, 0.07, 0.05, 10, 0.12, 0.62, s * 0.78, Math.PI / 2).box('ink', 0.12, 0.5, 0.1, 0.05, 0.94, s * 1.14);
    }
    r.box('ink', 0.26, 0.3, 0.9, -0.08, 0.84, 0).cyl('steel', 0.12, 0.12, 0.62, 12, 0.02, 0.86, 0, Math.PI / 2);
    for (let i = 0; i < 6; i++) r.cyl('ink', 0.128, 0.128, 0.03, 12, 0.02, 0.86, -0.25 + i * 0.1, Math.PI / 2);
    // sensor berputar, cincin senapan berperisai rendah, daun palka berusuk
    const q = new Weld().cyl('ink', 0.24, 0.3, 0.14, 14).cyl('steel', 0.2, 0.2, 0.06, 14, 0, 0.1, 0).box('ink', 0.34, 0.24, 0.36, 0, 0.24, 0).box('panel', 0.3, 0.04, 0.4, -0.02, 0.38, 0);
    q.cyl('glass', 0.075, 0.075, 0.04, 12, 0.18, 0.27, -0.08, 0, 0, Math.PI / 2).cyl('amber', 0.05, 0.05, 0.04, 10, 0.18, 0.25, 0.1, 0, 0, Math.PI / 2);
    const g = new Weld().add('steel', surfRing(0.5, 0.42, 0.2)).add('ink', surfRing(0.45, 0.36, 0.1), 0, 0.14, 0);
    for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6; g.box('steel', 0.04, 0.05, 0.04, Math.cos(a) * 0.47, 0.12, Math.sin(a) * 0.47); }
    const leaf = new Weld().box('body', 0.78, 0.09, HATCH_LEAF_D);
    leaf.box('panel', 0.6, 0.03, 0.05, 0, 0.055, -0.1).box('panel', 0.6, 0.03, 0.05, 0, 0.055, 0.1).box('steel', 0.18, 0.05, 0.04, 0, 0.07, 0);
    const head = new Weld(), tail = new Weld();
    for (const z of [-0.12, 0.12]) head.cyl('l', 0.095, 0.095, 0.06, 14, 0, 0, z, 0, 0, Math.PI / 2);
    head.box('l', 0.05, 0.03, 0.44, 0, 0.125, 0);
    for (const y of [-0.09, 0.03]) tail.cyl('l', 0.055, 0.055, 0.05, 12, 0, y, 0.07, 0, 0, Math.PI / 2);
    tail.box('l', 0.04, 0.26, 0.07, 0, 0, -0.1);
    return made = {
        body: w.done(), under: u.done(), hood: h.done(), ram: r.done(), sensor: q.done(), ring: g.done(), leaf: leaf.done(),
        door: doorParts(1), door2: doorParts(-1), head: head.done().l, tail: tail.done().l, wheel: wheelGeos(0.62, 0.42, 'field', 14),
    };
}
// cincin pipih berlubang (dudukan senapan)
function surfRing(r1, r0, h) {
    const flat = new THREE.CylinderGeometry(r1, r1, h, 20);
    if (!flat.attributes) return flat;
    const t = [], N = 20, P = (i, r, y) => new THREE.Vector3(Math.cos(i / N * Math.PI * 2) * r, y, Math.sin(i / N * Math.PI * 2) * r), H = h / 2;
    for (let i = 0; i < N; i++) for (const [a, b, c, d] of [[[r1, -H], [r1, H]], [[r1, H], [r0, H]], [[r0, H], [r0, -H]]].map(([p, q]) => [P(i, ...p), P(i, ...q), P(i + 1, ...q), P(i + 1, ...p)])) t.push(a, b, c, a, c, d);
    return surf(t, 40);
}

/**
 * Hero vehicle. Model lokal memanjang di X (depan = +X), dasar ban y=0.
 * @param {number} scale skala dunia (default 7 unit per meter)
 * @param {number|null} bodyColor warna cat PAL, null = PAL.gunmetal
 */
export function buildTacticalVehicleMesh(scale = 7, bodyColor = null) {
    const group = new THREE.Group(); group.name = 'GrdLTV45';
    const M = {
        ...rigMats(bodyColor ?? PAL.gunmetal),
        hot: new THREE.MeshLambertMaterial({ color: PAL.hazard }),
        // Lampu tanpa PointLight: emissive dinyalakan oleh update visual.
        head: new THREE.MeshLambertMaterial({ color: PAL.white, emissive: PAL.white, emissiveIntensity: 0 }),
        tail: new THREE.MeshLambertMaterial({ color: PAL.hazard, emissive: PAL.hazard, emissiveIntensity: 0 }),
        amber: new THREE.MeshLambertMaterial({ color: PAL.amberDim, emissive: PAL.amber, emissiveIntensity: 0 }),
        dash: new THREE.MeshLambertMaterial({ color: PAL.screenBg, emissive: PAL.techDim, emissiveIntensity: 0, map: dashboardTexture() }),
    };
    const G = shape(), sub = (x, y, z, geos) => { const g = new THREE.Group(); g.position.set(x, y, z); group.add(g); if (geos) weldTo(g, geos, M); return g; };
    weldTo(group, G.under, M); weldTo(group, G.body, M); weldTo(group, G.hood, M, 1.93, 1.66, 0);
    const ram = sub(3.03, 0, 0, G.ram);
    const headlights = [-0.74, 0.74].map(z => mk(group, G.head, M.head, 2.86, 1.24, z));
    const taillights = [-0.84, 0.84].map(z => mk(group, G.tail, M.tail, -2.8, 1.32, z));

    // Sensor pod dan dudukan senjata kosong (tidak ada senjata/boss mechanic).
    const sensor = sub(0.25, 2.58, 0, G.sensor), mount = sub(-0.62, 2.6, 0, G.ring);
    // Roof hatch tempur Stage 8. Dua daun bergeser ke sisi kabin; gunnerMount
    // adalah anchor publik tempat scene menaruh pivot logika/pose Major.
    const roofHatch = sub(-0.62, 2.57, 0);
    const hatchLeaves = [-HATCH_LEAF_Z, HATCH_LEAF_Z].map(z => {
        const m = weldTo(roofHatch, { body: G.leaf.body }, M, 0, 0.11, z).body;
        for (const k of ['panel', 'steel']) weldTo(m, { [k]: G.leaf[k] }, M);
        return m;
    });
    const gunnerMount = new THREE.Object3D(); gunnerMount.position.set(-0.62, 2.72, 0); group.add(gunnerMount);

    // Pintu pengemudi sisi +Z memakai pivot engsel belakang; sisi -Z kembarannya.
    const driverDoor = sub(-1.48, 1.72, 1.08, G.door);
    sub(-1.48, 1.72, -1.08, G.door2);
    // Dashboard berada di kabin dan terlihat saat pintu terbuka/camera close-up.
    const dashboard = mk(group, new THREE.BoxGeometry(0.08, 0.58, 1.30), M.dash,
        0.58, 1.87, 0, 0, 0, 0.30);

    // Roda besar, poros Z, menapak y=0. Porosnya dipanggang di GEOMETRI, jadi
    // `rotation.z` bebas dipakai sebagai gelinding — dan `rotation.y` bebas
    // dipakai sebagai KEMUDI. Urutan Euler XYZ menyusunnya Ry*Rz: rodanya
    // berputar pada porosnya sendiri lebih dulu, lalu seluruh rakitan
    // dibelokkan. Itulah urutan yang benar untuk roda yang dikemudikan.
    // Pelek dua muka menjadi ANAK ban, jadi ikut menggelinding dan berbelok.
    const wheels = [], steerWheels = [], FRONT_AXLE_X = 1.72;
    for (const x of [-1.82, FRONT_AXLE_X]) for (const z of [-1.17, 1.17]) {
        const tyre = mk(group, G.wheel.tyre, M.rubber, x, 0.62, z);
        mk(tyre, G.wheel.rim, M.steel, 0, 0, 0, 0, z > 0 ? 0 : Math.PI);
        wheels.push(tyre);
        if (x === FRONT_AXLE_X) steerWheels.push(tyre);
    }

    const scaleX = scale * MODEL_RATIO.x;
    const scaleY = scale * MODEL_RATIO.y;
    const scaleZ = scale * MODEL_RATIO.z;
    group.scale.set(scaleX, scaleY, scaleZ);
    const vehicle = {
        group, wheels, steerWheels, driverDoor, headlights, taillights, dashboard, barrierRam: ram,
        sensor, mount, roofHatch, hatchLeaves, gunnerMount, materials: M,
        wheelPhase: 0, doorOpen: 0, hatchOpen: 0, engineOn: false, steer: 0,
        speed: 0, baseY: 0, scale, scaleX, scaleY, scaleZ,
        dimensionsMeters: TACTICAL_VEHICLE_DIMENSIONS,
        dimensionsWorld: {
            length: TACTICAL_VEHICLE_DIMENSIONS.length * scale,
            width: TACTICAL_VEHICLE_DIMENSIONS.width * scale,
            height: TACTICAL_VEHICLE_DIMENSIONS.height * scale,
        },
        // Pose lama 10,2 unit mengikuti tinggi mesh lama; pertahankan rasio
        // tubuh terhadap roof hatch setelah tinggi kendaraan dinormalisasi.
        gunnerPoseHeight: 10.2 * MODEL_RATIO.y,
        // Setengah lebar BUKAAN hatch dalam satuan dunia: tepi DALAM daun yang
        // sudah tergeser penuh. Scene meneruskannya ke rig avatar sebagai batas
        // hempasan inersia (2026-08-19, permintaan user "agar major gibran masih
        // tetap berada di area lubang di atas mobil").
        hatchHalfZ: (HATCH_LEAF_Z + HATCH_SLIDE - HATCH_LEAF_D / 2) * scaleZ,
    };
    group.userData.tacticalVehicle = vehicle;
    resetTacticalVehicleVisual(vehicle);
    batchRig(group, { key: 'grd-ltv45', margin: 1.6 });
    return vehicle;
}

// ===== HANCUR BERKEPING-KEPING ==========================================
// 2026-08-18, permintaan user: "buat agar saat player mati, mobil GRD LTV-45
// meledak dan hancur berkeping-keping."
//
// Perilakunya SENDIRI hidup di entities/vehicleWreck.js, dipakai bersama dengan
// carrier Raven-K dan pengangkut barel VULTURE-B (permintaan lanjutan user hari
// yang sama: "mobil yang dikendarai musuh juga hancur berkeping-keping").
// Modul ini hanya menyebutkan APA yang khas kendaraan ini: bagian mana yang
// benar-benar terlepas, dan bagian mana yang haram disentuh.
export function wreckTacticalVehicle(vehicle) {
    if (!vehicle || vehicle.wrecked) return false;
    const done = shatterVehicle(vehicle, {
        // Yang benar-benar TERLEPAS; sisanya (pelat bodi) hanya terpuntir.
        loose: [vehicle.driverDoor, vehicle.sensor, vehicle.mount,
            vehicle.roofHatch, vehicle.barrierRam, ...vehicle.wheels],
        // `gunnerMount` DILEWATI: itu jangkar pose avatar, bukan bagian bodi —
        // menggesernya akan memindahkan tubuh Major Gibran yang justru sedang
        // dianimasikan sekarat di atasnya.
        skip: [vehicle.gunnerMount],
    });
    vehicle.wrecked = done;
    return done;
}

export function resetTacticalVehicleVisual(vehicle) {
    if (!vehicle) return;
    if (vehicle.wrecked) { restoreVehicle(vehicle); vehicle.wrecked = false; }
    vehicle.wheelPhase = 0; vehicle.doorOpen = 0; vehicle.hatchOpen = 0;
    vehicle.engineOn = false; vehicle.speed = 0; vehicle.steer = 0;
    for (const w of vehicle.steerWheels || []) w.rotation.y = 0;
    vehicle.driverDoor.rotation.y = 0;
    if (vehicle.hatchLeaves) {
        vehicle.hatchLeaves[0].position.z = -HATCH_LEAF_Z;
        vehicle.hatchLeaves[1].position.z = HATCH_LEAF_Z;
    }
    for (const w of vehicle.wheels) w.rotation.z = 0;
    vehicle.materials.head.emissiveIntensity = 0;
    vehicle.materials.tail.emissiveIntensity = 0;
    vehicle.materials.amber.emissiveIntensity = 0;
    vehicle.materials.dash.emissiveIntensity = 0;
    vehicle.group.position.y = vehicle.baseY || 0;
}

export function updateTacticalVehicleVisual(vehicle, dt, state = {}) {
    if (!vehicle) return;
    // Bangkai DIBEKUKAN: tak ada roda berputar, lampu menyala, atau sensor
    // berputar pada kendaraan yang sudah hancur (pola yang sama dengan
    // `updateSpawnMachine` pada rig mati).
    if (vehicle.wrecked) return;
    const doorTarget = Math.max(0, Math.min(1, Number(state.doorOpen ?? vehicle.doorOpen)));
    vehicle.doorOpen += (doorTarget - vehicle.doorOpen) * Math.min(1, dt * 5.5);
    const e = vehicle.doorOpen * vehicle.doorOpen * (3 - 2 * vehicle.doorOpen);
    vehicle.driverDoor.rotation.y = -1.18 * e;

    const hatchTarget = Math.max(0, Math.min(1, Number(state.hatchOpen ?? vehicle.hatchOpen)));
    vehicle.hatchOpen += (hatchTarget - vehicle.hatchOpen) * Math.min(1, dt * 6.5);
    const he = vehicle.hatchOpen * vehicle.hatchOpen * (3 - 2 * vehicle.hatchOpen);
    if (vehicle.hatchLeaves) {
        vehicle.hatchLeaves[0].position.z = -HATCH_LEAF_Z - he * HATCH_SLIDE;
        vehicle.hatchLeaves[1].position.z = HATCH_LEAF_Z + he * HATCH_SLIDE;
    }

    vehicle.engineOn = state.engineOn == null ? vehicle.engineOn : !!state.engineOn;
    vehicle.speed = Number.isFinite(state.speed) ? Math.max(0, state.speed) : vehicle.speed;
    vehicle.wheelPhase += dt * vehicle.speed * 0.12;
    for (const w of vehicle.wheels) w.rotation.z = -vehicle.wheelPhase;
    // KEMUDI GANDAR DEPAN. `state.steer` datang dalam RADIAN karena hanya scene
    // yang tahu laju maju vs laju menyampingnya; modul ini yang memiliki BATAS
    // MEKANISNYA dan kelambanan setirnya.
    const steerWant = clamp(Number(state.steer) || 0, -STEER_MAX, STEER_MAX);
    vehicle.steer += (steerWant - vehicle.steer) * Math.min(1, dt * STEER_RATE);
    for (const w of vehicle.steerWheels || []) w.rotation.y = vehicle.steer;

    if (vehicle.engineOn && dt > 0) hum('ltv', engLtv, vehicle.group.position, 0.55, 0.62 + Math.min(0.7, vehicle.speed / 170));
    const on = vehicle.engineOn ? 1 : 0;
    vehicle.materials.head.emissiveIntensity = EMISSIVE_MAX * 0.94 * on;
    vehicle.materials.tail.emissiveIntensity = EMISSIVE_MAX * 0.70 * on;
    vehicle.materials.amber.emissiveIntensity = EMISSIVE_MAX * (0.35 + Math.sin(vehicle.wheelPhase * 0.35) * 0.12) * on;
    vehicle.materials.dash.emissiveIntensity = EMISSIVE_MAX * 0.62 * on;
    vehicle.sensor.rotation.y += dt * (vehicle.engineOn ? 0.85 : 0.12);
    vehicle.group.position.y = (vehicle.baseY || 0) + (vehicle.engineOn ? Math.sin(vehicle.wheelPhase * 0.7) * 0.08 : 0);
}

export function tacticalVehicleDebug(vehicle) {
    return {
        built: !!vehicle,
        // Sidik jari pose SELURUH keping + warna catnya: dipakai smoke untuk
        // membuktikan bangkainya benar-benar berhamburan lalu PULIH PERSIS.
        wrecked: !!vehicle?.wrecked,
        wreckParts: vehicleWreckDebug(vehicle).shards,
        wreckTilt: vehicleWreckDebug(vehicle).tilt,
        poseSum: vehicleWreckDebug(vehicle).poseSum,
        parts: vehicleWreckDebug(vehicle).parts,
        bodyHex: vehicle ? vehicle.materials.body.color.getHex() : 0,
        wheels: vehicle?.wheels?.length || 0,
        doorOpen: vehicle?.doorOpen || 0,
        hatchOpen: vehicle?.hatchOpen || 0,
        dimensionsMeters: vehicle?.dimensionsMeters ? { ...vehicle.dimensionsMeters } : null,
        dimensionsWorld: vehicle?.dimensionsWorld ? { ...vehicle.dimensionsWorld } : null,
        doorYaw: vehicle?.driverDoor?.rotation?.y || 0,
        hatchHalfZ: vehicle?.hatchHalfZ || 0,
        engineOn: !!vehicle?.engineOn,
        wheelPhase: vehicle?.wheelPhase || 0,
        speed: vehicle?.speed || 0,
        steer: vehicle?.steer || 0, steerMax: STEER_MAX,
        steerWheelYaw: vehicle?.steerWheels?.[0]?.rotation?.y || 0,
        fixedWheelYaw: vehicle?.wheels?.[0]?.rotation?.y || 0,
        lights: vehicle ? {
            head: vehicle.materials.head.emissiveIntensity,
            tail: vehicle.materials.tail.emissiveIntensity,
            dash: vehicle.materials.dash.emissiveIntensity,
        } : { head: 0, tail: 0, dash: 0 },
        position: vehicle ? {
            x: vehicle.group.position.x, y: vehicle.group.position.y, z: vehicle.group.position.z,
        } : null,
    };
}
