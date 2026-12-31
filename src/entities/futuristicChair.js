// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// DIROMBAK TOTAL 2026-07-16 — low-poly ringan & realistis: kursi kantor
// beneran — dasar bintang-5 dgn KASTOR menapak lantai, tabung gas lift,
// dudukan, sandaran miring, 2 sandaran tangan (dulu ~23 mesh: sphere 16×16
// utk "hover caster" glow, cincin hidrolik glow, trim & strut emissive).
// TANPA emissive sama sekali (kursi tidak menyala). SEMUA
// MeshLambertMaterial (program shader sudah dipanaskan preload -> tanpa
// recompile & murah). Model lokal: tapak ~1.9 u, dudukan y≈1.28, puncak
// sandaran ~2.9, dasar kastor di y=0. Dekorasi murni (tanpa blocker).
// Warna mengikuti panduan gaya "GIBS 2045" (world/palette.js).

import { PAL, skin } from '../world/palette.js';
import { slab } from '../utils/meshKit.js';

export class FuturisticChair {
    constructor() {
        this.group = new THREE.Group();
        this.buildChair();
    }

    buildChair() {
        const frameMat = skin(new THREE.MeshLambertMaterial({ color: PAL.steel }), -1, [0.6, 0.6, 0.5, 0.3]);
        const padMat = skin(new THREE.MeshLambertMaterial({ color: PAL.gunmetal }), 'fabric', [0.16, 0, 0, 0.4]);
        const castMat = new THREE.MeshLambertMaterial({ color: PAL.rubber });
        const mk = (geo, mat, x, y, z) => {
            const m = new THREE.Mesh(geo, mat);
            m.position.set(x, y, z);
            this.group.add(m);
            return m;
        };
        const sl = (mat, ...a) => slab(this.group, mat, ...a);

        const legGeo = new THREE.BoxGeometry(0.85, 0.08, 0.13);
        const castGeo = new THREE.CylinderGeometry(0.1, 0.1, 0.12, 8).rotateX(Math.PI / 2);
        for (let i = 0; i < 5; i++) {
            const arm = new THREE.Group();
            const leg = new THREE.Mesh(legGeo, frameMat);
            leg.position.set(0.45, 0.2, 0);
            leg.rotation.z = -0.1;
            arm.add(leg);
            const caster = new THREE.Mesh(castGeo, castMat);
            caster.position.set(0.84, 0.1, 0);
            arm.add(caster);
            arm.rotation.y = (i / 5) * Math.PI * 2;
            this.group.add(arm);
        }
        mk(new THREE.CylinderGeometry(0.08, 0.12, 1.0, 8), frameMat, 0, 0.7, 0);
        sl(padMat, 1.32, 0.2, 1.2, 0, 1.26, 0, 0.3, 0.08);
        sl(padMat, 1.2, 1.4, 0.2, 0, 2.16, -0.56, 0.09, 0.09, { x: 7, y: 0, z: 0 });
        mk(new THREE.BoxGeometry(0.16, 0.9, 0.08), frameMat, 0, 1.6, -0.68);
        for (const x of [-0.68, 0.68]) {
            mk(new THREE.BoxGeometry(0.07, 0.42, 0.1), frameMat, x, 1.48, 0.05);
            sl(padMat, 0.17, 0.08, 0.74, x, 1.71, 0.05, 0.07, 0.03);
        }
    }

    update(time) { }
}

/**
 * Drop-in builder kursi (dekorasi TANPA blocker). Model lokal: tapak ~1.9 u,
 * dudukan y≈1.26, puncak sandaran ~2.9, dasar kastor di y=0. Di-skala uniform;
 * berdiri di y=0 tanpa pengangkatan.
 * @param {number} [scale=4.5]  skala uniform (1 u-model → `scale` u-dunia)
 * @returns {THREE.Group}
 */
export function buildFuturisticChairMesh(scale = 4.5) {
    const c = new FuturisticChair();
    c.group.scale.setScalar(scale);                  // dasar model sudah di y=0
    const g = new THREE.Group();
    g.add(c.group);
    return g;
}

export default FuturisticChair;
