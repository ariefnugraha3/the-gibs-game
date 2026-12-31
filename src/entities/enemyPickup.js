// N.U.S.A. RAVEN-K — pickup bak terbuka futuristis untuk pengejar Stage 8.
// Entity visual saja: tiga robot penumpang tetap entity robot standar dan
// ditempel scene ke passengerOffsets. Chassis sengaja tidak mempunyai HP.

import { PAL, EMISSIVE_MAX } from '../world/palette.js';
import { shatterVehicle, restoreVehicle, vehicleWreckDebug } from './vehicleWreck.js';
import { batchRig } from '../utils/rigBatch.js';
import { prism } from '../utils/meshKit.js';
import { rigMats } from '../utils/carKit.js';
import { Weld, bodyShell, capGeo, fenderGeo, mount, tower, wheelGeos } from '../utils/vehicleKit.js';
import { hum, engPickup } from '../utils/sfx.js';

// Carrier juga harus muat di lajur 2,5 m. Sedikit lebih lebar dari GRD LTV-45
// untuk ruang tiga rider, tetapi masih menyisakan clearance terhadap marka.
export const ENEMY_PICKUP_DIMENSIONS = Object.freeze({
    length: 5.15, width: 2.30, height: 2.25,
});
const AUTHORED_DIMENSIONS = Object.freeze({ length: 5.88, width: 2.88, height: 3.08 });
const MODEL_RATIO = Object.freeze({
    x: ENEMY_PICKUP_DIMENSIONS.length / AUTHORED_DIMENSIONS.length,
    y: ENEMY_PICKUP_DIMENSIONS.height / AUTHORED_DIMENSIONS.height,
    z: ENEMY_PICKUP_DIMENSIONS.width / AUTHORED_DIMENSIONS.width,
});

function mk(parent, geo, mat, x, y, z, rx = 0, ry = 0, rz = 0) {
    const m = new THREE.Mesh(geo, mat);
    m.position.set(x, y, z); m.rotation.set(rx, ry, rz);
    m.castShadow = true; m.receiveShadow = true; parent.add(m); return m;
}

