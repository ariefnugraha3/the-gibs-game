// MESIN PEMBUAT ROBOT — hero prop bersama Stage 3, 5, 6, 7, dan 11.
//
// Bengkel lapis baja: rangka baja, dinding berpelat, atap dengan reaktor dan dua
// kipas buang, lengan perakit di dalam, serta pintu dua daun di sisi +z LOKAL.
// Robot lahir di dalam (entities/machineBirth.js memanggil `openMachineDoor`):
// ramp turun, daun pintu bergeser, robot berlari keluar, pintu menutup lagi.
//
// KEHANCURAN: bangkai memakai mesh dan material yang SAMA (hanya warna dan
// transform berubah: nol alokasi, nol rekompilasi shader). Bagian-bagiannya
// terlempar menurut `rig.debris` lalu diam; ledakan susulan, api, dan asapnya
// dijalankan `updateMachineWrecks` dari updateGame. Yang tinggi tetap jatuh di
// dalam tapak collider; hanya pelat rebah yang boleh keluar.

import { CFG } from '../core/config.js';
import { addCamShake, camera } from '../core/renderer.js';
import { explodeAt, spawnBloodBurst, spawnGroundPuff } from './effects.js';
import { hum, playSFX, sfxVehicleExplode, sfxClamp, engFabricator } from '../utils/sfx.js';
import { spawnGibs, spawnBloodDecal } from './gore.js';
import { PAL, dress, skin } from '../world/palette.js';
import { batchRig } from '../utils/rigBatch.js';
import { lathe } from '../utils/meshKit.js';
import { Weld } from '../utils/vehicleKit.js';

// HP tunggal untuk SEMUA mesin di semua stage — jangan menambah kunci HP per stage.
export const spawnMachineHp = () => CFG.campaign.spawnMachine.hp;

// Ledakan pertama. Susulannya dijalankan updateMachineWrecks.
export function spawnMachineWreckFx(x, z, baseY = 0) {
    explodeAt(new THREE.Vector3(x, baseY + 12, z), 28, 1, sfxVehicleExplode);
    spawnGibs(x, baseY + 14, z, 12, 1, 0, 2.2, 0x3d444c, baseY + 0.4, 0x141210);
    spawnBloodDecal(x, z, 7, 0x141210);
    addCamShake(8);
}

// Palet bangkai: gosong, bukan hitam murni (aturan #1 palette.js).
const CHAR = Object.freeze({ body: PAL.rubber, trim: PAL.ink, ember: PAL.amberDim });
const NOM = 28;                       // sisi nominal rancangan di bawah
const PI = Math.PI, TAU = PI * 2;
const RAMP_SHUT = -PI / 2 + 0.05, RAMP_DOWN = 0.19, LEAF = 3.1, SLIDE = 6;
const clamp01 = (v) => (v < 0 ? 0 : v > 1 ? 1 : v);
const ease = (v) => { v = clamp01(v); return v * v * (3 - 2 * v); };

const geoBank = new Map();
const bank = (key, make) => { if (!geoBank.has(key)) geoBank.set(key, make()); return geoBank.get(key); };
const turn = (prof, seg, crease = 40) => lathe(new THREE.Group(), null, prof, seg, null, null, crease).geometry;
const ring = (r, t, seg = 20, side = 6) => new THREE.TorusGeometry(r, t, side, seg);
// garis bahaya miring di sepanjang x
function stripes(w, len, h, d, x, y, z, rx = 0) {
    const n = Math.round(len / 2.1);
    for (let i = 0; i < n; i++) w.box('warn', 0.8, h, d, x - len / 2 + (i + 0.5) * len / n, y, z, rx, 0, 0.5);
}

function post(w, x, z, s, y = 0) {
    w.box('gun', 2.9, 16.6, 2.9, x, y + 9.6, z);
    w.box('steel', 3.7, 2.6, 3.7, x, y + 2.4, z);
    w.box('steel', 3.4, 1.1, 3.4, x, y + 13.4, z);
    for (const k of [4.6, 11.2, 16]) w.box('ink', 0.7, 0.7, 0.5, x, y + k, z + s * 1.5);
}

