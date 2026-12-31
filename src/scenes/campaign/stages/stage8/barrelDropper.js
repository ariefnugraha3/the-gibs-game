// ============================================================
// N.U.S.A. VULTURE-B — PENGANGKUT BAREL (Stage 8, 2026-08-17)
// ============================================================
// Permintaan user: "tambahkan musuh baru. mobil pickup yang akan menurunkan
// barrel. mobil pickup ini akan menurunkan barrel di lajur mobil player berada.
// jadi player harus menghindarinya ke kiri atau ke kanan. mobil pickup ini akan
// selalu muncul dari depan. barel yang diturunkan ini memiliki HP 150. mobil
// pickupnya sendiri memiliki HP 230. munculkan 1 setiap setelah 5 mobil pickup
// robot yang muncul."
//
// Ini musuh yang BERBEDA JENIS dari Raven-K pengangkut robot: ia tidak membawa
// penembak, tidak mengejar, dan tidak ikut hitungan `groundPickupTarget`. Ia
// sebuah RINTANGAN — satu-satunya musuh Stage 8 yang menyerang lewat POSISI
// player, bukan lewat tembakan, sehingga A/D akhirnya punya tekanan sendiri.
//
// LIMA ATURAN YANG MENENTUKAN BENTUKNYA:
//
// 1. SELALU DARI DEPAN. Ia lahir di luar tapak pandang pada ujung DEPAN road
//    pool (`groundViewExtents` + margin, aturan yang sama dengan carrier), lalu
//    mundur pelan ke `leadOffset` di depan player dan MENAHAN posisi. Ia harus
//    di depan: barel yang dijatuhkan langsung diam di aspal, jadi ia menyapu
//    MUNDUR ke arah player tepat pada laju tanah.
//
// 2. TRUKNYA MENGEJAR LAJUR PLAYER, LALU MENJATUHKAN BAREL DARI POSISINYA
//    SENDIRI. Ini bukan detail kosmetik: kalau truk menahan lajur kelahirannya
//    sementara barelnya muncul di lajur player, barel itu terlihat lahir di
//    samping truk, dari udara kosong. Jadi `t.lane` mengikuti lajur player tiap
//    frame, z-nya meluncur ke sana, dan barel baru boleh lepas ketika truk
//    BENAR-BENAR sudah sejajar (`ALIGN_TOL`) — pergeseran truk ke lajur anda
//    itulah telegraph sesungguhnya, jauh sebelum pintu belakangnya membuka.
//    Titik jatuhnya tetap DISNAP ke pusat lajur, bukan ke z mentah player:
//    barel yang mendarat di antara dua lajur tidak dapat dihindari ke mana pun.
//    Waktu reaksi = `leadOffset / roadSpeed` (150 / 92 ≈ 1,6 dtk) melawan
//    `laneChangeSec` 0,32 dtk. Waktu reaksi itu MILIK TIAP BAREL dan sama sekali
//    tak bergantung pada `dropGapSec`, jadi menaikkan `dropCount` dan
//    memendekkan `dropGapSec` (2026-08-18, permintaan user "barrel yang
//    dijatuhkannya lebih banyak dengan interval waktu yang lebih singkat")
//    menambah KEPADATAN, bukan membuatnya mustahil dihindari — beberapa barel
//    kini melayang bersamaan di lajur yang berbeda-beda. Yang WAJIB ikut
//    mengecil hanya `dropTelegraphSec`: pintu belakangnya harus sempat MENUTUP
//    di antara dua barel, kalau tidak ia menganga terus dan berhenti terbaca
//    sebagai aba-aba.
//
// 2b. SATU SIKLUS PINTU PER BAREL (2026-08-18, permintaan user "buat agar pintu
//    belakang mobil itu terbuka kemudian barel menggelinding jatuh kemudian
//    pintu tertutup"): pintu MEMBUKA sebagai aba-aba, MENAHAN bukaannya selama
//    barel meluncur turun dari bibirnya ke aspal, baru MENUTUP. Barelnya lahir
//    tepat di `dropAnchor` — bibir pintu itu sendiri — setengah berdiri, lalu
//    merebah persis saat menyentuh jalan. Versi pertama menaruhnya langsung di
//    aspal sementara pintunya terbanting tertutup pada frame yang sama, jadi
//    tidak pernah ada barel yang terlihat KELUAR dari pintu itu. Konsekuensinya:
//    `dropTelegraphSec + dropFallSec + dropCloseSec` WAJIB muat di dalam
//    `dropGapSec`, kalau tidak siklusnya terpotong barel berikutnya.
//
// 3. BAREL YANG DIJATUHKAN ADALAH BAREL SUNGGUHAN. Ia masuk ke array `barrels`
//    bersama (entities/barrels.js), jadi ia mewarisi seluruh perilaku yang sudah
//    teruji: sweep peluru anti-tunnel `barrelBulletHits()`, ledakan lewat
//    `detonateBarrel` (antrean `queueBoom` = tak ada splice reentrant), rambatan
//    ke barel lain, damage player/robot, serpihan dan debu. Yang khusus Stage 8
//    hanya HP-nya (`barrelHp` 150, bukan `CFG.barrels.hp`) dan geraknya.
//    MESH-nya tetap dari POOL PREALOKASI — Stage 8 tak pernah melahirkan mesh
//    saat bermain.
//
// 4. MENABRAK HANYA KALAU LAJURNYA SAMA. Barel meledak saat melewati x player
//    DAN masih dalam setengah lebar lajur + radius barel. Kalau player sudah
//    pindah, barel LEWAT BEGITU SAJA tanpa meledak — kalau ia tetap meledak,
//    radius blast 6 m (42 unit) akan tetap menghantam lajur sebelah dan
//    manuver menghindarnya jadi sia-sia.
//
// 5. NOL POINTLIGHT, PAL-only, dan bangkainya ikut jalan (drift laju tanah)
//    seperti seluruh sisa tempur Stage 8 yang lain.
//
// 6. MODE MENETAP UNTUK DUEL BOS (2026-08-19, permintaan user "ketika HP gunship
//    sudah 50% atau kurang, sesekali munculkan 1 atau 2 mobil barrel, tapi mobil
//    barel ini akan terus menurunkan barel sampai dia dihancurkan, tidak pergi
//    setelah menurunkan barel seperti biasanya"). `spawnBarrelDropper(rig, ctx,
//    {endless:true})` mematikan fase `depart`: truknya menahan posisi dan terus
//    memuntahkan barel sampai HP-nya habis. Karena itu ia berubah sifat — di
//    pengejaran darat ia RINTANGAN yang berlalu, di duel bos ia SASARAN yang
//    harus dihancurkan, dan itulah yang membuat player harus membagi tembakan
//    antara bos di udara dan truk di aspal. Muatan baknya BERPUTAR
//    (`dropped % cargo.length`) alih-alih habis: yang terlihat tetap "sisa satu
//    batch", tetapi truknya jelas tidak pernah kehabisan.

