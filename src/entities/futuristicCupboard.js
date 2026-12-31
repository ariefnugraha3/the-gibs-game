// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// DIROMBAK TOTAL 2026-07-16 — low-poly ringan & realistis: lemari arsip
// berkaki plinth dgn 2 pintu berdaun + gagang + strip status kecil (dulu
// kotak berongga 5 dinding + 3 rak isi server/vial/artefak melayang + pintu
// kaca geser + hover-pad + PointLight ~30 mesh). SEMUA MeshLambertMaterial
// (program shader sudah dipanaskan preload -> tanpa recompile & murah).
// TANPA PointLight sama sekali. Model lokal: lebar(x) 2, dalam(z) 1.9,
// tinggi 3.9, dasar plinth di y=0 (pintu menghadap +z).
// Warna mengikuti panduan gaya "GIBS 2045" (world/palette.js).

import { PAL, skin } from '../world/palette.js';
import { slab } from '../utils/meshKit.js';

export class FuturisticCupboard {
    constructor() {
        this.group = new THREE.Group();
        this.buildCupboard();
    }

    buildCupboard() {
        const bodyMat = skin(new THREE.MeshLambertMaterial({ color: PAL.steel }), -1, [0.46, 0.35, 0.7, 0.6]);
        const doorMat = skin(new THREE.MeshLambertMaterial({ color: PAL.gunmetal }), -1, [0.5, 0.3, 0.7, 0.55]);
        const darkMat = skin(new THREE.MeshLambertMaterial({ color: PAL.ink }), -1, [0.3, 0, 0, 0.4]);
        const tagMat = skin(new THREE.MeshLambertMaterial({ color: PAL.white }), -1, [0.2, 0, 0, 0.2]);
        const ledMat = new THREE.MeshLambertMaterial({ color: PAL.tech, emissive: PAL.tech, emissiveIntensity: 0.7 });
        const mk = (geo, mat, x, y, z) => {
            const m = new THREE.Mesh(geo, mat);
            m.position.set(x, y, z);
            this.group.add(m);
            return m;
        };
        const sl = (mat, ...a) => slab(this.group, mat, ...a);

        mk(new THREE.BoxGeometry(1.9, 0.14, 1.7), darkMat, 0, 0.07, 0);
        mk(new THREE.BoxGeometry(2.0, 3.68, 1.8), bodyMat, 0, 1.98, 0);
        sl(bodyMat, 2.06, 0.1, 1.9, 0, 3.85, 0, 0.06, 0.03);
        for (const s of [-1, 1]) {
            mk(new THREE.BoxGeometry(0.93, 3.44, 0.07), doorMat, s * 0.49, 1.97, 0.93);
            for (const y of [3.36, 3.22, 3.08]) mk(new THREE.BoxGeometry(0.5, 0.05, 0.03), darkMat, s * 0.49, y, 0.97);
            mk(new THREE.BoxGeometry(0.06, 0.6, 0.08), bodyMat, s * 0.12, 1.95, 0.98);
            mk(new THREE.BoxGeometry(0.4, 0.2, 0.02), tagMat, s * 0.49, 2.72, 0.975);
        }
        mk(new THREE.BoxGeometry(0.18, 0.05, 0.03), ledMat, 0.62, 3.6, 0.965);
    }

    update(t) { }
}

/**
 * Drop-in builder lemari/rak (cupboard). Model lokal: lebar(x) 2, dalam(z) 1.9,
 * tinggi 3.9, dasar di y=0. Di-skala NON-UNIFORM mengisi footprint sx×sz dgn
 * tinggi sy; berdiri di y=0. Tanpa PointLight.
 * @param {number} sx lebar dunia @param {number} sy tinggi @param {number} sz dalam
 * @returns {THREE.Group}
 */
export function buildFuturisticCupboardMesh(sx, sy, sz) {
    const c = new FuturisticCupboard();
    c.group.scale.set(sx / 2, sy / 3.9, sz / 1.9);   // dasar model sudah di y=0
    const g = new THREE.Group();
    g.add(c.group);
    return g;
}

export default FuturisticCupboard;