const SHAPES = {
    base(w) {
        w.add('ink', turn([[17.6, 0], [18.2, 0.35], [18.2, 0.8], [17.2, 1.2], [0, 1.2]], 4, 20), 0, 0, 0, 0, PI / 4);
        w.box('gun', 24, 0.5, 24, 0, 1.3, 0);
        for (const x of [-1, 1]) post(w, x * 11.9, -11.6, -1);
        // rusuk dalam: tetap berdiri dan terlihat saat pelatnya hancur
        for (const x of [-1, 1]) for (const z of [-7, -2, 3, 8]) w.box('ink', 0.8, 15.4, 0.9, x * 11.4, 9, z);
        for (const x of [-8, -4, 4, 8]) w.box('ink', 0.9, 15.4, 0.8, x, 9, -11.2);
        for (const y of [6, 12]) w.box('ink', 22, 0.7, 0.7, 0, y, -11);
    },
    wall(w) {            // dinding samping, bidang luar +x
        w.box('hull', 0.9, 14.8, 20.4, 0, 0, 0);
        for (const [y, h] of [[-4.6, 4.6], [0.6, 4.6], [5.4, 3.6]]) w.box('hull', 0.8, h, 9.2, 0.7, y, 4.9);
        w.box('gun', 0.7, 11.2, 8.6, 0.6, 0.2, -5.2);
        for (let i = 0; i < 6; i++) w.box('steel', 0.9, 0.5, 7.2, 1.0, -4.2 + i * 1.7, -5.2, 0, 0, 0.5);
        for (const z of [-0.2, 10]) w.box('steel', 0.7, 14.2, 0.6, 0.95, 0, z - 0.2);
        w.cyl('steel', 0.42, 0.42, 14, 8, 1.35, 0, -10.2, 0, 0, 0.0001);
        w.box('warn', 0.3, 0.7, 8.6, 1.2, -6.6, 4.9);
        for (const y of [-2, 3.4]) for (const z of [1.2, 8.6]) w.box('ink', 0.5, 0.6, 0.6, 1.2, y, z);
    },
    back(w) {
        w.box('hull', 21, 14.8, 0.9, 0, 0, 0);
        for (const x of [-6.6, 0, 6.6]) w.box('gun', 5.4, 11, 0.8, x, 0.4, -0.7);
        for (const x of [-7.2, 7.2]) {
            w.cyl('steel', 1.7, 1.7, 10.4, 12, x, -1, -1.7, 0, 0, 0.0001);
            for (const y of [-4, 2.4]) w.cyl('ink', 1.85, 1.85, 0.7, 12, x, y, -1.7, 0, 0, 0.0001);
        }
        for (let i = 0; i < 5; i++) w.box('steel', 6.6, 0.5, 0.9, 0, -3.4 + i * 1.8, -1.2, 0.5);
    },
    front(w, s) {        // muka kanan/kiri pintu + tiang sudut; poros di kaki tiang
        const X = (x) => s * (x - 11.9), Z = -11.6;
        post(w, 0, 0, 1, -1.2);
        w.box('hull', 7.2, 15.4, 1, X(9.8), 7.8, 12.2 + Z);
        w.box('gun', 4.8, 5.4, 0.8, X(10.1), 11.8, 12.9 + Z);
        w.box('hull', 5.2, 6.2, 0.8, X(10.1), 5.2, 12.9 + Z);
        w.box('steel', 5.6, 0.5, 1, X(10.1), 8.6, 13 + Z);
        for (const [x, y] of [[8, 2.8], [12.2, 2.8], [8, 7.6], [12.2, 7.6]]) w.box('ink', 0.6, 0.6, 0.5, X(x), y, 13.4 + Z);
        w.cyl('steel', 0.5, 0.5, 12, 8, X(13), 7.2, 13 + Z, 0, 0, 0.0001);
    },
    frame(w) {           // kusen + ambang
        for (const s of [-1, 1]) {
            w.box('gun', 1.5, 15.6, 2.6, s * 6.6, 0, 0);
            w.box('amber', 0.36, 9.6, 0.3, s * 6.6, 0.4, 1.4);
            w.box('steel', 2.2, 1.4, 3, s * 6.6, -7, 0);
        }
        w.box('gun', 15.4, 2.7, 3, 0, 8.6, 0);
        w.box('steel', 12.4, 0.5, 3.3, 0, 7.4, 0);
        stripes(w, 12.6, 1.5, 0.3, 0, 8.7, 1.55);
    },
    leaf(w, s) {         // daun pintu; s = -1 kiri, +1 kanan, tepi temu di x lokal -s*LEAF
        w.box('steel', LEAF * 2, 14.4, 0.8, 0, 0, 0, 0, 0, 0.0001);
        w.box('gun', LEAF * 1.5, 4.8, 0.6, s * 0.25, 3.9, 0.5);
        w.box('gun', LEAF * 1.5, 4.8, 0.6, s * 0.25, -1.8, 0.5);
        w.box('tech', LEAF * 1.0, 0.55, 0.25, s * 0.25, 1.05, 0.5);
        w.box('ink', 0.5, 14.4, 1, -s * (LEAF - 0.25), 0, 0.1, 0, 0, 0.0001);
        stripes(w, LEAF * 1.8, 1.4, 0.25, 0, -6, 0.45);
        w.add('steel', ring(1.25, 0.22, 14, 5), s * 0.3, 1.05, 0.95);
        for (let i = 0; i < 3; i++) w.box('steel', 2.4, 0.26, 0.26, s * 0.3, 1.05, 0.95, 0, 0, i * PI / 3 + 0.01);
    },
    ramp(w) {
        w.box('gun', 11.2, 0.5, 6.6, 0, 0, 3.3);
        for (let i = 0; i < 5; i++) w.box('steel', 10.2, 0.3, 0.45, 0, 0.36, 1 + i * 1.1, 0, 0, 0.0001);
        stripes(w, 10.8, 0.25, 1.0, 0, 0.3, 6.1);
        for (const s of [-1, 1]) w.box('steel', 0.5, 0.8, 6.4, s * 5.5, 0.1, 3.3);
    },
    roof(w) {            // separuh belakang: sumur reaktor + rusuk pelindung
        w.box('gun', 26.4, 1.2, 12.6, 0, 0, -6.7, 0, 0, 0.0001);
        w.box('hull', 24, 0.7, 10, 0, 0.8, -6.6);
        for (const s of [-1, 1]) w.box('steel', 0.7, 0.9, 12.6, s * 12.8, 0.7, -6.7);
        w.box('steel', 25, 0.9, 0.7, 0, 0.7, -12.6);
        w.add('gun', turn([[5.6, 0], [5.6, 1.4], [5, 2], [4.3, 1.4], [4.3, 0.4]], 20), 0, 1, -5.6);
        for (let i = 0; i < 4; i++) {
            const a = i * PI / 2 + PI / 4;
            w.box('steel', 0.7, 5.4, 0.7, Math.cos(a) * 4.5, 4.4, -5.6 + Math.sin(a) * 4.5);
        }
        w.add('steel', ring(4.5, 0.42, 20), 0, 7, -5.6, PI / 2);
        for (const x of [-10.4, 10.4]) w.box('gun', 3.4, 2, 6, x, 1.6, -4);
    },
    lid(w) {             // separuh depan: dua kipas buang; poros di tengah pelatnya
        w.box('gun', 26.4, 1.2, 13.2, 0, 0, 0, 0, 0, 0.0001);
        w.box('hull', 8, 0.7, 12, 0, 0.8, -0.2);
        for (const s of [-1, 1]) {
            w.add('steel', turn([[4.5, 0], [4.5, 1.9], [4.1, 2.1], [3.9, 1.5], [3.9, 0]], 20), s * 8, 0.6, 0.2);
            w.add('ink', turn([[3.9, 0.7], [0, 0.7]], 16), s * 8, 0.6, 0.2);
            w.box('steel', 0.7, 0.9, 12.8, s * 12.8, 0.7, 0);
        }
        w.box('steel', 25, 0.9, 0.7, 0, 0.7, 6.3);
        for (let i = 0; i < 4; i++) w.box('ink', 5.6, 0.5, 0.7, 0, 1.3, -3.8 + i * 2);
    },
    scrap(w) {           // rongsokan di dalam perut mesin; baru tampak setelah hancur
        const bits = [[-7, 2.2, 5, 7, 0.35, 4.4, 0.35, 0.5, 0.3], [5.5, 2.6, 6, 6.4, 0.35, 5, -0.4, 1.1, 0.35], [1, 3.1, -2, 8, 0.4, 5.4, 0.3, 2.1, -0.42],
            [-3.5, 1.9, 9, 5.4, 0.3, 3.4, 0.16, 0.2, 0.12], [9.6, 2.4, 1, 4.6, 0.35, 6, 0.1, 0.7, 0.9], [-9, 3.4, -4, 5, 0.35, 5.4, 0.5, 1.9, 0.7]];
        bits.forEach(([x, y, z, a, b, c, rx, ry, rz], i) => w.box(i % 2 ? 'hull' : 'gun', a, b, c, x, y, z, rx, ry, rz));
        for (const [x, y, z, l, rx, ry, rz] of [[-4, 4.4, 1, 13, 0.5, 0.4, 0.5], [6, 5, -3, 12, 0, 1.1, -0.62], [2, 3.4, 6, 11, 0.2, 2.2, 0.36], [-8, 5, 4, 9, 0.9, 0, 0.9], [3, 6, 1, 10, 1.1, 0.3, 0.3]])
            w.box('steel', l, 0.7, 0.9, x, y, z, rx, ry, rz);
        for (const [x, z, r] of [[-5, 3, 2.6], [4, 1, 3.2], [0, -5, 2.8], [8, 6, 1.7]]) w.add('ink', new THREE.IcosahedronGeometry(r, 0), x, 1.4, z, 0.4, r, 0.2);
        for (const [x, y, z, r] of [[-2, 2.4, 3.4, 1.5], [3, 2.5, 5, 1.1], [1, 2.6, -1, 1.7], [6, 2.2, 2, 0.9], [-6.4, 2.3, 0.6, 1.1]]) w.add('ember', new THREE.IcosahedronGeometry(r, 0), x, y, z, r, 0.6, 0);
    },
    stack(w) {
        w.add('steel', turn([[1.5, 0], [1.5, 1], [1.15, 1.4], [1.15, 5.6], [1.5, 6], [1.5, 7], [1.1, 7], [1.1, 5.4]], 12));
        w.add('ink', turn([[1.1, 5.6], [0, 5.6]], 10));
    },
    fan(w) {
        w.cyl('steel', 0.9, 0.9, 0.9, 10, 0, 0, 0, 0, 0, 0.0001);
        for (let i = 0; i < 5; i++) w.box('gun', 3.1, 0.18, 1.2, Math.cos(i * TAU / 5) * 2.1, 0.05, -Math.sin(i * TAU / 5) * 2.1, 0.4, i * TAU / 5, 0);
    },
    bay(w) {             // ruang dalam: lantai cetak dan bar lampu
        w.add('steel', turn([[6.6, 0], [6.6, 0.35], [6, 0.5], [5.4, 0.5]], 22), 0, 1.5, -1.5);
        w.add('lit', turn([[5.4, 0.42], [0, 0.42]], 20), 0, 1.5, -1.5);
        for (const s of [-1, 1]) w.box('lit', 3, 0.3, 9, s * 3.4, 1.55, 8.4, 0, 0, 0.0001);
        w.box('lit', 20.6, 9, 0.3, 0, 8.6, -10.9);
        for (const s of [-1, 1]) for (const y of [5, 9.4]) w.box('lit', 0.3, 2.6, 17, s * 11.7, y, -1, 0, 0, 0.0001);
        for (const s of [-1, 1]) w.box('tech', 0.5, 11, 0.5, s * 9.6, 8.6, -10.4);
        w.box('amber', 9, 0.35, 0.8, 0, 16.4, 7);
        w.box('gun', 9.6, 9.6, 0.8, 0, 8.6, -10.5);
    },
    arm(w, s) {
        w.box('steel', 1.2, 1.2, 1.2, 0, 0, 0);
        w.box('gun', 4.6, 0.9, 0.9, -s * 2.3, 0, 0);
        w.box('warn', 0.7, 1.3, 1.3, -s * 4.4, 0, 0);
        w.box('steel', 0.7, 3.2, 0.7, -s * 4.6, -1.7, 0, 0, 0, s * 0.35);
        w.box('ink', 1.3, 0.5, 1.3, -s * 4.0, -3.3, 0);
        w.box('amber', 0.3, 0.8, 0.3, -s * 4.0, -3.8, 0);
    },
    crown(w) {
        w.cyl('steel', 0.5, 0.7, 5, 8, 0, 2.5, 0, 0, 0, 0.0001);
        w.box('gun', 3.6, 1.6, 0.4, 0.4, 5, 0.5, -0.3);
        w.box('steel', 0.4, 0.4, 1.6, 0.4, 5, -0.3);
    },
};