const SHAPE = {
    x0: -2.94, x1: 2.92, W: 2.3, sill: 0.62, r: 0.65, gap: 0.1, crown: 0.02, nose: 0.16, noseR: 0.7, tail: 0.05, tailR: 0.3, flare: 0.02, wheels: [1.92, -2.0],
    deck: [[-2.94, 1.38], [-2.84, 1.5], [0.06, 1.52], [0.2, 1.74], [1.6, 1.74], [2.5, 1.6], [2.8, 1.46], [2.92, 1.3]], waist: [[-2.94, 1.14], [2.92, 1.1]],
};
let made = null;
// Kabin pahat bercelah kaca sempit, kap berlapis, bak berpelat, sangkar pipa,
// ram bersudut dan lampu celah merah: terbaca sebagai mesin N.U.S.A., bukan pikap warga.
function shape() {
    if (made) return made;
    const B = bodyShell(SHAPE), P = (x, y) => ({ x, y }), hold = new THREE.Group(), w = new Weld();
    const plate = (pts, d, b = 0.02) => prism(hold, null, pts.map(p => P(p[0], p[1])), d, null, null, b).geometry;
    w.add('armor', B.geo);
    w.parts(tower([[1.66, 0.1, 1.74, 1.04, 0.1], [1.78, 0.1, 1.68, 1.04, 0.1], [2.24, 0.16, 1.24, 0.92, 0.12], [2.36, 0.28, 1.06, 0.78, 0.14]], () => 'armor', 1, 24));
    // kaca celah berpelindung, garis pandang merah, kisi muka
    w.box('dark', 0.05, 0.52, 1.72, 1.475, 2.02, 0, 0, 0, 0.76).box('glass', 0.05, 0.34, 1.56, 1.49, 2.03, 0, 0, 0, 0.76);
    for (const z of [-0.4, 0, 0.4]) w.box('armor', 0.05, 0.5, 0.06, 1.505, 2.035, z, 0, 0, 0.76);
    w.box('dark', 0.1, 0.3, 1.0, 2.9, 1.12, 0);
    for (let i = 0; i < 5; i++) w.box('steel', 0.05, 0.03, 0.96, 2.95, 1.01 + i * 0.055, 0, 0, 0, 0.5);
    for (const s of [1, -1]) {
        w.box('dark', 0.98, 0.32, 0.04, 0.72, 2.02, s * 0.99, -s * 0.25).box('glass', 0.8, 0.2, 0.05, 0.7, 2.03, s * 0.996, -s * 0.25);
        w.add('armor', plate([[-0.5, -0.36], [0.42, -0.36], [0.52, 0], [0.42, 0.3], [-0.5, 0.3]], 0.07), 0.62, 1.32, s * 1.17).box('steel', 0.2, 0.05, 0.05, 0.36, 1.44, s * 1.22);
        for (const x of SHAPE.wheels) w.add('dark', fenderGeo(0.8, 0.34, 0.16, Math.PI - 0.16, 0.05, 7, 0.1), x, 0.65, s * 1.2);
        // pelat rok bergaris bahaya, pipa buang samping, spion tajam
        w.box('dark', 1.9, 0.26, 0.07, -0.04, 0.72, s * 1.2).box('hazard', 1.7, 0.05, 0.03, -0.04, 0.82, s * 1.235);
        w.cyl('steel', 0.06, 0.06, 1.3, 10, -0.5, 1.0, s * 1.23, 0, 0, Math.PI / 2).cyl('dark', 0.08, 0.07, 0.24, 10, -1.12, 1.0, s * 1.23, 0, 0, Math.PI / 2);
        w.box('dark', 0.05, 0.05, 0.24, 1.42, 1.84, s * 1.12).box('armor', 0.12, 0.18, 0.2, 1.42, 1.9, s * 1.24);
        w.box('dark', 0.12, 0.3, 0.42, 2.76, 1.36, s * 0.74, 0, s * 0.18).box('hazard', 0.05, 0.12, 0.34, -2.95, 1.2, s * 0.86).box('dark', 0.08, 0.2, 0.44, -2.92, 1.2, s * 0.86);
        // rusuk dan pengait di dalam bak
        for (const x of [-2.4, -1.5, -0.6]) w.box('steel', 0.08, 0.5, 0.05, x, 1.94, s * 0.93);
    }
    // lantai bak berusuk, dinding depan bak, atap berkisi
    w.box('steel', 2.72, 0.1, 1.94, -1.27, 1.6, 0).box('armor', 0.1, 0.66, 1.94, 0.1, 1.9, 0);
    for (let i = 0; i < 8; i++) w.box('dark', 2.6, 0.03, 0.06, -1.27, 1.66, -0.84 + i * 0.24);
    w.box('dark', 0.5, 0.05, 0.9, 0.66, 2.38, 0).box('dark', 0.1, 0.12, 1.1, 1.02, 2.4, 0);
    for (const z of [-0.36, -0.12, 0.12, 0.36]) w.box('steel', 0.04, 0.07, 0.16, 1.075, 2.4, z);
    w.box('dark', 5.3, 0.3, 1.5, 0, 0.82, 0).box('steel', 0.16, 0.18, 2.0, -2.94, 0.78, 0).box('dark', 0.05, 0.22, 0.9, -2.96, 1.16, 0);
    for (const x of SHAPE.wheels) w.cyl('steel', 0.09, 0.09, 2.2, 8, x, 0.65, 0, Math.PI / 2).cyl('dark', 0.2, 0.2, 0.34, 10, x, 0.65, 0, 0, 0, Math.PI / 2);
    // dinding bak: pelat tekuk bergaris
    const side = new Weld().add('armor', plate([[-1.44, -0.36], [1.42, -0.36], [1.42, 0.2], [1.24, 0.36], [-1.3, 0.36], [-1.44, 0.22]], 0.11, 0.03));
    side.box('steel', 2.5, 0.05, 0.16, -0.03, 0.375, 0);
    for (let i = 0; i < 5; i++) side.box('dark', 0.07, 0.6, 0.15, -1.2 + i * 0.6, -0.02, 0);
    for (const x of [-0.9, -0.3, 0.3, 0.9]) side.box('hazard', 0.3, 0.08, 0.135, x, 0.18, 0, 0, 0, 0.5);
    const gate = new Weld().add('armor', plate([[-1.0, -0.36], [1.0, -0.36], [1.0, 0.22], [0.86, 0.36], [-0.86, 0.36], [-1.0, 0.22]], 0.11, 0.03), 0, 0, 0, 0, Math.PI / 2);
    gate.box('hazard', 0.135, 0.1, 1.5, 0, 0.08, 0).box('steel', 0.15, 0.06, 0.4, -0.02, -0.14, 0);
    // sangkar pipa
    const cage = new Weld();
    for (const z of [-0.86, 0.86]) {
        for (const x of [-2.28, -0.25]) cage.cyl('steel', 0.05, 0.05, 1.42, 8, x, 2.34, z);
        cage.cyl('steel', 0.05, 0.05, 2.14, 8, -1.27, 3.03, z, 0, 0, Math.PI / 2).cyl('steel', 0.035, 0.035, 0.95, 6, 0.08, 2.72, z, 0, 0, 0.72);
    }
    cage.cyl('steel', 0.05, 0.05, 1.72, 8, -0.25, 3.03, 0, Math.PI / 2);
    for (const z of [-0.5, 0.5]) cage.box('dark', 0.12, 0.14, 0.24, -0.18, 3.0, z);
    // ram bersudut dengan gigi baja
    const ram = new Weld().add('steel', plate([[-0.12, -0.42], [0.1, -0.3], [0.16, 0.1], [-0.02, 0.4], [-0.12, 0.4]], 2.5, 0.03));
    for (let i = 0; i < 6; i++) ram.box('dark', 0.1, 0.5, 0.07, 0.1, -0.06, -1.05 + i * 0.42);
    for (const z of [-0.84, -0.28, 0.28, 0.84]) ram.box('hazard', 0.05, 0.12, 0.24, 0.13, 0.06, z, 0, 0, -0.1);
    const hood = new Weld().add('armor', capGeo(B, 1.78, 2.72, 0.78, 0.06, 2.25, 1.64, 0.8));
    for (const s of [1, -1]) hood.box('dark', 0.44, 0.04, 0.2, -0.06, 0.09, s * 0.36, 0, 0, -0.16).box('steel', 0.4, 0.05, 0.03, -0.06, 0.11, s * 0.36, 0, 0, -0.16);
    const lamp = new Weld().box('lamp', 0.05, 0.07, 0.4, 0, 0.05, 0).box('lamp', 0.05, 0.05, 0.24, 0, -0.07, 0);
    return made = { body: w.done(), side: side.done(), gate: gate.done(), cage: cage.done(), ram: ram.done(), hood: hood.done(), lamp: lamp.done(), wheel: wheelGeos(0.65, 0.42, 'field', 14) };
}

