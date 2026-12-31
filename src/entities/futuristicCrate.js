// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// DIROMBAK 2026-07-16 — low-poly ringan & realistis: badan krat + TUTUP di
// atasnya + tepi marka amber (LineSegments, bukan mesh). SEMUA
// MeshLambertMaterial (program shader sudah dipanaskan preload -> tanpa
// recompile & murah). Model lokal: kubus 1.2, dasar di y=0 (tutup y≈1.2).
// Warna mengikuti panduan gaya "GIBS 2045" (world/palette.js).

import { PAL, skin } from '../world/palette.js';
import { slab } from '../utils/meshKit.js';

export class Crate {
    constructor() {
        this.group = new THREE.Group();
        this.group.userData.name = "Crate";
        const bodyMat = skin(new THREE.MeshLambertMaterial({ color: PAL.gunmetal }), 'corrugated', [0.42, 0.25, 0.7, 0.7]);
        const lidMat = skin(new THREE.MeshLambertMaterial({ color: PAL.ink }), -1, [0.46, 0.15, 0.7, 0.6]);
        const capMat = skin(new THREE.MeshLambertMaterial({ color: PAL.amberDim }), -1, [0.44, 0.1, 0.8, 0.6]);
        const latchMat = skin(new THREE.MeshLambertMaterial({ color: PAL.steel }), -1, [0.6, 0.6, 0.5, 0.4]);
        const mk = (geo, mat, x, y, z) => {
            const m = new THREE.Mesh(geo, mat);
            m.position.set(x, y, z);
            this.group.add(m);
            return m;
        };
        const sl = (mat, ...a) => slab(this.group, mat, ...a);

        mk(new THREE.BoxGeometry(1.14, 1.0, 1.14), bodyMat, 0, 0.56, 0);
        sl(lidMat, 1.2, 0.09, 1.2, 0, 0.05, 0, 0.05, 0.02);
        sl(lidMat, 1.2, 0.14, 1.2, 0, 1.13, 0, 0.06, 0.03);
        sl(lidMat, 0.8, 0.03, 0.8, 0, 1.21, 0, 0.1, 0.01);
        for (const x of [-0.55, 0.55]) for (const z of [-0.55, 0.55]) mk(new THREE.BoxGeometry(0.13, 1.0, 0.13), capMat, x, 0.56, z);
        for (const z of [-0.59, 0.59]) for (const x of [-0.28, 0.28]) mk(new THREE.BoxGeometry(0.1, 0.22, 0.05), latchMat, x, 1.0, z);
    }
    update(t) { }
}

/**
 * Drop-in builder krat (cover stage campaign). Model lokal: 1.2×1.2×1.2,
 * dasar di y=0. Di-skala NON-UNIFORM mengisi footprint sx×sz dgn tinggi sy;
 * berdiri di y=0.
 * @param {number} sx lebar dunia @param {number} sy tinggi @param {number} sz dalam
 * @returns {THREE.Group}
 */
export function buildFuturisticCrateMesh(sx, sy, sz) {
    const c = new Crate();
    c.group.scale.set(sx / 1.2, sy / 1.2, sz / 1.2);   // dasar model sudah di y=0
    const g = new THREE.Group();
    g.add(c.group);
    return g;
}

export default Crate;