export function buildSpawnMachineMesh(W = 26, H = 17, D = 26) {
    const g = new THREE.Group(), body = new THREE.Group();
    g.add(body);
    body.scale.set(W / NOM, Math.max(0.97, Math.min(1.08, H / 18.5)), D / NOM);
    const lam = (color) => new THREE.MeshLambertMaterial({ color });
    const hull = lam(0x5c625c), gun = lam(PAL.gunmetal), steel = lam(PAL.steel), ink = lam(PAL.ink), warn = lam(0xc98a24);
    dress([hull], 'armor', [0.5, 0.45, 0.75, 0.75]);
    dress([gun, steel, ink, warn], 'panel', [0.52, 0.55, 0.65, 0.65]);
    const coreMat = new THREE.MeshLambertMaterial({ color: PAL.techDim, emissive: PAL.tech, emissiveIntensity: 0.16 });
    const lamp = (color) => { const m = new THREE.MeshLambertMaterial({ color, emissive: color, emissiveIntensity: 0.9 }); return skin(m, 'paint'); };
    const tech = lamp(PAL.tech), amber = lamp(PAL.amber), eyeMat = lamp(0xff2b1f), lit = lamp(PAL.steel);
    const M = { hull, gun, steel, ink, warn, tech, amber, ember: tech, lit, eye: eyeMat, core: coreMat };

    const node = (parent, x = 0, y = 0, z = 0) => { const n = new THREE.Group(); n.position.set(x, y, z); parent.add(n); return n; };
    // satu mesh contoh per material: registerOccluder MENGGANDAKAN material mesin,
    // jadi warna harus selalu ditulis ke material yang sedang terpasang
    const probe = new Map();
    const put = (n, geo, mat) => { const m = new THREE.Mesh(geo, mat); m.castShadow = m.receiveShadow = true; m.matrixAutoUpdate = false; n.add(m); if (!probe.has(mat)) probe.set(mat, m); return m; };
    const fill = (n, shape, arg) => {
        const geos = bank(shape + (arg ?? ''), () => { const w = new Weld(); SHAPES[shape](w, arg); return w.done(); });
        for (const k of Object.keys(geos)) put(n, geos[k], M[k]);
        return n;
    };

    const frame = node(body);
    fill(frame, 'base');
    const [frontL, frontR] = [-1, 1].map(s => fill(node(body, s * 11.9, 1.2, 11.6), 'front', s));
    const chamber = fill(node(body), 'bay');
    const wallR = fill(node(body, 12.7, 9.4, 0), 'wall'), wallL = fill(node(body, -12.7, 9.4, 0), 'wall');
    wallL.rotation.y = PI;
    const wallB = fill(node(body, 0, 9.4, -12.4), 'back');
    const hatchFrame = fill(node(body, 0, 9.2, 12.6), 'frame');
    const eyes = [-3.2, 0, 3.2].map(x => { const e = put(hatchFrame, bank('eye', () => new THREE.BoxGeometry(1.5, 0.7, 0.5)), eyeMat); e.position.set(x, 10.4, 1.2); e.matrixAutoUpdate = true; return e; });
    const doors = [-1, 1].map(s => fill(node(body, s * LEAF, 8.9, 10.9), 'leaf', s));
    const ramp = fill(node(body, 0, 1.15, 13.3), 'ramp');

    const gantry = fill(node(body, 0, 18.3, 0), 'roof'), lid = fill(node(body, 0, 18.3, 6.3), 'lid');
    const scrap = fill(node(body), 'scrap');
    scrap.scale.setScalar(0.001);
    const turbines = [-1, 1].map(s => fill(node(lid, s * 8, 1.9, 0.2), 'fan'));
    const stacks = [-1, 1].map(s => fill(node(gantry, s * 9.8, 0.5, -10.2), 'stack'));
    const crown = fill(node(gantry, -11, 0.6, -1.4), 'crown');
    const beacon = put(node(gantry, 11, 1.2, -0.7), bank('beacon', () => turn([[0.9, 0], [0.9, 0.9], [0.5, 1.5], [0, 1.6]], 10)), eyeMat).parent;
    // reaktor atap: kristal, tiga gelang energi
    const reactor = node(gantry, 0, 3.6, -5.6);
    const core = put(reactor, bank('core', () => turn([[1.4, -2.6], [2.2, -1.4], [2.2, 1.2], [1.2, 2.6], [0, 2.8]], 8, 20)), coreMat);
    const coreCrystal = put(node(reactor), bank('crystal', () => new THREE.IcosahedronGeometry(2.5, 0)), coreMat).parent;
    const energyCoils = [-1.5, 0.2, 1.9].map(y => put(node(reactor, 0, y, 0), bank('coil', () => { const t = ring(3.3, 0.26, 22, 5); t.rotateX?.(PI / 2); return t; }), tech).parent);
    // ruang dalam: iris bahan di dinding belakang, gelang pemindai, dua lengan
    const iris = node(chamber, 0, 8.6, -10);
    put(iris, bank('melt', () => new THREE.CylinderGeometry(3.4, 3.4, 0.3, 18).rotateX(PI / 2) || new THREE.CylinderGeometry(3.4, 3.4, 0.3, 18)), coreMat);
    put(iris, bank('irisRing', () => ring(3.9, 0.55, 20)), steel);
    const irisBlades = [];
    for (let i = 0; i < 6; i++) {
        const b = node(iris, 0, 0, 0.45);
        put(b, bank('blade', () => new THREE.BoxGeometry(3.1, 2.1, 0.3)), gun);
        b.userData.a = i / 6 * TAU; irisBlades.push(b);
    }
    const scanRing = put(node(chamber, 0, 3, -1.5), bank('scan', () => { const t = ring(5.2, 0.24, 26, 5); t.rotateX?.(PI / 2); return t; }), amber).parent;
    const arms = [-1, 1].map(s => fill(node(chamber, s * 10.2, 12.4, -2.4), 'arm', s));

    const worn = (mat) => probe.get(mat).material;
    const rig = {
        worn,
        group: g, body, frame, chamber, core, coreCrystal, energyCoils, scanRing, turbines, stacks, gantry, lid, scrap, arms, reactor,
        hatchFrame, doors, ramp, iris, irisBlades, walls: [wallL, wallR, wallB],
        eyes, crown, beacon, eye: eyes[1],
        get eyeMat() { return worn(eyeMat); }, get coreMat() { return worn(coreMat); }, get litMat() { return worn(lit); },
        get signalMats() { return [worn(tech), worn(amber)]; },
        bodyMats: [[gun, PAL.gunmetal, CHAR.body], [hull, 0x5c625c, 0x2a2521], [steel, PAL.steel, 0x4a3f36],
            [ink, PAL.ink, CHAR.body], [warn, 0xc98a24, CHAR.ember]],
        animT: 0, power: 0, door: 0, openT: 0, surge: 0, dead: false, W, H, D,
    };
    // Letak akhir tiap bagian bangkai, relatif terhadap pose utuh:
    // [node, dx, dy, dz, rx, ry, rz, skala[], mulai, lama, tinggi lontaran, putaran]
    const [dl, dr] = doors;
    rig.debris = [
        [dl, -3.4, -7.6, 10.2, -PI / 2 + 0.06, 0, 0.5, null, 0, 0.85, 7, -4.5],
        [dr, 2.6, -1.3, 0.9, 0.2, -0.32, -0.24, null, 0, 0.4, 0, 0],
        [ramp, 0.4, 0, 0.1, 1.62, 0, 0.09, null, 0, 0.35, 0, 0],
        [gantry, -0.6, -1.9, -0.9, -0.2, 0.04, -0.07, null, 0.08, 0.9, 5, 0],
        [lid, 1.7, -8.2, 0.4, 0.24, 0.1, -0.4, null, 0.04, 0.8, 7, 0],
        [scrap, 0, 0, 0, 0, 0, 0, [1, 1, 1], 0.02, 0.35, 0, 0],
        [turbines[0], 4.6, 1.2, -1, 0.6, 0.5, 0.9, null, 0.1, 1.1, 11, 7],
        [turbines[1], 0, -0.7, 0, 0.25, 0.9, -0.2, null, 0.05, 0.4, 0, 0],
        [stacks[0], 3.6, 0.9, 3.4, 1.42, 0.5, 0, null, 0.12, 0.9, 4, 0],
        [stacks[1], 0.3, -0.4, -0.6, -0.42, 0, -0.3, null, 0.12, 0.6, 0, 0],
        [crown, 1.8, 0.2, -1.2, 0.5, 0.6, -1.3, null, 0.06, 0.8, 3, 0],
        [beacon, -3.2, 0.1, -1.6, 0.4, 0, 1.4, null, 0.05, 0.8, 6, 5],
        [reactor, 0.5, -2.2, 0.8, 0.34, 0, 0.28, null, 0.1, 0.7, 0, 0],
        [wallL, 0.5, -1.7, 0, 0.05, 0, 0.12, [1, 0.8, 1], 0.03, 0.5, 0, 0],
        [wallR, 0.2, -4.4, 0.4, -0.1, 0, 0.16, [1, 0.38, 0.92], 0.03, 0.5, 0, 0],
        [wallB, 0, -1.5, 0.7, 0.1, 0, 0.04, [1, 0.78, 1], 0.05, 0.5, 0, 0],
        [frontL, -0.3, 0, 0.3, 0.05, 0, 0.07, [1, 0.94, 1], 0.02, 0.45, 0, 0],
        [frontR, 0.5, 0, 0.4, 0.2, -0.22, -0.16, [1, 0.5, 1], 0.02, 0.5, 0, 0],
        [hatchFrame, -1.1, -2.4, 0.6, 0.14, 0, 0.23, [0.94, 0.9, 1], 0.02, 0.45, 0, 0],
        [arms[0], 0.6, -2.2, 1.6, 0.5, 0.3, 0.9, null, 0.1, 0.6, 0, 0],
        [arms[1], -1.4, -7.4, 3.2, 0.4, 0.8, -0.3, null, 0.1, 0.8, 0, 0],
        [scanRing, 1.6, -1.1, 2.6, 0.22, 0, 0.3, null, 0.1, 0.7, 2, 0],
        [iris, 0, -1.2, 0.8, 0.3, 0, 0.3, null, 0.1, 0.6, 0, 0],
    ];
    rig.debrisHome = rig.debris.map(([o]) => ({
        px: o.position.x, py: o.position.y, pz: o.position.z,
        rx: o.rotation.x, ry: o.rotation.y, rz: o.rotation.z,
        sx: o.scale.x, sy: o.scale.y, sz: o.scale.z,
    }));
    resetSpawnMachine(rig, false);
    batchRig(rig.group, { key: `fabricator-${W}-${H}-${D}`, margin: 1.7 });
    return rig;
}