import { CFG } from '../../../../core/config.js';
import { scene } from '../../../../core/renderer.js';
import { bullets, stats } from '../../../../core/state.js';
import { segPointDist2, clamp } from '../../../../utils/math.js';
import { PAL, EMISSIVE_MAX } from '../../../../world/palette.js';
import {
    barrels, buildBarrelMesh, detonateBarrel, BARREL_RADIUS, BARREL_HEIGHT,
} from '../../../../entities/barrels.js';
import { explodeAt, spawnGroundPuff } from '../../../../entities/effects.js';
import { spawnGibs } from '../../../../entities/gore.js';
import { shatterVehicle, restoreVehicle, vehicleWreckDebug } from '../../../../entities/vehicleWreck.js';
import { playSFX, hum, sfxVehicleExplode, sfxRamp, engTruck } from '../../../../utils/sfx.js';
import { batchRig } from '../../../../utils/rigBatch.js';
import { prism } from '../../../../utils/meshKit.js';
import { rigMats } from '../../../../utils/carKit.js';
import { Weld, fenderGeo, mount, tower, wheelGeos } from '../../../../utils/vehicleKit.js';

// Sedikit lebih panjang dan lebih tinggi dari Raven-K (bak barel bertingkat),
// tetapi tetap di dalam satu lajur 2,5 m seperti seluruh kendaraan Stage 8.
export const BARREL_DROPPER_DIMENSIONS = Object.freeze({
    length: 5.90, width: 2.35, height: 2.60,
});
const AUTHORED = Object.freeze({ length: 6.60, width: 2.72, height: 3.02 });
const RATIO = Object.freeze({
    x: BARREL_DROPPER_DIMENSIONS.length / AUTHORED.length,
    y: BARREL_DROPPER_DIMENSIONS.height / AUTHORED.height,
    z: BARREL_DROPPER_DIMENSIONS.width / AUTHORED.width,
});

function mk(parent, geo, mat, x, y, z, rx = 0, ry = 0, rz = 0) {
    const m = new THREE.Mesh(geo, mat);
    m.position.set(x, y, z); m.rotation.set(rx, ry, rz);
    m.castShadow = true; m.receiveShadow = true; parent.add(m); return m;
}

// KAPASITAS BAK. Muatan yang tampak adalah sisa muatan sungguhan, jadi jumlah
// drumnya mengikuti `dropCount` — tetapi baknya benda fisik: hanya muat 3
// memanjang x 2 melintang. Menumpuknya ke atas bukan pilihan (gantry pengait ada
// di y 3,50), jadi ini plafon kerasnya, dan `dropCount` di atas angka ini tetap
// sah — truknya sekadar terlihat kosong lebih awal.
const CARGO_ROWS = 3;
export const BARREL_DROPPER_CARGO_MAX = CARGO_ROWS * 2;
function cargoCount() { return CFG.campaign.stage8.barrelDropper.dropCount || 3; }