export function buildEnemyPickupMesh(scale = 7) {
    const group = new THREE.Group(); group.name = 'NUSA-Raven-K';
    const R = rigMats(PAL.gunmetal);
    const M = {
        armor: R.body, dark: R.ink, steel: R.steel, rubber: R.rubber, glass: R.glass,
        hazard: new THREE.MeshLambertMaterial({ color: PAL.hazard }),
        lamp: new THREE.MeshLambertMaterial({ color: PAL.hazard, emissive: PAL.hazard,
            emissiveIntensity: 0 }),
    };
    const G = shape();
    mount(group, G.body, M);
    mount(group, G.side, M, -1.27, 1.94, -1.05); mount(group, G.side, M, -1.27, 1.94, 1.05);
    mount(group, G.gate, M, -2.76, 1.94, 0); mount(group, G.cage, M); mount(group, G.hood, M, 2.25, 1.64, 0);
    mount(group, G.ram, M, 3.06, 1.0, 0);
    for (const s of [-1, 1]) mount(group, G.lamp, M, 2.83, 1.37, s * 0.73);

    // Poros roda dipanggang di geometri; pelek anak ban supaya ikut berputar.
    const wheels = [];
    for (const x of [-2.0, 1.92]) for (const z of [-1.2, 1.2]) {
        const tyre = mk(group, G.wheel.tyre, M.rubber, x, 0.65, z);
        mk(tyre, G.wheel.rim, M.steel, 0, 0, 0, 0, z > 0 ? 0 : Math.PI);
        wheels.push(tyre);
    }

    // Ofset meter lokal; Stage 8 mengalikannya dengan scale dan menempelkan
    // robot biasa. Dua robot mengapit bak, satu berdiri di tengah belakang.
    const passengerOffsets = Object.freeze([
        Object.freeze({ x: -0.72, y: 1.62, z: -0.63 }),
        Object.freeze({ x: -0.72, y: 1.62, z: 0.63 }),
        Object.freeze({ x: -1.92, y: 1.62, z: 0 }),
    ]);

    const scaleX = scale * MODEL_RATIO.x;
    const scaleY = scale * MODEL_RATIO.y;
    const scaleZ = scale * MODEL_RATIO.z;
    group.scale.set(scaleX, scaleY, scaleZ);
    const pickup = {
        group, wheels, materials: M, passengerOffsets, scale, scaleX, scaleY, scaleZ,
        dimensionsMeters: ENEMY_PICKUP_DIMENSIONS,
        dimensionsWorld: {
            length: ENEMY_PICKUP_DIMENSIONS.length * scale,
            width: ENEMY_PICKUP_DIMENSIONS.width * scale,
            height: ENEMY_PICKUP_DIMENSIONS.height * scale,
        },
        active: false, wreck: false, wheelPhase: 0, speed: 0, wreckT: 0,
        passengers: [], lane: 0, eventIndex: -1,
        entrySide: '', entryX: 0, entryViewEdgeX: 0, targetX: 0,
    };
    group.userData.enemyPickup = pickup;
    resetEnemyPickupVisual(pickup);
    batchRig(group, { key: 'enemy-pickup', margin: 1.6 });
    return pickup;
}