// Pose dipisahkan agar reset stage deterministik.
function poseSpawnMachine(rig, active, hit = 0) {
    const p = rig.power, t = rig.animT, s = rig.surge, open = rig.door;
    const pulse = 0.5 + 0.5 * Math.sin(t * (5.2 + s * 9)), busy = Math.max(s, open);
    rig.reactor.rotation.y = t * (0.12 + p * 0.72);
    rig.coreCrystal.rotation.x = t * (0.18 + p * 1.15);
    rig.coreCrystal.rotation.y = -t * (0.24 + p * 1.65);
    rig.coreCrystal.scale.setScalar(0.86 + p * (0.1 + pulse * 0.08) + s * 0.12);
    for (let i = 0; i < 3; i++) {
        const c = rig.energyCoils[i];
        c.rotation.x = Math.sin(t * 1.7 + i * 2.1) * (0.1 + 0.16 * p);
        c.rotation.z = Math.cos(t * 1.3 + i * 1.6) * (0.1 + 0.16 * p);
    }
    rig.turbines[0].rotation.y = t * p * 7; rig.turbines[1].rotation.y = -t * p * 7;
    rig.crown.rotation.y = t * (0.08 + p * 0.9);
    rig.scanRing.position.y = 3 + p * 4.6 * (1 + Math.sin(t * (1.6 + busy * 2.4)));
    rig.iris.rotation.z = t * 0.25 * p;
    const r = 1.1 + p * (1.5 + busy * 1.1 + pulse * 0.12);
    for (const b of rig.irisBlades) {
        const a = b.userData.a;
        b.position.x = Math.cos(a) * r; b.position.y = Math.sin(a) * r;
        b.rotation.z = a + 0.5 + p * 0.5;
    }
    for (let i = 0; i < 2; i++) {
        const k = i ? 1 : -1;
        rig.arms[i].rotation.z = k * (0.16 - p * 0.24 * Math.sin(t * 2.6 + i * 2) - busy * 0.12);
        rig.arms[i].rotation.y = k * p * 0.5 * Math.sin(t * 1.7 + i);
    }
    poseDoor(rig);
    const on = active || p > 0.08;
    rig.coreMat.color.setHex(on ? PAL.tech : PAL.techDim);
    rig.coreMat.emissiveIntensity = 0.14 + p * (0.4 + pulse * 0.16) + s * 0.18;
    glow(rig.signalMats[0], on ? PAL.tech : PAL.techDim);
    glow(rig.signalMats[1], !on ? PAL.amberDim : busy > 0.05 && pulse > 0.6 ? PAL.white : PAL.amber);
    glow(rig.eyeMat, hit > 0.55 ? PAL.white : (active ? 0xff2b1f : PAL.steel), active ? 0.9 : 0.1);
    glow(rig.litMat, 0x8fb8a8, 0.06 + p * (0.3 + open * 0.32 + s * 0.12));
    // Hentakan hanya pada pelat; posisi/collision grup induk tetap stabil.
    rig.hatchFrame.position.x = hit * Math.sin(t * 34) * 0.3;
    rig.gantry.position.y = rig.lid.position.y = 18.3 + hit * Math.cos(t * 29) * 0.28;
}