const BED_X = -1.55;
let made = null;
// Kabin truk menukik berkaca celah, sasis rangka dengan tangki dan tangga, bak
// berpelat, gantry pengait berkatrol. Dibangun sekali per bahan lalu dibagi.
function shape() {
    if (made) return made;
    const hold = new THREE.Group(), w = new Weld(), c = new Weld();
    const plate = (pts, d, bevel = 0.02) => prism(hold, null, pts.map(p => ({ x: p[0], y: p[1] })), d, null, null, bevel).geometry;
    c.parts(tower([[0.86, 0.12, 3.1, 1.0, 0.12], [1.12, 0.1, 3.2, 1.06, 0.12], [1.62, 0.1, 3.16, 1.06, 0.12], [1.72, 0.1, 3.08, 1.05, 0.12],
        [2.44, 0.18, 2.46, 0.95, 0.14], [2.62, 0.32, 2.2, 0.8, 0.2]], (k) => k === 0 ? 'dark' : 'armor', 2, 28));
    // kaca depan celah berjeruji, kisi, lampu, garis bahaya
    c.box('dark', 0.05, 0.86, 1.84, 2.79, 2.09, 0, 0, 0, 0.71).box('glass', 0.05, 0.6, 1.7, 2.8, 2.11, 0, 0, 0, 0.71);
    for (const z of [-0.45, 0, 0.45]) c.box('armor', 0.05, 0.84, 0.06, 2.815, 2.115, z, 0, 0, 0.71);
    c.box('dark', 0.06, 0.4, 1.3, 3.17, 1.38, 0);
    for (let k = 0; k < 6; k++) c.box('steel', 0.05, 0.035, 1.24, 3.205, 1.22 + k * 0.064, 0, 0, 0, 0.5);
    for (const s of [1, -1]) {
        c.box('dark', 0.98, 0.5, 0.04, 1.3, 2.1, s * 1.015, -s * 0.14).box('glass', 0.8, 0.34, 0.05, 1.28, 2.12, s * 1.02, -s * 0.14);
        c.box('dark', 0.44, 0.4, 0.04, 0.5, 2.12, s * 1.015, -s * 0.14).box('glass', 0.3, 0.26, 0.05, 0.5, 2.14, s * 1.02, -s * 0.14);
        for (const x of [0.78, 1.9]) c.box('dark', 0.03, 1.3, 0.02, x, 1.6, s * 1.063, -s * 0.03);
        c.box('steel', 0.22, 0.05, 0.05, 0.98, 1.56, s * 1.08).box('dark', 0.4, 0.06, 0.24, 1.1, 0.66, s * 1.06).box('dark', 0.4, 0.06, 0.2, 1.06, 0.94, s * 1.08);
        c.box('stripe', 0.05, 0.14, 0.24, 3.2, 1.44, s * 0.84).box('dark', 0.1, 0.24, 0.36, 3.15, 1.42, s * 0.84).box('dark', 0.05, 0.05, 0.3, 2.5, 2.0, s * 1.14).box('armor', 0.13, 0.42, 0.2, 2.5, 2.1, s * 1.28);
        c.add('dark', fenderGeo(0.75, 0.38, 0.1, Math.PI - 0.1, 0.05, 9, 0.1), 2.1, 0.62, s * 1.06);
        c.cyl('steel', 0.07, 0.07, 1.5, 10, 0.02, 2.3, s * 0.78).cyl('dark', 0.1, 0.1, 0.6, 10, 0.02, 2.0, s * 0.78);
    }
    c.box('dark', 0.14, 0.12, 1.5, 2.12, 2.68, 0);
    for (const z of [-0.54, -0.18, 0.18, 0.54]) c.box('stripe', 0.04, 0.07, 0.2, 2.2, 2.68, z);
    // sasis: rangka, gardan, tangki, kotak perkakas, lampu buritan
    for (const s of [1, -1]) {
        w.box('dark', 6.3, 0.24, 0.13, -0.05, 0.92, s * 0.44).box('dark', 3.3, 0.2, 0.3, BED_X, 1.34, s * 0.44);
        for (const x of [-0.3, -2.05]) w.add('dark', fenderGeo(0.73, 0.38, 0.2, Math.PI - 0.2, 0.04, 7, 0.08), x, 0.62, s * 1.06);
        w.box('dark', 0.06, 0.16, 0.44, -3.26, 1.1, s * 0.8).box('hazard', 0.05, 0.09, 0.34, -3.3, 1.1, s * 0.8).box('dark', 0.05, 0.4, 0.4, -2.86, 0.56, s * 1.04);
    }
    w.cyl('steel', 0.27, 0.27, 0.9, 14, 0.94, 0.82, 0.84, 0, 0, Math.PI / 2).box('steel', 0.8, 0.44, 0.4, 0.94, 0.82, -0.86);
    for (const x of [0.66, 1.22]) w.box('dark', 0.05, 0.56, 0.56, x, 0.82, 0.84);
    for (const x of [2.1, -0.3, -2.05]) w.cyl('steel', 0.1, 0.1, 1.9, 8, x, 0.62, 0, Math.PI / 2).cyl('dark', 0.22, 0.22, 0.32, 10, x, 0.62, 0, 0, 0, Math.PI / 2);
    w.box('steel', 0.14, 0.16, 2.1, -3.24, 0.8, 0).box('steel', 3.3, 0.14, 2.0, BED_X, 1.51, 0);
    for (let k = 0; k < 9; k++) w.box('dark', 3.2, 0.025, 0.06, BED_X, 1.59, -0.88 + k * 0.22);
    w.add('armor', plate([[-1.03, -0.45], [1.03, -0.45], [1.03, 0.3], [0.86, 0.45], [-0.86, 0.45], [-1.03, 0.3]], 0.14, 0.03), BED_X + 1.68, 2.0, 0, 0, Math.PI / 2);
    // bemper bergaris bahaya
    const bump = new Weld().add('dark', plate([[-0.14, -0.26], [0.1, -0.2], [0.14, 0.02], [0.06, 0.2], [-0.14, 0.2]], 2.3, 0.03));
    for (let k = 0; k < 6; k++) bump.box('hazard', 0.05, 0.14, 0.2, 0.13, 0.02, -0.95 + k * 0.38, 0.5);
    for (const s of [1, -1]) bump.cyl('steel', 0.07, 0.07, 0.05, 10, 0.12, -0.18, s * 0.6, Math.PI / 2);
    // dinding bak berusuk
    const wall = new Weld().add('armor', plate([[-1.65, -0.47], [1.65, -0.47], [1.65, 0.34], [1.5, 0.47], [-1.5, 0.47], [-1.65, 0.34]], 0.1, 0.03)).box('steel', 3.0, 0.06, 0.18, 0, 0.48, 0);
    for (let k = 0; k < 6; k++) wall.box('steel', 0.1, 0.84, 0.19, -1.4 + k * 0.56, -0.02, 0);
    // gantry: tiang kotak, balok I, penyangga silang, katrol dan kait
    const gan = new Weld();
    for (const s of [1, -1]) {
        for (const k of [1, -1]) gan.box('steel', 0.13, 1.1, 0.13, BED_X + k * 1.45, 2.98, s * 0.9).cyl('steel', 0.035, 0.035, 0.66, 6, BED_X + k * 1.2, 3.26, s * 0.9, 0, 0, k * 0.8);
        gan.box('steel', 3.1, 0.05, 0.18, BED_X, 3.55, s * 0.9).box('steel', 3.1, 0.05, 0.18, BED_X, 3.43, s * 0.9).box('dark', 3.1, 0.1, 0.05, BED_X, 3.49, s * 0.9);
    }
    gan.box('hazard', 0.18, 0.14, 1.94, BED_X, 3.5, 0).box('dark', 0.3, 0.2, 0.3, BED_X, 3.36, 0).cyl('steel', 0.09, 0.09, 0.2, 10, BED_X, 3.24, 0, Math.PI / 2).cyl('dark', 0.015, 0.015, 0.3, 5, BED_X, 3.06, 0);
    const gate = new Weld().add('armor', plate([[-1.03, 0], [1.03, 0], [1.03, 0.92], [0.9, 1.06], [-0.9, 1.06], [-1.03, 0.92]], 0.14, 0.03), 0, 0, 0, 0, Math.PI / 2);
    for (let k = 0; k < 5; k++) gate.box('hazard', 0.17, 0.13, 0.34, -0.005, 0.72, -0.76 + k * 0.38, 0.6);
    for (const y of [0.24, 0.46]) gate.box('steel', 0.18, 0.06, 1.8, 0, y, 0);
    const drum = new Weld().cyl('drum', 0.41, 0.41, 1.24, 14, 0, 0.62, 0);
    for (const y of [0.02, 1.22]) drum.cyl('drum', 0.44, 0.44, 0.05, 14, 0, y, 0);
    for (const y of [0.38, 0.86]) drum.cyl('hazard', 0.445, 0.445, 0.1, 14, 0, y, 0);
    drum.cyl('drumTop', 0.38, 0.38, 0.05, 14, 0, 1.24, 0).cyl('drum', 0.07, 0.07, 0.05, 8, 0.2, 1.28, 0);
    return made = {
        cab: c.done(), body: w.done(), bump: bump.done(), wall: wall.done(), gantry: gan.done(), gate: gate.done(), drum: drum.done(),
        wheel: wheelGeos(0.62, 0.4, 'truck', 14),
    };
}

