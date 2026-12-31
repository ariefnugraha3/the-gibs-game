// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// DIROMBAK TOTAL 2026-07-16 — low-poly ringan & realistis: sofa dgn rangka,
// SANDARAN TANGAN kiri-kanan (dulu tidak ada!), 3 bantalan duduk + 3 bantalan
// punggung kain merah-bata (dulu bantalan glow magenta). TANPA emissive.
// SEMUA MeshLambertMaterial (program shader sudah dipanaskan preload ->
// tanpa recompile & murah). Model lokal: lebar(x) 2.5, dalam(z) 1.0,
// tinggi 1.25, dasar rangka di y=0.
// Warna mengikuti panduan gaya "GIBS 2045" (world/palette.js).

import { PAL, skin } from '../world/palette.js';
import { slab } from '../utils/meshKit.js';

export class Sofa {
    constructor() {
        this.group = new THREE.Group();
        this.group.userData.name = "Sofa";
        const frameMat = skin(new THREE.MeshLambertMaterial({ color: PAL.ink }), 'fabric', [0.2, 0, 0, 0.4]);
        const fabricMat = skin(new THREE.MeshLambertMaterial({ color: PAL.hazard }), 'fabric', [0.16, 0, 0, 0.5]);
        const footMat = skin(new THREE.MeshLambertMaterial({ color: PAL.wood }), 'wood', [0.4, 0, 0, 0.3]);
        const mk = (geo, mat, x, y, z) => {
            const m = new THREE.Mesh(geo, mat);
            m.position.set(x, y, z);
            this.group.add(m);
            return m;
        };
        const sl = (mat, ...a) => slab(this.group, mat, ...a);

        for (const x of [-1.1, 1.1]) for (const z of [-0.36, 0.38]) mk(new THREE.BoxGeometry(0.1, 0.12, 0.1), footMat, x, 0.06, z);
        sl(frameMat, 2.5, 0.38, 0.95, 0, 0.3, 0.02, 0.08, 0.04);
        sl(frameMat, 2.4, 0.8, 0.24, 0, 0.82, -0.37, 0.1, 0.08);
        for (const x of [-1.12, 1.12]) sl(frameMat, 0.26, 0.56, 0.95, x, 0.66, 0.02, 0.1, 0.08);
        for (const x of [-0.66, 0, 0.66]) {
            sl(fabricMat, 0.64, 0.2, 0.72, x, 0.58, 0.1, 0.1, 0.07);
            sl(fabricMat, 0.62, 0.54, 0.2, x, 0.94, -0.2, 0.08, 0.08, { x: -9, y: 0, z: 0 });
        }
    }
    update(t) { }
}

/**
 * Drop-in builder sofa. Model lokal: lebar(x) 2.5, dalam(z) 1.0, tinggi 1.25
 * (dasar di y=0). Di-skala NON-UNIFORM mengisi footprint sx×sz dgn tinggi sy;
 * berdiri di y=0.
 * @param {number} sx lebar dunia @param {number} sy tinggi @param {number} sz dalam
 * @returns {THREE.Group}
 */
export function buildFuturisticSofaMesh(sx, sy, sz) {
    const s = new Sofa();
    s.group.scale.set(sx / 2.5, sy / 1.25, sz / 1.0);   // dasar sofa sudah di y=0
    const g = new THREE.Group();
    g.add(s.group);
    return g;
}

export default Sofa;