function glow(m, hex, k = 0.9) { m.color.setHex(hex); m.emissive?.setHex?.(hex); m.emissiveIntensity = k; }

function poseDoor(rig) {
    const k = rig.door, slide = ease((k - 0.12) / 0.88);
    rig.doors[0].position.x = -LEAF - SLIDE * slide; rig.doors[1].position.x = LEAF + SLIDE * slide;
    rig.ramp.rotation.x = RAMP_SHUT + (RAMP_DOWN - RAMP_SHUT) * ease(k / 0.6);
}

// Dipanggil tiap frame selama ada robot yang masih di dalam: pintu terbuka dan
// menutup sendiri begitu panggilannya berhenti.
export function openMachineDoor(rig) {
    if (!rig || rig.dead) return;
    if (rig.openT <= 0 && rig.door < 0.05) {
        const w = _hear, yaw = rig.yaw ?? rig.group.rotation.y;
        rig.group.getWorldPosition(w);
        playSFX(sfxClamp, 0.45, w, 1.35);
        spawnGroundPuff(w.x + Math.sin(yaw) * rig.D * 0.6, w.z + Math.cos(yaw) * rig.D * 0.6, 0xb9bcbc, 7, w.y + 1.2);
    }
    rig.openT = 0.3;
}

// --- Bangkai --------------------------------------------------------------
function charMaterials(rig, on) {
    for (const [mat, home, charred] of rig.bodyMats) rig.worn(mat).color.setHex(on ? charred : home);
    rig.coreMat.color.setHex(on ? CHAR.trim : PAL.techDim);
    rig.coreMat.emissive?.setHex?.(on ? 0xff6a1c : PAL.tech);
    rig.coreMat.emissiveIntensity = on ? 0 : 0.14;
    for (const m of [...rig.signalMats, rig.eyeMat, rig.litMat]) glow(m, CHAR.trim, 0);
}