// PINTU BELAKANG YANG BENAR-BENAR MEMBUKA adalah telegraph-nya, bukan sekadar
// strip menyala.
export function buildBarrelDropperMesh(scale = 7) {
    const group = new THREE.Group(); group.name = 'NUSA-Vulture-B';
    const R = rigMats(PAL.gunmetal), lam = (color, o) => new THREE.MeshLambertMaterial({ color, ...o });
    const M = {
        armor: R.body, dark: R.ink, steel: R.steel, rubber: R.rubber, glass: R.glass,
        hazard: lam(PAL.hazard), stripe: lam(PAL.white),
        warn: lam(PAL.amberDim, { emissive: PAL.amber, emissiveIntensity: 0 }),
        drum: rigMats(PAL.steel).body, drumTop: lam(PAL.amberDim),
    };
    const G = shape(), bedX = BED_X;
    // --- Kabin menghadap +x, arah perjalanan, sama dgn Raven-K.
    mount(group, G.body, M); mount(group, G.cab, M); mount(group, G.bump, M, 3.2, 0.92, 0);
    for (const s of [-1, 1]) mount(group, G.wall, M, bedX, 2.0, s * 1.0);
    mount(group, G.gantry, M);

    // --- Muatan: drum yang IKUT HABIS saat dijatuhkan (visible di-toggle), jadi
    //     jumlah drum yang terlihat SELALU sama dengan sisa muatan — itulah
    //     alasan truknya layak ditembak lebih awal. Karena itu jumlahnya
    //     DITURUNKAN DARI `dropCount`, bukan dipatok tiga (2026-08-18,
    //     permintaan user "barrel yang dijatuhkannya lebih banyak"), dan
    //     dibatasi kapasitas fisik baknya: 3 memanjang x 2 melintang. Baknya
    //     3,30 x 2,00 dan drumnya berjari-jari 0,42, jadi dua lajur di z ±0,48
    //     masih bersih dari dinding dalam (0,92).
    const want = clamp(Math.round(cargoCount()), 1, BARREL_DROPPER_CARGO_MAX);
    const cols = want > CARGO_ROWS ? 2 : 1;
    const cargo = [];
    // Dibangun DEPAN -> BELAKANG supaya yang lenyap lebih dulu (indeks terakhir)
    // adalah drum yang paling dekat dengan pintu belakang.
    for (let k = 0; k < CARGO_ROWS && cargo.length < want; k++)
        for (let c = 0; c < cols && cargo.length < want; c++) {
            const drum = new THREE.Group();
            drum.position.set(bedX + 1.05 - k * 1.02, 1.60, cols === 1 ? 0 : (c ? 0.48 : -0.48));
            mount(drum, G.drum, M);
            group.add(drum); cargo.push(drum);
        }

    // --- PINTU BELAKANG: berengsel di tepi bawah bak, dibuka sebagai telegraph.
    const gate = new THREE.Group();
    gate.position.set(bedX - 1.72, 1.52, 0);
    mount(gate, G.gate, M);
    group.add(gate);
    // Strip peringatan di kedua sisi bak; menyala hanya saat pintu membuka.
    const warn = [];
    for (const s of [-1, 1])
        warn.push(mk(group, new THREE.BoxGeometry(2.60, 0.10, 0.10), M.warn,
            bedX, 2.42, s * 1.06));

    // --- Roda. POROSNYA DIPUTAR DI LEVEL GEOMETRI (2026-08-17, laporan user
    //     "ban mobilnya berputar dengan posisi poros yang salah"): silinder
    //     three bersumbu +Y, jadi `rotateX(PI/2)` pada GEOMETRI-nya membuat
    //     poros roda berbaring di sumbu z — arah yang benar untuk kendaraan yang
    //     melaju di sumbu x. Karena rotasi objeknya lalu tinggal nol,
    //     `rotation.z` bebas dipakai sebagai PUTARAN GELINDING. Versi pertama
    //     memutar grup roda pada `rotation.x`, yaitu pada sumbu ARAH JALAN, jadi
    //     bannya berputar seperti koin yang diputar di tepinya. Ini pola yang
    //     sama persis dengan Raven-K dan GRD LTV-45.
    const wheels = [];
    for (const wx of [2.10, -0.30, -2.05]) for (const s of [-1, 1]) {
        const tyre = mk(group, G.wheel.tyre, M.rubber, wx, 0.62, s * 1.06);
        mk(tyre, G.wheel.rim, M.steel, 0, 0, 0, 0, s > 0 ? 0 : Math.PI);
        wheels.push(tyre);
    }

    const sx = RATIO.x * scale, sy = RATIO.y * scale;
    group.scale.set(sx, sy, RATIO.z * scale);
    batchRig(group, { key: 'barrel-dropper', margin: 1.6 });
    return {
        group, cargo, gate, warn, wheels, mats: M,
        // BIBIR PINTU BELAKANG dalam satuan DUNIA, relatif terhadap titik truk.
        // Barel yang dijatuhkan lahir persis di sini (2026-08-18, permintaan user
        // "buat agar pintu belakang mobil itu terbuka kemudian barel menggelinding
        // jatuh"), bukan di titik kira-kira: kalau tempat lahirnya tidak menempel
        // pada engsel yang baru saja membuka, animasinya berhenti terbaca sebagai
        // barel yang keluar DARI pintu itu.
        dropAnchor: { x: (bedX - 1.72) * sx, y: 1.52 * sy },
        dimensionsMeters: { ...BARREL_DROPPER_DIMENSIONS },
        dimensionsWorld: {
            length: BARREL_DROPPER_DIMENSIONS.length * scale,
            width: BARREL_DROPPER_DIMENSIONS.width * scale,
            height: BARREL_DROPPER_DIMENSIONS.height * scale,
        },
    };
}

// ===== RIG ==============================================================
// Seluruh mesh — truk maupun barel yang akan dijatuhkan — dibuat SEKALI di
// `createBarrelDropperRig` (aturan pool tetap Stage 8). Barel memakai
// `buildBarrelMesh()` bersama, jadi geometri/materialnya pun dipakai ulang dari
// entities/barrels.js dan tidak ada program shader baru yang bisa lahir.
export function createBarrelDropperRig(parent, scale = 7, trucks = 2, barrelSlots = 8) {
    // Semuanya diparenting ke ROOT DUNIA STAGE, bukan `scene`: seluruh dunia
    // campaign hidup berdampingan, dan hanya root stage aktif yang terlihat.
    const host = parent || scene;
    const rig = { trucks: [], barrels: [], scale, host };
    for (let i = 0; i < trucks; i++) {
        const parts = buildBarrelDropperMesh(scale);
        parts.group.visible = false; host.add(parts.group);
        rig.trucks.push({
            parts, active: false, hp: 0, maxHp: 0, phase: 'idle', t: 0,
            x: 0, z: 0, lane: 0, entryX: 0, entryViewEdgeX: 0, targetX: 0,
            dropped: 0, dropT: 0, gate: 0, hitT: 0, wreck: false, wreckT: 0,
            wheelPhase: 0, endless: false,
            // Sisa waktu pintu WAJIB tetap menganga (barel sedang keluar), lalu
            // sisa waktu penutupannya. Lihat `updateBarrelDroppers`.
            gateHold: 0, gateShut: 0,
        });
    }
    for (let i = 0; i < barrelSlots; i++) {
        // TONG BERBARING MELINTANG JALAN (2026-08-17, laporan user "barrel
        // menggelinding dengan posisi poros yang salah"). `buildBarrelMesh()`
        // berdiri tegak dengan alas di y=0 dan sumbunya +Y; versi pertama
        // memutarnya pada `rotation.z` sehingga tong TEGAK itu terguling ke
        // samping, bukan menggelinding. Sekarang tiap tong dibungkus PIVOT:
        //   * anaknya digeser -BH/2 supaya PUSAT tong tepat di titik pivot,
        //   * `pivot.rotation.x = PI/2` merebahkannya — sumbu tong (+Y lokal)
        //     jatuh ke sumbu z dunia, yaitu MELINTANG jalan,
        //   * `pivot.rotation.y` lalu menjadi putaran mengelilingi sumbu tong
        //     itu sendiri (Euler XYZ: sumbunya = Rx*(0,1,0) = +z dunia).
        // Itulah gelinding yang benar untuk benda yang bergerak di sumbu x.
        const barrel = buildBarrelMesh();
        barrel.position.y = -BARREL_HEIGHT / 2;
        const pivot = new THREE.Group();
        pivot.add(barrel);
        pivot.rotation.set(Math.PI / 2, 0, 0);
        pivot.visible = false;
        rig.barrels.push({
            mesh: pivot, entry: null, inScene: false, lane: 0,
            // Sisa waktu JATUH dari bibir pintu ke aspal; 0 = sudah mendarat.
            fall: 0, fallDur: 0, fromY: 0,
        });
    }
    return rig;
}

