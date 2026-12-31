// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// DIROMBAK TOTAL 2026-07-16 — low-poly ringan & realistis: meja rapat top
// kayu jati + 2 pedestal kotak + hub kabel/media teal di tengah permukaan
// (dulu 2× ExtrudeGeometry rounded-rect ber-bevel + proyektor hologram +
// bola data + kerucut sinar + 8 terminal glow — berat & tak realistis).
// SEMUA MeshLambertMaterial (program shader sudah dipanaskan preload ->
// tanpa recompile & murah). Model lokal: lebar(x) 7, dalam(z) 3.5, permukaan
// di y≈1.5 (kalibrasi builder LAMA dipertahankan), dasar pedestal di y=0.
// Warna mengikuti panduan gaya "GIBS 2045" (world/palette.js).

import { PAL, skin } from '../world/palette.js';
import { slab } from '../utils/meshKit.js';

export class FuturisticMeetingTable {
    constructor() {
        this.group = new THREE.Group();
        this.buildTable();
    }

    buildTable() {
        const topMat = skin(new THREE.MeshLambertMaterial({ color: PAL.wood }), 'wood', [0.56, 0, 0.6, 0.25]);
        const legMat = skin(new THREE.MeshLambertMaterial({ color: PAL.ink }), -1, [0.5, 0.3, 0.6, 0.4]);
        const paperMat = skin(new THREE.MeshLambertMaterial({ color: PAL.white }), -1, [0.2, 0, 0, 0.1]);
        const hubMat = new THREE.MeshLambertMaterial({ color: PAL.screenBg, emissive: PAL.tech, emissiveIntensity: 0.6 });
        const mk = (geo, mat, x, y, z) => {
            const m = new THREE.Mesh(geo, mat);
            m.position.set(x, y, z);
            this.group.add(m);
            return m;
        };
        const sl = (mat, ...a) => slab(this.group, mat, ...a);

        sl(topMat, 7, 0.18, 3.5, 0, 1.5, 0, 0.42, 0.06);
        for (const x of [-2.2, 2.2]) {
            sl(legMat, 1.0, 0.1, 2.5, x, 0.05, 0, 0.2, 0.04);
            sl(legMat, 0.42, 1.36, 1.5, x, 0.72, 0, 0.14, 0.02);
        }
        mk(new THREE.BoxGeometry(4.2, 0.16, 0.2), legMat, 0, 1.33, 0);
        sl(legMat, 1.56, 0.04, 0.66, 0, 1.6, 0, 0.12, 0.02);
        mk(new THREE.BoxGeometry(1.36, 0.04, 0.44), hubMat, 0, 1.61, 0);
        // berkas rapat yang ditinggal begitu saja
        for (const [x, z, a] of [[-2.3, 1.0, 0.2], [-1.2, -1.05, -0.3], [1.5, 1.05, 0.08], [2.4, -0.95, 0.42]])
            mk(new THREE.BoxGeometry(0.62, 0.02, 0.84), paperMat, x, 1.6, z).rotation.y = a;
    }

    update(time) { }
}

/**
 * Drop-in builder meja rapat/konferensi. Model lokal: top 7×3.5 u di y≈1.5,
 * pedestal dari y=0. Di-skala NON-UNIFORM mengisi footprint sx×sz dgn permukaan
 * di sy; berdiri di y=0.
 * @param {number} sx lebar dunia @param {number} sy tinggi permukaan @param {number} sz dalam
 * @returns {THREE.Group}
 */
export function buildFuturisticMeetingTableMesh(sx, sy, sz) {
    const t = new FuturisticMeetingTable();
    t.group.scale.set(sx / 7, sy / 1.5, sz / 3.5);
    const g = new THREE.Group();
    g.add(t.group);
    return g;
}

export default FuturisticMeetingTable;
