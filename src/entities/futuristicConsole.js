// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// DIROMBAK TOTAL 2026-07-16 — low-poly ringan & realistis: kabinet konsol
// kontrol dgn panel layar MIRING di atasnya + bibir keyboard (dulu layar
// tegak mengambang + pad glow magenta melayang). SEMUA MeshLambertMaterial
// (program shader sudah dipanaskan preload -> tanpa recompile & murah).
// Model lokal: lebar(x) 1.6, dalam(z) 0.6, tinggi 1.2, dasar kabinet di y=0.
// Warna mengikuti panduan gaya "GIBS 2045" (world/palette.js).

import { PAL, skin } from '../world/palette.js';
import { slab } from '../utils/meshKit.js';

export class Console {
    constructor() {
        this.group = new THREE.Group();
        this.group.userData.name = "Console";
        const bodyMat = skin(new THREE.MeshLambertMaterial({ color: PAL.steel }), -1, [0.46, 0.35, 0.7, 0.6]);
        const trimMat = skin(new THREE.MeshLambertMaterial({ color: PAL.ink }), -1, [0.5, 0.1, 0.5, 0.35]);
        const ventMat = skin(new THREE.MeshLambertMaterial({ color: PAL.gunmetal }), -1, [0.4, 0.3, 0.4, 0.5]);
        const keyMat = skin(new THREE.MeshLambertMaterial({ color: PAL.amberDim }), -1, [0.5, 0, 0, 0.1]);
        const screenMat = new THREE.MeshLambertMaterial({ color: PAL.screenBg, emissive: PAL.tech, emissiveIntensity: 0.7 });
        const mk = (geo, mat, x, y, z) => {
            const m = new THREE.Mesh(geo, mat);
            m.position.set(x, y, z);
            this.group.add(m);
            return m;
        };
        const sl = (mat, ...a) => slab(this.group, mat, ...a);

        mk(new THREE.BoxGeometry(1.5, 0.07, 0.46), trimMat, 0, 0.035, 0);
        sl(bodyMat, 1.6, 0.69, 0.55, 0, 0.41, 0, 0.05, 0.02);
        for (const y of [0.2, 0.27, 0.34]) mk(new THREE.BoxGeometry(0.9, 0.025, 0.02), trimMat, -0.2, y, 0.28);
        mk(new THREE.BoxGeometry(0.34, 0.44, 0.02), ventMat, 0.55, 0.42, 0.28);
        const scr = new THREE.Group();
        scr.position.set(0, 0.98, -0.08);
        scr.rotation.x = -0.28;
        scr.add(new THREE.Mesh(new THREE.BoxGeometry(1.5, 0.45, 0.08), trimMat));
        this.screen = new THREE.Mesh(new THREE.BoxGeometry(1.38, 0.35, 0.02), screenMat);
        this.screen.position.z = 0.045;
        scr.add(this.screen);
        this.group.add(scr);
        sl(trimMat, 1.46, 0.05, 0.28, 0, 0.785, 0.2, 0.05, 0.02);
        mk(new THREE.BoxGeometry(0.8, 0.02, 0.16), ventMat, -0.22, 0.815, 0.2);
        for (const x of [0.36, 0.46, 0.56]) mk(new THREE.BoxGeometry(0.06, 0.02, 0.06), keyMat, x, 0.82, 0.2);
    }
    update(t) {
        this.screen.material.emissiveIntensity = 0.45 + (Math.sin(t * 5) * 0.5 + 0.5) * 0.4;
    }
}

/**
 * Drop-in builder konsol/terminal. Model lokal: lebar(x) 1.6, dalam(z) 0.6,
 * tinggi 1.2, dasar kabinet di y=0. Di-skala NON-UNIFORM mengisi footprint
 * sx×sz dgn tinggi sy; berdiri di y=0. Layar menghadap +z.
 * @param {number} sx lebar dunia @param {number} sy tinggi @param {number} sz dalam
 * @returns {THREE.Group}
 */
export function buildFuturisticConsoleMesh(sx, sy, sz) {
    const c = new Console();
    c.group.scale.set(sx / 1.6, sy / 1.2, sz / 0.6);   // dasar model sudah di y=0
    const g = new THREE.Group();
    g.add(c.group);
    return g;
}

export default Console;