// Toleransi "sudah sejajar" untuk melepas barel: cukup longgar agar truk tetap
// bisa menjatuhkan muatannya saat player menggeser-geser lajur, cukup ketat agar
// barelnya selalu terlihat keluar dari bak truk itu sendiri.
const ALIGN_TOL = 0.6;
// Kemiringan tong saat baru lepas dari bibir pintu: ia menggelinding TURUN dari
// bak, jadi ia mulai setengah berdiri lalu MEREBAH tepat saat menyentuh aspal.
// Dikerjakan pada `rotation.x` (sumbu rebahnya sendiri), bukan `rotation.z`,
// supaya tong tak pernah terlihat terguling ke samping.
const DROP_TIP = 0.8;
// Satu pantulan kecil setelah mendarat, sebagai pecahan dari radius tong.
const DROP_BOUNCE = 0.3, BOUNCE_AT = 0.78;
function dropFallSec() { return CFG.campaign.stage8.barrelDropper.dropFallSec || 0.34; }
function dropCloseSec() { return CFG.campaign.stage8.barrelDropper.dropCloseSec || 0.3; }

function freeTruck(rig) { return rig.trucks.find(t => !t.active); }
function freeBarrel(rig) { return rig.barrels.find(b => !b.entry); }

function setGate(t, k) {
    t.gate = clamp(k, 0, 1);
    // Pintu berengsel di tepi bawah: membuka = jatuh ke belakang-bawah.
    t.parts.gate.rotation.z = -t.gate * 1.45;
    const lit = EMISSIVE_MAX * 0.8 * t.gate;
    for (const w of t.parts.warn) w.material.emissiveIntensity = lit;
}

// Satu siklus pintu belakang. `telegraph` = bukaan yang diminta fase truk
// (aba-aba menjelang barel berikutnya); tahap MENAHAN dan MENUTUP selalu
// mendahuluinya, supaya penutupan setelah sebuah barel tak pernah terpotong.
// Bukaan pintu yang DIMINTA oleh hitungan mundur barel berikutnya: menganga
// penuh saat hitungannya habis. Dipakai fase `approach` maupun `drop`, supaya
// truk tiba dengan pintu yang sudah membuka.
function gateTelegraph(t, C) {
    const tele = C.dropTelegraphSec || 0.7;
    return t.dropT < tele ? 1 - Math.max(0, t.dropT) / tele : 0;
}

function runGate(t, dt, telegraph) {
    if (t.gateHold > 0) { t.gateHold = Math.max(0, t.gateHold - dt); setGate(t, 1); return; }
    if (t.gateShut > 0) {
        t.gateShut = Math.max(0, t.gateShut - dt);
        setGate(t, t.gateShut / Math.max(0.01, dropCloseSec())); return;
    }
    setGate(t, telegraph);
}

function showCargo(t) {
    const n = t.parts.cargo.length;
    // Truk MENETAP tak pernah kehabisan muatan, jadi baknya berputar per batch:
    // drumnya tetap habis satu per satu (itu yang membuat menembaknya terasa
    // berarti) lalu terisi lagi, bukan tampak kosong selamanya.
    const left = t.endless ? n - (t.dropped % n) : n - t.dropped;
    for (let i = 0; i < n; i++)
        t.parts.cargo[i].visible = !t.wreck && i < left;
}

export function resetBarrelDroppers(rig) {
    if (!rig) return;
    for (const t of rig.trucks) {
        t.active = false; t.phase = 'idle'; t.t = 0; t.hp = 0; t.dropped = 0;
        t.dropT = 0; t.hitT = 0; t.wreck = false; t.wreckT = 0;
        t.gateHold = 0; t.gateShut = 0; t.endless = false;
        restoreVehicle(t.parts);
        t.parts.group.visible = false;
        for (const m of t.parts.cargo) m.visible = true;
        t.wheelPhase = 0;
        for (const w of t.parts.wheels) w.rotation.z = 0;
        t.parts.group.rotation.set(0, 0, 0);
        setGate(t, 0);
    }
    for (const b of rig.barrels) releaseBarrel(rig, b);
}

// Lepaskan slot barel: keluarkan entry dari array `barrels` bersama (kalau masih
// ada di sana) dan kembalikan mesh-nya ke pool tanpa di-dispose. Mesh dilepas
// dari INDUKNYA SENDIRI, bukan dari `scene` — `detonateBarrel` memanggil
// `scene.remove(mesh)` yang tidak berpengaruh pada mesh milik root stage, jadi
// pembersihannya harus dilakukan di sini.
function releaseBarrel(rig, slot) {
    if (slot.entry) {
        const i = barrels.indexOf(slot.entry);
        if (i >= 0) barrels.splice(i, 1);
    }
    slot.entry = null; slot.fall = 0; slot.fallDur = 0;
    if (slot.mesh.parent) slot.mesh.parent.remove(slot.mesh);
    slot.inScene = false; slot.mesh.visible = false;
}

// Jarak hidup satu barel: dari `leadOffset` di depan player sampai dibuang di
// belakangnya (lihat `updateBarrelDroppers`). Dipakai untuk MENURUNKAN ukuran
// pool, karena truk MENETAP menjatuhkan barel tanpa henti dan pool yang dipatok
// akan kelaparan diam-diam.
export const BARREL_TRAIL_UNITS = 320;
export function barrelSlotsNeeded(maxTrucks) {
    const C = CFG.campaign.stage8.barrelDropper, S = CFG.campaign.stage8;
    const lifeSec = ((C.leadOffset || 150) + BARREL_TRAIL_UNITS) / Math.max(1, S.roadSpeed);
    const perTruck = Math.ceil(lifeSec / Math.max(0.05, C.dropGapSec)) + 1;
    return Math.max(8, Math.max(1, maxTrucks) * perTruck);
}

