// TURBOFAN BERCOWL — satu implementasi untuk SEMUA pesawat campaign.
//
// Permintaan user 2026-08-27: "ini kan di masa depan, mana ada pesawat pakai
// baling-baling. buat agar semua pesawat pakai mesin jet." Nusantara 2045 tak
// memarkir turboprop, jadi ketiga pesawat yang ada di game (lima airliner
// Stage 9, transport hero Stage 9, dan pesawat kargo Stage 10) memakai modul
// ini alih-alih masing-masing menggambar bilahnya sendiri.
//
// Bedanya jet dan baling-baling bisa dituliskan dalam satu kalimat: KIPASNYA
// TERKURUNG DI DALAM COWL. Karena itu `fanRadius` di sini DITURUNKAN dari
// `cowlRadius` (`FAN_DUCT_RATIO`) dan tidak bisa dioper dari luar — tak ada
// stage yang bisa diam-diam menumbuhkan bilahnya keluar dan kembali menjadi
// baling-baling tanpa mengubah modul ini.
//
// Nacelle menghadap +z LOKAL (arah terbang). Pesawat yang badannya membujur di
// sumbu x cukup membungkusnya dengan grup ber-`rotation.y = PI/2`.

import { lathe } from '../../../utils/meshKit.js';

export const FAN_DUCT_RATIO = 0.8;

export const turbofanFanRadius = (cowlRadius) => cowlRadius * FAN_DUCT_RATIO;

const AXIS = { x: 90, y: 0, z: 0 };   // bubut dibuat di sumbu y, mesin menghadap +z

/**
 * Membangun satu nacelle turbofan pada (x, y, z) lokal `parent`, menghadap +z.
 * `mats` memakai peran, bukan nama material stage: cowl / lip / duct / hub /
 * fan / nozzle (semua opsional kecuali cowl, hub dan fan).
 * Mengembalikan `fan` — grup yang boleh diputar pada `rotation.z` untuk
 * menganimasikan kipasnya — beserta ukuran yang benar-benar terbangun.
 */
export function buildTurbofan(parent, mats, opts = {}) {
    const cowlR = Math.max(0.05, opts.cowlRadius || 1);
    const len = Math.max(cowlR * 2.2, opts.length || cowlR * 3.4);
    const fanR = turbofanFanRadius(cowlR);
    const blades = Math.max(6, opts.blades | 0 || 12);
    const lip = mats.lip || mats.cowl;
    const duct = mats.duct || mats.hub;
    const nozzle = mats.nozzle || mats.cowl;

    const g = new THREE.Group();
    g.position.set(opts.x || 0, opts.y || 0, opts.z || 0);
    parent.add(g);

    const seg = Math.max(18, (opts.radial || 14) + 4);
    const spin = (to, mat, prof, crease = 38) => {
        const m = lathe(to, mat, prof.map(([r, z]) => [r * cowlR, z * len]), seg, null, AXIS, crease);
        m.castShadow = true; m.receiveShadow = true;
        return m;
    };
    spin(g, mats.cowl, [[0.7, -0.44], [0.84, -0.3], [0.96, -0.1], [1, 0.12], [0.985, 0.34], [0.95, 0.43]]);
    spin(g, lip, [[0.95, 0.43], [0.925, 0.475], [0.885, 0.5], [0.845, 0.485], [0.82, 0.43]]);
    spin(g, duct, [[0.82, 0.43], [0.81, 0.3], [0.81, 0.12]]);
    spin(g, duct, [[0.81, 0.13], [0, 0.13]]);
    spin(g, lip, [[0.985, -0.03], [1.012, -0.02], [1.012, 0.0], [0.99, 0.01]]);
    // saluran bypass gelap, lalu nozzle inti dan sumbat ekor
    spin(g, duct, [[0.7, -0.44], [0.66, -0.4], [0.5, -0.36]]);
    spin(g, nozzle, [[0.36, -0.6], [0.4, -0.59], [0.5, -0.46], [0.54, -0.34]]);
    spin(g, mats.hub, [[0, -0.76], [0.1, -0.7], [0.24, -0.58], [0.3, -0.5]]);

    // Muka kipas: TERKURUNG di dalam cowl. Bilahnya berpusat di hub sehingga
    // satu lengan menghasilkan dua bilah — `blades` lengan = 2x bilah terlihat.
    const fan = new THREE.Group();
    fan.position.z = len * 0.24;
    g.add(fan);
    const spinner = lathe(fan, mats.hub, [[fanR * 0.27, -fanR * 0.1], [fanR * 0.25, fanR * 0.12], [fanR * 0.16, fanR * 0.36], [0, fanR * 0.52]], 12, null, AXIS);
    spinner.castShadow = true;
    for (let i = 0; i < blades; i++) {
        const arm = new THREE.Group();
        arm.rotation.z = i * Math.PI / blades;
        for (const s of [-1, 1]) {
            const blade = new THREE.Mesh(
                new THREE.BoxGeometry(fanR * 0.26, fanR * 0.76, fanR * 0.03), mats.fan);
            blade.position.y = s * fanR * 0.62;
            blade.rotation.y = s * 0.62;
            arm.add(blade);
        }
        fan.add(arm);
    }

    return { group: g, fan, cowlRadius: cowlR, fanRadius: fanR, length: len, blades };
}