// HANCUR BERKEPING-KEPING (2026-08-18, permintaan user "buat agar mobil yang
// dikendarai musuh juga hancur berkeping-keping"). Sistemnya sama persis dengan
// GRD LTV-45 milik player — entities/vehicleWreck.js — jadi kendaraan musuh
// tidak punya versi bangkainya sendiri. Yang khas carrier ini hanya daftar
// bagian yang benar-benar terlepas: roda dan bak belakangnya.
//
// TIDAK ADA yang dilewati di sini: penumpangnya diposisikan lewat
// `passengerOffsets` (aritmatika, bukan anak grup), jadi kepingan yang
// berhamburan tak dapat menyeret robot yang menumpang.
export function wreckEnemyPickup(pickup) {
    if (!pickup || pickup.shattered) return false;
    return shatterVehicle(pickup, {
        loose: [...pickup.wheels],
        // Sasisnya sudah dimiringkan oleh `updateEnemyPickupVisual` frame demi
        // frame, jadi jangan dua kali: biarkan easing itu yang mengerjakannya.
        tilt: { x: pickup.group.rotation.x, z: pickup.group.rotation.z }, sink: 0,
    });
}

export function resetEnemyPickupVisual(pickup) {
    if (!pickup) return;
    restoreVehicle(pickup);
    pickup.active = false; pickup.wreck = false; pickup.wheelPhase = 0;
    pickup.speed = 0; pickup.wreckT = 0; pickup.passengers = [];
    pickup.lane = 0; pickup.eventIndex = -1;
    pickup.entrySide = ''; pickup.entryX = 0; pickup.entryViewEdgeX = 0; pickup.targetX = 0;
    pickup.group.visible = false; pickup.group.rotation.set(0, 0, 0);
    pickup.group.position.y = 0;
    for (const w of pickup.wheels) w.rotation.z = 0;
    pickup.materials.lamp.emissiveIntensity = 0;
    pickup.materials.glass.emissiveIntensity = 0.08;
}