export function activeBarrelDroppers(rig) {
    return rig ? rig.trucks.filter(t => t.active && !t.wreck).length : 0;
}
export function activeDroppedBarrels(rig) {
    return rig ? rig.barrels.filter(b => b.entry).length : 0;
}

// ===== SPAWN ============================================================
// SELALU dari ujung DEPAN dan selalu di luar tapak pandang: `viewMaxX` datang
// dari `groundViewExtents` milik stage, sama seperti carrier Raven-K.
export function spawnBarrelDropper(rig, ctx, opts = {}) {
    const C = CFG.campaign.stage8.barrelDropper;
    // Cap aktifnya boleh ditimpa pemanggil: duel bos memakai capnya sendiri.
    const cap = opts.maxActive != null ? opts.maxActive : (C.maxActive || 1);
    if (!rig || activeBarrelDroppers(rig) >= cap) return null;
    const t = freeTruck(rig); if (!t) return null;
    t.endless = !!opts.endless;
    t.active = true; t.wreck = false; t.wreckT = 0; t.phase = 'approach'; t.t = 0;
    t.hp = t.maxHp = C.hp; t.dropped = 0; t.dropT = C.armSec; t.hitT = 0;
    t.lane = ctx.laneIndex;
    t.entryViewEdgeX = ctx.viewFocusX + ctx.viewMaxX;
    // `roadMaxX` dan tepi pandang sama-sama berjangkar di pusat arena, sedangkan
    // targetnya tetap mengikuti player. Truk harus lahir di luar keduanya.
    t.entryX = Math.max(ctx.roadMaxX,
        t.entryViewEdgeX + (ctx.offscreenMargin || 0));
    t.targetX = ctx.playerX + C.leadOffset;
    t.x = t.entryX; t.z = ctx.laneZ(ctx.laneIndex);
    t.parts.group.position.set(t.x, 0, t.z);
    t.parts.group.rotation.set(0, 0, 0);
    t.parts.group.visible = true;
    setGate(t, 0); showCargo(t);
    return t;
}

// ===== BAREL ============================================================
// Barel yang dijatuhkan MASUK ke array `barrels` bersama, jadi seluruh sistem
// yang sudah ada (sweep peluru, ledakan, rambatan, damage) langsung berlaku.
function dropBarrel(rig, t, ctx) {
    const C = CFG.campaign.stage8.barrelDropper;
    const slot = freeBarrel(rig); if (!slot) return false;
    // LAHIR DI BIBIR PINTU BELAKANG yang barusan membuka, bukan di titik
    // kira-kira di belakang truk (2026-08-18, permintaan user).
    const bedX = t.x + t.parts.dropAnchor.x;
    const bedY = Math.max(BARREL_RADIUS, t.parts.dropAnchor.y);
    // Lajur TRUK — yang sudah mengejar lajur player dan sejajar dengannya
    // (aturan 2) — lalu disnap ke pusat lajur itu.
    const lane = t.lane, z = ctx.laneZ(lane);
    slot.lane = lane;
    // Masih SETENGAH BERDIRI di atas bibir pintu; ia merebah saat mendarat.
    slot.fallDur = Math.max(0.01, dropFallSec());
    slot.fall = slot.fallDur; slot.fromY = bedY;
    slot.mesh.position.set(bedX, bedY, z);
    slot.mesh.rotation.set(Math.PI / 2 - DROP_TIP, 0, 0);
    slot.mesh.visible = true;
    if (!slot.inScene) { rig.host.add(slot.mesh); slot.inScene = true; }
    // `y` = titik pusat ledakan; ia ikut turun bersama tongnya.
    slot.entry = { mesh: slot.mesh, x: bedX, z, y: bedY, groundY: 0, hp: C.barrelHp };
    barrels.push(slot.entry);
    spawnGroundPuff(bedX, z, 0x8a7a5a, 5, 1.2);
    t.dropped++; showCargo(t);
    return true;
}