// at = waktu sejak meledak; Infinity = pose akhir, -1 = utuh
function poseDebris(rig, at) {
    for (let i = 0; i < rig.debris.length; i++) {
        const [o, dx, dy, dz, rx, ry, rz, sc, start, sec, up, spin] = rig.debris[i], h = rig.debrisHome[i];
        const u = at < 0 ? 0 : at === Infinity ? 1 : clamp01((at - start) / sec);
        // jatuh lalu memantul sekali
        const arc = up * 4 * u * (1 - u), k = up ? u : 1 - (1 - u) ** 3 * Math.cos(u * 9);
        const f = u >= 1 ? 1 : k, over = u >= 1 || !spin ? 0 : spin * (1 - u) * u * 4;
        o.position.set(h.px + dx * f, h.py + dy * (up ? u * u : f) + arc, h.pz + dz * f);
        o.rotation.set(h.rx + rx * f + over, h.ry + ry * f, h.rz + rz * f + over * 0.4);
        if (sc) o.scale.set(h.sx + (sc[0] - h.sx) * f, h.sy + (sc[1] - h.sy) * Math.min(1, f), h.sz + (sc[2] - h.sz) * f);
        else o.scale.set(h.sx, h.sy, h.sz);
    }
}

// Ledakan susulan, hiasan semata: [detik, x, y, z lokal, ukuran, serpihan]
const CHAIN = [[0.2, 8, 7, 9, 0.34, 4], [0.5, -4, 19, -5, 0.5, 7], [0.95, 5, 9, -6, 0.3, 3], [1.6, -7, 6, 6, 0.24, 2]];
const wrecks = [];
const BURN_SEC = 16;

