// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// DIROMBAK TOTAL 2026-07-16 — versi low-poly ringan:
//  - Semua MeshLambertMaterial (program shader yang SUDAH dipanaskan preload
//    -> tanpa recompile & jauh lebih murah; dulu MeshStandard+MeshPhysical
//    [transmission] dengan ~64 mesh: torus arch, 5 jari-jari per roda, dll).
//  - Bentuk "2 kotak" SUV: bodi tinggi + greenhouse kaca + rel atap + ban serep.
//  - RODA DIBENAHI: dulu silinder di-rotasi `rotation.z` -> porosnya sejajar
//    PANJANG mobil (ban "rebah"/salah arah); kini geometri di-bake rotateX(90°)
//    -> POROS Z (tegak, menggelinding searah panjang bodi), menapak tanah di
//    y=0, dan menonjol keluar sisi bodi.
// Model lokal: panjang di sumbu X (depan = +X), dasar roda di y=0.
// Warna mengikuti panduan gaya "GIBS 2045" (world/palette.js) — aksen teal, tanpa neon.

import { PAL } from '../world/palette.js';
import { carMats, mountCar } from '../utils/carKit.js';

export class FuturisticSUV {
    /**
     * @param {Object} options
     * @param {number}  [options.bodyColor=PAL.gunmetal] warna cat bodi
     * @param {number}  [options.scale=1]                skala keseluruhan
     * @param {boolean} [options.enableLights=true]      lampu/aksen emissive menyala
     */
    constructor(options = {}) {
        this.options = Object.assign({
            bodyColor: PAL.gunmetal,
            scale: 1,
            enableLights: true,
        }, options);

        this.group = new THREE.Group();
        this.group.name = 'FuturisticSUV';
        this.wheels = [];
        this._build();
        this.group.scale.setScalar(this.options.scale);
    }

    _build() {
        const o = this.options;
        this.wheels = mountCar(this.group, 'suv', carMats(o.bodyColor, o.enableLights ? 1 : 0));
    }

    // Kompat API lama (TIDAK dipanggil game — mobil statis).
    update(delta, state = {}) {
        if (typeof state.speed === 'number') {
            for (const w of this.wheels) w.rotation.z -= state.speed * delta * 2;
        }
    }

    dispose() {
        this.group.traverse((o) => {
            if (o.geometry) o.geometry.dispose();
            if (o.material) (Array.isArray(o.material) ? o.material : [o.material]).forEach(m => m.dispose());
        });
        this.wheels = [];
    }
}

/**
 * Drop-in builder untuk "object mobil" cover (dipakai stage4.mkCar).
 * Mengembalikan THREE.Group: panjang bodi di-orient ke sumbu Z (siap di-yaw
 * lewat group.rotation.y) dan berdiri di y=0 (dasar roda model sudah di y=0).
 * `update()` TIDAK dipanggil (mobil statis).
 * @param {number} [scale=7]         1 unit-model ≈ `scale` u-dunia (1 m ≈ 7 u)
 * @param {number|null} [bodyColor]  warna cat bodi (null = default gunmetal)
 * @returns {THREE.Group}
 */
export function buildFuturisticSUVMesh(scale = 7, bodyColor = null) {
    const opts = { scale };
    if (bodyColor != null) opts.bodyColor = bodyColor;
    const suv = new FuturisticSUV(opts);
    suv.group.rotation.y = Math.PI / 2;   // panjang bodi (X model) -> sumbu Z dunia
    const g = new THREE.Group();
    g.add(suv.group);
    return g;
}

export default FuturisticSUV;