// ===== UPDATE ===========================================================
// ctx: { dt, playerX, playerZ, laneIndex, laneZ, roadSpeed, viewMaxX, roadEdge,
//        offscreenMargin, dropping, canHit, onKill }
export function updateBarrelDroppers(rig, ctx) {
    if (!rig) return;
    const C = CFG.campaign.stage8.barrelDropper;
    const dt = ctx.dt, ground = ctx.roadSpeed * dt;

    // --- Barel: DIAM DI ASPAL, jadi ia menyapu mundur tepat pada laju tanah.
    for (const slot of rig.barrels) {
        const e = slot.entry; if (!e) continue;
        // `detonateBarrel` (ditembak player / rambatan) sudah mengeluarkannya
        // dari `barrels`; slotnya tinggal dibebaskan.
        if (barrels.indexOf(e) < 0) { releaseBarrel(rig, slot); continue; }
        const prevX = e.x;
        // JATUH DARI BIBIR PINTU (2026-08-18, permintaan user "barel
        // menggelinding jatuh"). Selama masih di udara ia belum ikut aspal
        // sepenuhnya: ia baru saja lepas dari truk yang menahan posisi, jadi
        // laju mundurnya MERAMBAT NAIK ke laju tanah — kalau ia langsung
        // disapu penuh, ia terlihat disentak ke belakang begitu muncul.
        if (slot.fall > 0) {
            slot.fall = Math.max(0, slot.fall - dt);
            const u = 1 - slot.fall / slot.fallDur;          // 0 -> 1
            e.x -= ground * (0.3 + 0.7 * u);
            if (u < BOUNCE_AT) {
                // Gravitasi: mulai pelan lalu makin cepat (kuadratik).
                const k = u / BOUNCE_AT;
                e.mesh.position.y = slot.fromY + (BARREL_RADIUS - slot.fromY) * k * k;
                // Merebah tepat saat menyentuh aspal.
                e.mesh.rotation.x = Math.PI / 2 - DROP_TIP * (1 - k);
            } else {
                // Satu pantulan kecil, lalu benar-benar diam di aspal.
                const b = (u - BOUNCE_AT) / (1 - BOUNCE_AT);
                e.mesh.position.y = BARREL_RADIUS
                    + BARREL_RADIUS * DROP_BOUNCE * 4 * b * (1 - b);
                e.mesh.rotation.x = Math.PI / 2;
            }
            if (slot.fall <= 0) { e.mesh.position.y = BARREL_RADIUS; e.mesh.rotation.x = Math.PI / 2; }
            e.y = e.mesh.position.y;
        } else e.x -= ground;
        e.mesh.position.x = e.x;
        // MENGGELINDING mengelilingi sumbu tong itu sendiri. Pivot sudah
        // direbahkan pada x (PI/2), jadi `rotation.y` berputar di sumbu z dunia
        // — poros yang benar untuk benda yang bergerak sepanjang x. Tandanya
        // positif karena tong bergerak ke -x: v = w*z_hat x R*y_hat = -w*R*x_hat.
        // Diambil dari PERPINDAHAN NYATA, bukan dari `ground`, supaya gelinding
        // tanpa slip tetap berlaku saat ia masih melambat di udara.
        e.mesh.rotation.y += (prevX - e.x) / Math.max(1, BARREL_RADIUS);
        // TABRAKAN: hanya kalau lajurnya benar-benar sama (aturan 4).
        const hitZ = CFG.campaign.stage8.laneWidth * 0.5 + BARREL_RADIUS;
        if (ctx.canHit && prevX >= ctx.playerX && e.x < ctx.playerX
            && Math.abs(e.z - ctx.playerZ) < hitZ) {
            detonateBarrel(e); releaseBarrel(rig, slot); continue;
        }
        if (e.x < ctx.playerX - BARREL_TRAIL_UNITS) releaseBarrel(rig, slot);
    }

    // --- Truk.
    for (const t of rig.trucks) {
        if (!t.active) continue;
        if (t.hitT > 0) t.hitT = Math.max(0, t.hitT - dt * 3);
        if (t.wreck) {
            // Bangkai mengerem lalu DIAM di aspal, sama seperti carrier Raven-K.
            t.x -= ctx.roadSpeed * dt * Math.max(1, 1.35 - t.wreckT * 0.7);
            t.wreckT += dt;
            t.parts.group.position.x = t.x;
            t.parts.group.rotation.z = Math.min(0.34, t.parts.group.rotation.z + dt * 0.5);
            if (t.wreckT >= (C.wreckSec || 3.5) || t.x < ctx.playerX - 320) {
                t.active = false; t.parts.group.visible = false;
                // Rig ini dipakai ulang oleh pengangkut berikutnya: pulihkan
                // seluruh keping dan catnya PERSIS, bukan mendekati.
                restoreVehicle(t.parts);
                t.parts.group.rotation.set(0, 0, 0);
            }
            continue;
        }
        t.t += dt;
        if (t.phase === 'approach') {
            t.x += (t.targetX - t.x) * Math.min(1, dt * (C.approachRate || 1.1));
            // MENGISI SENJATANYA SAMBIL TERBANG (2026-08-19, laporan user "ketika
            // mobil barel sudah mencapai posisinya, barel akan langsung
            // diturunkan. sekarang terasa ada jeda yang cukup lama"): hitungan
            // `armSec` dan bukaan pintunya berjalan SELAMA meluncur masuk, bukan
            // baru dimulai setelah sampai. Dulu keduanya menunggu fase `drop`,
            // jadi sesudah truk terlihat parkir masih ada 1,2 detik kosong
            // sebelum barel pertama keluar. Ia tetap tak menjatuhkan apa pun di
            // sini — syarat menjatuhkan tetap milik fase `drop` — jadi tak ada
            // barel yang lahir jauh di depan sana.
            t.dropT -= ctx.dropping ? dt : 0;
            runGate(t, dt, gateTelegraph(t, C));
            // "Sampai di posisinya" diukur dengan PANJANG TRUKNYA sendiri, bukan
            // angka 6 unit: pendekatannya melambat secara eksponensial, jadi ia
            // sudah terlihat parkir jauh sebelum ambang sesempit itu tercapai —
            // dan selisih itulah yang ikut terasa sebagai jeda.
            const parked = t.parts.dimensionsWorld.length * 0.4;
            if (Math.abs(t.x - t.targetX) < parked) t.phase = 'drop';
        } else if (t.phase === 'drop') {
            t.x += (t.targetX - t.x) * Math.min(1, dt * (C.approachRate || 1.1));
            t.dropT -= ctx.dropping ? dt : 0;
            // SATU SIKLUS PINTU PER BAREL (2026-08-18, permintaan user "pintu
            // belakang mobil itu terbuka kemudian barel menggelinding jatuh
            // kemudian pintu tertutup"). Tiga tahap yang saling mendahului,
            // diprioritaskan dari yang paling akhir supaya penutupannya tidak
            // langsung ditimpa oleh telegraph barel berikutnya:
            //   1. gateHold — barel sedang menggelinding turun, pintu MENGANGA,
            //   2. gateShut — pintu menutup mulus setelah barel mendarat,
            //   3. telegraph — pintu membuka lagi menjelang barel berikutnya.
            // Dulu tahap 1-2 tidak ada: pintu terbanting tertutup pada frame yang
            // sama dengan lahirnya barel, jadi tak pernah ada barel yang terlihat
            // KELUAR dari pintu itu.
            runGate(t, dt, gateTelegraph(t, C));
            // Barel baru lepas ketika truk benar-benar SEJAJAR dengan lajur yang
            // sedang dikejarnya; kalau belum, hitungannya menggantung di <= 0 dan
            // barel jatuh tepat pada frame ia sampai (aturan 2).
            const aligned = Math.abs(t.z - ctx.laneZ(t.lane))
                < CFG.campaign.stage8.laneWidth * ALIGN_TOL;
            if (t.dropT <= 0 && aligned && t.gateHold <= 0 && t.gateShut <= 0) {
                dropBarrel(rig, t, ctx); playSFX(sfxRamp, 0.6, t);
                t.dropT = C.dropGapSec;
                // Pintu menahan bukaannya selama barel masih meluncur turun,
                // baru kemudian menutup.
                t.gateHold = dropFallSec(); t.gateShut = dropCloseSec();
                setGate(t, 1);
                // Truk MENETAP tak pernah berlalu: ia hanya berhenti kalau
                // dihancurkan (aturan 6).
                if (!t.endless && t.dropped >= (C.dropCount || 3)) t.phase = 'depart';
            }
        } else if (t.phase === 'depart') {
            // Muatan terakhir tetap mendapat siklus pintunya sampai selesai —
            // ia tidak boleh terputus hanya karena truknya mulai memacu.
            runGate(t, dt, 0);
            // Habis muatan: memacu ke depan dan keluar layar. Ia bukan bagian
            // dari gerbang `groundPickupTarget`, jadi tak wajib dihancurkan.
            t.x += (C.departSpeed || 130) * dt;
            if (t.x > ctx.viewFocusX + ctx.viewMaxX + 120) {
                t.active = false; t.parts.group.visible = false;
            }
        }
        // Selama masih bermuatan ia MENGEJAR lajur player; sesudah muatannya
        // habis ia tinggal melaju lurus keluar layar.
        if (t.phase !== 'depart') t.lane = ctx.laneIndex;
        t.z += (ctx.laneZ(t.lane) - t.z) * Math.min(1, dt * 3.2);
        t.parts.group.position.set(t.x, 0, t.z);
        // Truk menahan posisi terhadap player, tetapi FISIKNYA melaju selaju
        // jalan — itulah laju yang harus terbaca di bannya.
        t.wheelPhase += dt * ctx.roadSpeed * 0.13;
        for (const w of t.parts.wheels) w.rotation.z = -t.wheelPhase;
        hum('hauler-' + rig.trucks.indexOf(t), engTruck, t, 0.6, t.phase === 'depart' ? 1.25 : 1);
    }
}

