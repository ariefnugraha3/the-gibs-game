// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// DIROMBAK TOTAL 2026-07-16 — low-poly ringan & realistis: wastafel pedestal
// porselen dgn keran BERCUCURAN (riser tegak + cucuran mendatar di atas bak —
// dulu keran cuma silinder tegak tanpa cucuran + "air hologram" teal menyala).
// TANPA emissive. SEMUA MeshLambertMaterial (program shader sudah dipanaskan
// preload -> tanpa recompile & murah). Model lokal: lebar(x) 0.8, dalam(z)
// 0.5, tinggi 1.1, dasar pedestal di y=0.
// Warna mengikuti panduan gaya "GIBS 2045" (world/palette.js).

import { PAL, skin } from '../world/palette.js';
import { slab, lathe } from '../utils/meshKit.js';

export class Sink {
    constructor() {
        this.group = new THREE.Group();
        this.group.userData.name = "Sink";
        const porcMat = skin(new THREE.MeshLambertMaterial({ color: PAL.white }), -1, [0.85, 0, 0.1, 0.2]);
        const tapMat = skin(new THREE.MeshLambertMaterial({ color: PAL.steel }), -1, [0.85, 0.9, 0, 0.1]);
        const drainMat = skin(new THREE.MeshLambertMaterial({ color: PAL.ink }), -1, [0.7, 0.2, 0, 0]);

        const mk = (geo, mat, x, y, z) => {
            const m = new THREE.Mesh(geo, mat);
            m.position.set(x, y, z);
            this.group.add(m);
            return m;
        };

        lathe(this.group, porcMat, [[0, 0], [0.18, 0], [0.13, 0.12], [0.11, 0.4], [0.2, 0.58]], 12);  // pedestal (dasar y=0)
        slab(this.group, porcMat, 0.8, 0.25, 0.5, 0, 0.675, 0, 0.14, 0.05);
        slab(this.group, drainMat, 0.56, 0.012, 0.28, 0, 0.8, 0.05, 0.12, 0.004);            // bak cuci (top ~0.8)
        // Keran: riser tegak di belakang bak + cucuran mendatar menjorok ke bak
        mk(new THREE.CylinderGeometry(0.035, 0.035, 0.3, 6), tapMat, 0, 0.93, -0.18);
        mk(new THREE.BoxGeometry(0.05, 0.05, 0.22), tapMat, 0, 1.06, -0.08);
    }
    update(t) { }   // statis (kompat API)
}

/**
 * Drop-in builder wastafel. Model lokal: lebar(x) 0.8, dalam(z) 0.5, tinggi
 * 1.1, dasar pedestal di y=0. Di-skala NON-UNIFORM mengisi footprint sx×sz
 * dgn tinggi sy; berdiri di y=0.
 * @param {number} sx lebar dunia @param {number} sy tinggi @param {number} sz dalam
 * @returns {THREE.Group}
 */
export function buildFuturisticSinkMesh(sx, sy, sz) {
    const s = new Sink();
    s.group.scale.set(sx / 0.8, sy / 1.1, sz / 0.5);   // dasar model sudah di y=0
    const g = new THREE.Group();
    g.add(s.group);
    return g;
}

export default Sink;