// Dipanggil stage saat HP mesin habis. Idempoten.
export function wreckSpawnMachine(rig) {
    if (!rig || rig.dead) return;
    rig.dead = true; rig.power = 0; rig.surge = 0; rig.openT = 0;
    charMaterials(rig, true);
    poseDebris(rig, Infinity);
    wrecks.push({ rig, t: 0, next: 0, fire: 0, smoke: 0.9 });
}

const _at = new THREE.Vector3();
function onRig(rig, x, y, z) {
    rig.group.getWorldPosition(_at);
    const c = Math.cos(rig.group.rotation.y), s = Math.sin(rig.group.rotation.y);
    _at.x += x * c + z * s; _at.y += y; _at.z += z * c - x * s;
    return _at;
}

// Dijalankan di akhir updateGame, jadi lemparannya mulai pada frame yang sama
// dengan ledakan di stage mana pun.
export function updateMachineWrecks(dt) {
    for (let i = wrecks.length - 1; i >= 0; i--) {
        const w = wrecks[i], rig = w.rig;
        if (!rig.dead) { wrecks.splice(i, 1); continue; }
        const was = w.t;
        w.t += dt;
        if (was < 1.5) poseDebris(rig, w.t >= 1.5 ? Infinity : w.t);
        const heat = Math.max(0, 1 - w.t / BURN_SEC), flick = 0.75 + 0.25 * Math.sin(w.t * 23) * Math.sin(w.t * 11);
        rig.coreMat.emissiveIntensity = 0.85 * heat * flick;
        glow(rig.signalMats[0], 0xff7a2a, 0.9 * heat * flick);
        onRig(rig, 0, 0, 0);
        const near = Math.abs(_at.x - camera.position.x) < 420 && Math.abs(_at.z - camera.position.z) < 420;
        while (w.next < CHAIN.length && w.t >= CHAIN[w.next][0]) {
            const [, x, y, z, r, n] = CHAIN[w.next++];
            if (!near) continue;
            const gy = _at.y, p = onRig(rig, x, y, z);
            explodeAt(new THREE.Vector3(p.x, p.y, p.z), 0, 0, undefined, r);
            spawnGibs(p.x, p.y, p.z, n, x || 1, z, 1.5, 0x26231f, gy + 0.4, 0x141210);
            addCamShake(r * 5);
            onRig(rig, 0, 0, 0);
        }
        if (near && w.t < 4.5) {
            w.fire -= dt;
            if (w.fire <= 0) {
                w.fire = 0.07 + w.t * 0.03;
                const roof = Math.random() < 0.55, p = onRig(rig, (Math.random() - 0.5) * 12, roof ? 15 : 5, roof ? -5 + (Math.random() - 0.5) * 8 : 11);
                spawnBloodBurst(p.x, p.y, p.z, 0, roof ? 0.01 : 1, 2, 0.5 + 0.6 * (1 - w.t / 4.5), roof ? TAU : 1.6, Math.random() < 0.5 ? 0xffb24a : 0xff7a2a);
            }
        }
        if (near) {
            w.smoke -= dt;
            if (w.smoke <= 0) {
                w.smoke = 0.16 + w.t * 0.045;
                const p = onRig(rig, (Math.random() - 0.5) * 9, 15 + Math.random() * 5, -3 + (Math.random() - 0.5) * 9);
                spawnGroundPuff(p.x, p.z, w.t < 3 ? 0x2a2622 : 0x3b3835, 5 + Math.random() * 5 * heat, p.y);
            }
        }
        if (w.t >= BURN_SEC) {
            rig.coreMat.emissiveIntensity = 0; glow(rig.signalMats[0], CHAR.trim, 0);
            wrecks.splice(i, 1);
        }
    }
}

