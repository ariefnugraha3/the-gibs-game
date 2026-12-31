// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// DIROMBAK TOTAL 2026-07-16 — low-poly ringan & realistis: papan dudukan +
// 2 kaki kotak menapak lantai (dulu "hover pad" silinder glow melayang —
// tidak sesuai kenyataan). SEMUA MeshLambertMaterial (program shader sudah
// dipanaskan preload -> tanpa recompile & murah di-render).
// Model lokal: lebar(x) 2, dalam(z) 0.5, tinggi 0.55, dasar kaki di y=0.
// Warna mengikuti panduan gaya "GIBS 2045" (world/palette.js).

import { PAL, skin } from '../world/palette.js';
import { slab } from '../utils/meshKit.js';

export class Bench {
    constructor() {
        this.group = new THREE.Group();
        this.group.userData.name = "Bench";
        const seatMat = skin(new THREE.MeshLambertMaterial({ color: PAL.wood }), 'wood', [0.4, 0, 0.7, 0.5]);
        const legMat = skin(new THREE.MeshLambertMaterial({ color: PAL.steel }), -1, [0.5, 0.5, 0.6, 0.5]);
        const mk = (geo, mat, x, y, z) => {
            const m = new THREE.Mesh(geo, mat);
            m.position.set(x, y, z);
            this.group.add(m);
            return m;
        };
        const sl = (mat, ...a) => slab(this.group, mat, ...a);

        for (const z of [-0.17, 0, 0.17]) sl(seatMat, 2, 0.07, 0.145, 0, 0.515, z, 0.03, 0.014);
        for (const x of [-0.72, 0.72]) {
            mk(new THREE.BoxGeometry(0.09, 0.05, 0.48), legMat, x, 0.455, 0);
            mk(new THREE.BoxGeometry(0.09, 0.05, 0.48), legMat, x, 0.025, 0);
            for (const z of [-0.19, 0.19]) mk(new THREE.BoxGeometry(0.07, 0.42, 0.05), legMat, x, 0.24, z);
        }
        mk(new THREE.BoxGeometry(1.4, 0.05, 0.05), legMat, 0, 0.18, 0);
    }
    update(t) { }
}

/**
 * Drop-in builder bangku (dipakai furnitur stage campaign). Model lokal:
 * lebar(x) 2, dalam(z) 0.5, tinggi 0.55, dasar kaki di y=0. Di-skala
 * NON-UNIFORM mengisi footprint sx×sz dgn tinggi sy; berdiri di y=0.
 * @param {number} sx lebar dunia @param {number} sy tinggi @param {number} sz dalam
 * @returns {THREE.Group}
 */
export function buildFuturisticBenchMesh(sx, sy, sz) {
    const b = new Bench();
    b.group.scale.set(sx / 2, sy / 0.55, sz / 0.5);   // dasar model sudah di y=0
    const g = new THREE.Group();
    g.add(b.group);
    return g;
}

export default Bench;
