// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// DIROMBAK TOTAL 2026-07-16 — versi low-poly ringan:
//  - Semua MeshLambertMaterial (program shader yang SUDAH dipanaskan preload
//    -> tanpa recompile & jauh lebih murah di-render; dulu ExtrudeGeometry
//    ber-bevel + MeshStandardMaterial).
//  - Bentuk "3 kotak" sedan klasik: kap mesin depan + kabin kaca + bagasi.
//  - RODA DIBENAHI: silinder ber-POROS Z (tegak, menggelinding searah panjang
//    bodi), menapak tanah di y=0, dan MENONJOL keluar sisi bodi — dulu roda
//    terkubur di dalam bodi (z ±0.9 < tebal bodi+bevel ±1.1) dan model harus
//    diangkat 0.9·scale oleh builder.
// Model lokal: panjang di sumbu X (depan = +X), dasar roda di y=0.
// Warna mengikuti panduan gaya "GIBS 2045" (world/palette.js) — tanpa neon.

import { PAL } from '../world/palette.js';
import { carMats, mountCar } from '../utils/carKit.js';

export class FuturisticSedan {
    constructor(bodyColor = null) {
        this.bodyColor = bodyColor;
        this.group = new THREE.Group();
        this.buildCar();
    }

    buildCar() {
        // Seluruh bentuk (bodi berlekuk, kabin kaca berpilar, lampu batang selebar
        // bodi, sambungan pintu, pelek) datang dari utils/carKit.js. Aksen teal
        // tetap satu garis redup; neon dan underglow tetap dilarang.
        const M = carMats(this.bodyColor != null ? this.bodyColor : PAL.gunmetal);
        this.wheels = mountCar(this.group, 'sedan', M);
    }

    // Kompat API lama (TIDAK dipanggil game — mobil statis).
    update(delta, state = {}) {
        if (typeof state.speed === 'number' && this.wheels) {
            for (const w of this.wheels) w.rotation.z -= state.speed * delta * 2;
        }
    }

    dispose() {
        this.group.traverse((o) => {
            if (o.geometry) o.geometry.dispose();
            if (o.material) (Array.isArray(o.material) ? o.material : [o.material]).forEach(m => m.dispose());
        });
    }
}

/**
 * Drop-in builder untuk "object mobil" cover (sejajar buildFuturisticSUVMesh).
 * Mengembalikan THREE.Group: panjang bodi di-orient ke sumbu Z (siap di-yaw lewat
 * group.rotation.y) dan berdiri di y=0 (dasar roda model SUDAH di y=0 — tanpa
 * pengangkatan lagi). `update()` TIDAK dipanggil (mobil statis).
 * @param {number} [scale=7]         1 unit-model ≈ `scale` u-dunia (1 m ≈ 7 u)
 * @param {number|null} [bodyColor]  warna cat bodi (null = default gunmetal)
 * @returns {THREE.Group}
 */
export function buildFuturisticSedanMesh(scale = 7, bodyColor = null) {
    const sed = new FuturisticSedan(bodyColor);
    sed.group.rotation.y = Math.PI / 2;   // panjang bodi (X model) -> sumbu Z dunia
    sed.group.scale.setScalar(scale);
    const g = new THREE.Group();
    g.add(sed.group);
    return g;
}

export default FuturisticSedan;