let pickupSerial = 0;
export function updateEnemyPickupVisual(pickup, dt, state = {}) {
    if (!pickup) return;
    pickup.active = state.active == null ? pickup.active : !!state.active;
    pickup.wreck = state.wreck == null ? pickup.wreck : !!state.wreck;
    pickup.speed = Number.isFinite(state.speed) ? Math.max(0, state.speed) : pickup.speed;
    pickup.group.visible = pickup.active;
    if (!pickup.active) return;

    if (pickup.wreck) {
        pickup.wreckT += dt;
        pickup.speed = Math.max(0, pickup.speed - dt * 45);
        pickup.group.rotation.x += (-0.16 - pickup.group.rotation.x) * Math.min(1, dt * 3);
        pickup.group.rotation.z += (0.11 - pickup.group.rotation.z) * Math.min(1, dt * 3);
    } else {
        pickup.group.rotation.x *= Math.max(0, 1 - dt * 6);
        pickup.group.rotation.z *= Math.max(0, 1 - dt * 6);
    }
    if (!pickup.wreck) {
        pickup.humKey ??= 'pickup-' + pickupSerial++;
        hum(pickup.humKey, engPickup, pickup.group.position, 0.5, 0.75 + Math.min(0.5, pickup.speed / 220));
    }
    // Bangkai berkeping-keping tidak memutar bannya lagi — rodanya sudah
    // terlepas dari as-nya.
    if (!pickup.shattered) {
        pickup.wheelPhase += dt * pickup.speed * 0.13;
        for (const w of pickup.wheels) w.rotation.z = -pickup.wheelPhase;
    }
    pickup.group.position.y = Math.sin(pickup.wheelPhase * 0.62) * (pickup.wreck ? 0.04 : 0.09);
    const on = pickup.wreck ? 0 : 1;
    pickup.materials.lamp.emissiveIntensity = EMISSIVE_MAX * 0.72 * on;
    pickup.materials.glass.emissiveIntensity = 0.08 + EMISSIVE_MAX * 0.18 * on;
}

export function enemyPickupPassengerWorld(pickup, slot, out) {
    const o = pickup.passengerOffsets[slot] || pickup.passengerOffsets[0];
    // Carrier dapat masuk dari depan (-X) maupun belakang (+X). Transform
    // anchor manual tanpa Vector3/matrix baru per frame.
    const lx = o.x * pickup.scaleX, lz = o.z * pickup.scaleZ;
    const yaw = pickup.group.rotation.y, cy = Math.cos(yaw), sy = Math.sin(yaw);
    out.set(
        pickup.group.position.x + lx * cy + lz * sy,
        pickup.group.position.y + o.y * pickup.scaleY,
        pickup.group.position.z - lx * sy + lz * cy,
    );
    return out;
}

export function enemyPickupDebug(pickup) {
    return {
        built: !!pickup, active: !!pickup?.active, wreck: !!pickup?.wreck,
        passengers: pickup?.passengers?.length || 0, lane: pickup?.lane ?? null,
        eventIndex: pickup?.eventIndex ?? -1, wheelPhase: pickup?.wheelPhase || 0,
        entrySide: pickup?.entrySide || '', entryX: pickup?.entryX || 0,
        entryViewEdgeX: pickup?.entryViewEdgeX || 0,
        targetX: pickup?.targetX || 0, yaw: pickup?.group?.rotation?.y || 0,
        speed: pickup?.speed || 0, wreckT: pickup?.wreckT || 0,
        shattered: !!pickup?.shattered,
        shards: vehicleWreckDebug(pickup).shards,
        poseSum: vehicleWreckDebug(pickup).poseSum,
        bodyHex: pickup?.materials?.armor ? pickup.materials.armor.color.getHex() : 0,
        dimensionsMeters: pickup?.dimensionsMeters ? { ...pickup.dimensionsMeters } : null,
        dimensionsWorld: pickup?.dimensionsWorld ? { ...pickup.dimensionsWorld } : null,
        anchors: pickup?.passengerOffsets?.length || 0,
        position: pickup ? { x: pickup.group.position.x, y: pickup.group.position.y,
            z: pickup.group.position.z } : null,
    };
}
