// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// DIROMBAK TOTAL 2026-07-16 — low-poly ringan & realistis: meja kantor dgn
// top slab + 2 panel kaki samping + panel penutup belakang + monitor
// (alas/leher/layar, DUDUK di meja — bukan melayang) + keyboard 1 lempeng
// (dulu ~60 mesh: grid 45 tombol, kaki miring + pad glow, top kaca).
// SEMUA MeshLambertMaterial (program shader sudah dipanaskan preload ->
// tanpa recompile & murah). Model lokal: lebar(x) 6, dalam(z) 3, permukaan
// meja di y≈1.5 (kalibrasi builder LAMA dipertahankan), dasar kaki di y=0.
// Warna mengikuti panduan gaya "GIBS 2045" (world/palette.js).

import { PAL, skin } from '../world/palette.js';
import { slab } from '../utils/meshKit.js';

export class FuturisticDesk {
    constructor() {
        this.group = new THREE.Group();
        this.buildDesk();
    }

    buildDesk() {
        const topMat = skin(new THREE.MeshLambertMaterial({ color: PAL.wood }), 'wood', [0.5, 0, 0.6, 0.3]);
        const frameMat = skin(new THREE.MeshLambertMaterial({ color: PAL.steel }), -1, [0.5, 0.4, 0.6, 0.4]);
        const darkMat = skin(new THREE.MeshLambertMaterial({ color: PAL.ink }), -1, [0.55, 0.1, 0.5, 0.2]);
        const paperMat = skin(new THREE.MeshLambertMaterial({ color: PAL.white }), -1, [0.2, 0, 0, 0.1]);
        const screenMat = new THREE.MeshLambertMaterial({ color: PAL.screenBg, emissive: PAL.tech, emissiveIntensity: 0.7 });
        const mk = (geo, mat, x, y, z) => {
            const m = new THREE.Mesh(geo, mat);
            m.position.set(x, y, z);
            this.group.add(m);
            return m;
        };
        const sl = (mat, ...a) => slab(this.group, mat, ...a);

        sl(topMat, 6, 0.14, 3, 0, 1.53, 0, 0.16, 0.04);
        // laci di kanan, rangka baja di kiri, panel penutup di belakang
        sl(frameMat, 1.5, 1.4, 2.5, 2.05, 0.76, -0.1, 0.06, 0.03);
        for (const y of [0.34, 0.78, 1.2]) {
            mk(new THREE.BoxGeometry(1.38, 0.38, 0.05), darkMat, 2.05, y, 1.17);
            mk(new THREE.BoxGeometry(0.5, 0.05, 0.06), frameMat, 2.05, y + 0.09, 1.21);
        }
        for (const z of [-1.2, 1.15]) mk(new THREE.BoxGeometry(0.16, 1.44, 0.16), frameMat, -2.7, 0.73, z);
        mk(new THREE.BoxGeometry(0.12, 0.12, 2.3), frameMat, -2.7, 1.38, 0);
        mk(new THREE.BoxGeometry(4.1, 0.8, 0.07), frameMat, -0.65, 1.02, -1.3);

        // monitor lebar di atas kaki pipih
        sl(darkMat, 0.9, 0.05, 0.5, 0, 1.63, -0.85, 0.14, 0.02);
        mk(new THREE.BoxGeometry(0.12, 0.5, 0.08), darkMat, 0, 1.87, -0.98);
        const scr = new THREE.Group();
        scr.position.set(0, 2.38, -0.9);
        scr.rotation.x = -0.1;
        scr.add(new THREE.Mesh(new THREE.BoxGeometry(1.9, 0.98, 0.09), darkMat));
        this.monitor = new THREE.Mesh(new THREE.BoxGeometry(1.8, 0.86, 0.02), screenMat);
        this.monitor.position.z = 0.05;
        scr.add(this.monitor);
        this.group.add(scr);

        this.keyboard = sl(darkMat, 1.6, 0.05, 0.5, 0, 1.63, 0.35, 0.06, 0.02);
        sl(darkMat, 0.18, 0.06, 0.28, 1.08, 1.63, 0.38, 0.08, 0.03);
        mk(new THREE.BoxGeometry(0.72, 0.03, 0.95), paperMat, -1.75, 1.615, 0.2).rotation.y = 0.24;
        mk(new THREE.BoxGeometry(0.72, 0.03, 0.95), paperMat, -1.95, 1.64, 0.05).rotation.y = -0.12;
        mk(new THREE.CylinderGeometry(0.12, 0.1, 0.2, 10), paperMat, 1.95, 1.7, -0.55);
    }

    update(time) {
        const pulse = (Math.sin(time * 3) * 0.5) + 0.5;
        this.monitor.material.emissiveIntensity = 0.4 + pulse * 0.3;
    }
}

/**
 * Drop-in builder untuk "object meja" (dipakai furnitur meja stage 1/2/3).
 * Model lokal: lebar(x) 6, dalam(z) 3, permukaan meja di y≈1.5, kaki dari y=0.
 * Di-skala NON-UNIFORM agar tepat mengisi footprint (sx×sz) blocker & permukaan
 * meja duduk di ketinggian sy; berdiri di y=0 (siap ditaruh di posisi sel).
 * @param {number} sx  lebar dunia (sumbu X)
 * @param {number} sy  tinggi permukaan meja (= top blocker)
 * @param {number} sz  kedalaman dunia (sumbu Z)
 * @returns {THREE.Group}
 */
export function buildFuturisticDeskMesh(sx, sy, sz) {
    const d = new FuturisticDesk();
    d.group.scale.set(sx / 6, sy / 1.5, sz / 3);
    const g = new THREE.Group();
    g.add(d.group);
    return g;
}

export default FuturisticDesk;