export function resetSpawnMachine(rig, active = false) {
    if (!rig) return;
    sleepRig(rig, false);
    rig.animT = 0; rig.door = 0; rig.openT = 0; rig.surge = 0;
    rig.power = active ? 1 : 0;
    if (rig.dead) {
        rig.dead = false; charMaterials(rig, false);
        const i = wrecks.findIndex(w => w.rig === rig);
        if (i >= 0) wrecks.splice(i, 1);
    }
    poseDebris(rig, -1);
    poseSpawnMachine(rig, !!active, 0);
}

// Mesin yang jauh dari kamera tidak ikut penelusuran matriks tiap frame
// (Stage 11 punya puluhan mesin di satu dunia).
const asleep = () => { };
function sleepRig(rig, far) {
    if (!!rig.far === far) return;
    rig.far = far;
    if (far) { rig.group.updateMatrixWorld?.(true); rig.group.updateMatrixWorld = asleep; }
    else delete rig.group.updateMatrixWorld;
}

export function updateSpawnMachine(rig, dt, active = true, hit = 0) {
    if (!rig) return;
    rig.group.getWorldPosition(_hear);
    sleepRig(rig, Math.abs(_hear.x - camera.position.x) > 420 || Math.abs(_hear.z - camera.position.z) > 420);
    // Bangkai hanya digerakkan updateMachineWrecks.
    if (rig.dead) return;
    const d = Math.max(0, Math.min(0.1, dt || 0));
    const target = active ? 1 : 0;
    rig.power += (target - rig.power) * Math.min(1, d * 3.6);
    rig.animT += d * (0.45 + rig.power * 1.55);
    rig.openT = Math.max(0, rig.openT - d);
    rig.door = rig.openT > 0 ? Math.min(1, rig.door + d / 0.24) : Math.max(0, rig.door - d / 0.55);
    poseSpawnMachine(rig, !!active, Math.max(0, Math.min(1, hit || 0)));
    if (rig.power > 0.15 && !rig.far) fabricatorHum(rig);
}

// Hanya mesin yang dekat yang berdengung; kuncinya per rig, jadi dua mesin
// berdampingan terdengar sebagai dua sumber.
const _hear = new THREE.Vector3();
let rigSerial = 0;
function fabricatorHum(rig) {
    rig.humKey ??= 'fabricator-' + rigSerial++;
    hum(rig.humKey, engFabricator, _hear, 0.55 * rig.power, 0.7 + 0.3 * rig.power + 0.2 * rig.surge);
}

export function spawnMachineDebug(rig) {
    let meshes = 0, nonBox = 0, pointLights = 0;
    rig?.group?.traverse(o => {
        if (o.isMesh) { meshes++; if (o.geometry?.type !== 'box') nonBox++; }
        if (o.isPointLight) pointLights++;
    });
    const b = rig?.irisBlades?.[0];
    // Pergeseran POSISI saja: nol untuk mesin utuh, besar untuk bangkai.
    const moved = (rig?.debris || []).filter(([o], i) => {
        const h = rig.debrisHome[i];
        return Math.hypot(o.position.x - h.px, o.position.y - h.py, o.position.z - h.pz) > 0.25;
    }).length;
    return {
        meshes, nonBox, pointLights, power: rig?.power || 0, door: rig?.door || 0,
        doorGap: rig ? rig.doors[1].position.x - rig.doors[0].position.x - LEAF * 2 : 0,
        irisRadius: b ? Math.hypot(b.position.x, b.position.y) : 0,
        scanY: rig?.scanRing?.position.y || 0,
        chamberYaw: rig?.reactor?.rotation.y || 0,
        crystalYaw: rig?.coreCrystal?.rotation.y || 0,
        armTilt: rig?.arms?.map(a => a.rotation.z) || [],
        hatchFacing: '+z',
        dead: !!rig?.dead, parts: rig?.debris?.length || 0, detached: moved,
        charred: rig ? rig.worn(rig.bodyMats[0][0]).color.getHex() === CHAR.body : false,
        emberHex: CHAR.ember, charHex: CHAR.body,
    };
}
export const machineWrecksDebug = () => wrecks.map(w => ({ t: w.t, blasts: w.next }));