// ===== PELURU PLAYER -> TRUK ============================================
// Sweep segmen prev->kini seperti bos gunship: sebutir peluru rifle menempuh
// puluhan unit per frame, jadi tes titik per-frame akan menembusnya.
// Barelnya TIDAK diperiksa di sini — ia sudah ikut `barrelBulletHits()` bersama.
export function barrelDropperBulletHits(rig, onKill) {
    if (!rig) return;
    const C = CFG.campaign.stage8.barrelDropper;
    const live = rig.trucks.filter(t => t.active && !t.wreck);
    if (!live.length) return;
    const r2 = (C.hitRadius || 16) ** 2;
    for (let bi = bullets.length - 1; bi >= 0; bi--) {
        const b = bullets[bi], bx = b.mesh.position.x, bz = b.mesh.position.z;
        for (const t of live) {
            if (t.wreck) continue;
            if (segPointDist2(b.px, 0, b.pz, bx, 0, bz, t.x, 0, t.z) >= r2) continue;
            const dmg = b.damage != null ? b.damage : CFG.weapons.bulletDamage;
            stats.hits++; damageBarrelDropper(rig, t, dmg, onKill);
            if (b.explosive)
                explodeAt(new THREE.Vector3(bx, b.mesh.position.y, bz), b.explodeR, 1, b.boomSfx);
            scene.remove(b.mesh); bullets.splice(bi, 1);
            break;
        }
    }
}

export function damageBarrelDropper(rig, t, dmg, onKill) {
    if (!t || !t.active || t.wreck) return false;
    t.hp -= Math.max(1, dmg); t.hitT = 1;
    if (t.hp <= 0) killBarrelDropper(rig, t, onKill);
    return true;
}

function killBarrelDropper(rig, t, onKill) {
    t.hp = 0; t.wreck = true; t.wreckT = 0; t.phase = 'wreck';
    setGate(t, 0); showCargo(t);
    // Muatan yang tersisa ikut meledak — itulah alasan truknya layak ditembak
    // lebih awal daripada dibiarkan menjatuhkan seluruh barelnya.
    explodeAt(new THREE.Vector3(t.x, 8, t.z), 0.1, 0, sfxVehicleExplode);
    // Nada genangan HITAM, bukan default hijau: hanya robot yang punya coolant
    // hijau (aturan user 2026-07-18), dan ini truk.
    spawnGibs(t.x, 8, t.z, 14, -1, 0, 2.0, PAL.gunmetal, 0.4, 0x141210);
    spawnGibs(t.x, 5, t.z, 8, 1, 0.4, 1.5, PAL.steel, 0.4, 0x141210);
    // HANCUR BERKEPING-KEPING (2026-08-18, permintaan user "mobil yang dikendarai
    // musuh juga hancur berkeping-keping") — sistem bangkai bersama, sama dengan
    // GRD LTV-45 dan carrier Raven-K. Yang khas truk ini: pintu belakang, muatan
    // drum yang tersisa dan rodanya benar-benar terlepas. Kemiringan sasis
    // diserahkan ke `updateBarrelDroppers`, yang sudah memiringkannya frame demi
    // frame sepanjang bangkainya mengerem.
    shatterVehicle(t.parts, {
        materials: t.parts.mats,
        loose: [t.parts.gate, ...t.parts.cargo, ...t.parts.wheels],
        tilt: { x: t.parts.group.rotation.x, z: t.parts.group.rotation.z }, sink: 0,
    });
    if (onKill) onKill(t);
}

export function clearBarrelDroppers(rig) {
    if (!rig) return;
    for (const t of rig.trucks) {
        t.active = false; t.wreck = false; t.endless = false;
        t.parts.group.visible = false;
        // Truk yang dibersihkan SELAGI jadi bangkai (mis. intro gunship dimulai)
        // memakai rig yang sama untuk pengangkut berikutnya — tanpa ini ia lahir
        // kembali dalam keadaan gosong dan berkeping-keping.
        restoreVehicle(t.parts);
        t.parts.group.rotation.set(0, 0, 0);
        t.dropped = 0; showCargo(t); setGate(t, 0);
    }
    for (const b of rig.barrels) releaseBarrel(rig, b);
}

export function barrelDropperDebug(rig) {
    if (!rig) return null;
    const C = CFG.campaign.stage8.barrelDropper;
    return {
        pools: { trucks: rig.trucks.length, barrels: rig.barrels.length },
        active: activeBarrelDroppers(rig), barrelsOut: activeDroppedBarrels(rig),
        hp: C.hp, barrelHp: C.barrelHp, everyPickups: C.everyPickups,
        dropCount: C.dropCount, dropGapSec: C.dropGapSec,
        cargoMax: BARREL_DROPPER_CARGO_MAX,
        trucks: rig.trucks.map(t => ({
            active: t.active, phase: t.phase, hp: t.hp, maxHp: t.maxHp,
            x: t.x, z: t.z, lane: t.lane, entryX: t.entryX,
            entryViewEdgeX: t.entryViewEdgeX, targetX: t.targetX,
            dropped: t.dropped, dropT: t.dropT, gate: t.gate, wreck: t.wreck,
            gateHold: t.gateHold, gateShut: t.gateShut, endless: !!t.endless,
            shattered: !!t.parts.shattered,
            shards: vehicleWreckDebug(t.parts).shards,
            poseSum: vehicleWreckDebug(t.parts).poseSum,
            partCount: vehicleWreckDebug(t.parts).parts,
            bodyHex: t.parts.mats.armor.color.getHex(),
            cargoVisible: t.parts.cargo.filter(m => m.visible).length,
            cargoSlots: t.parts.cargo.length,
            yaw: t.parts.group.rotation.y, wheelPhase: t.wheelPhase,
            wheelSpin: t.parts.wheels.length
                ? { x: t.parts.wheels[0].rotation.x, y: t.parts.wheels[0].rotation.y,
                    z: t.parts.wheels[0].rotation.z }
                : null,
            dimensionsMeters: { ...t.parts.dimensionsMeters },
        })),
        dropAnchor: rig.trucks[0]
            ? { ...rig.trucks[0].parts.dropAnchor } : null,
        dropped: rig.barrels.filter(b => b.entry).map(b => ({
            x: b.entry.x, z: b.entry.z, hp: b.entry.hp, lane: b.lane,
            y: b.mesh.position.y, airborne: b.fall > 0, fall: b.fall,
            spin: { x: b.mesh.rotation.x, y: b.mesh.rotation.y, z: b.mesh.rotation.z },
        })),
    };
}
