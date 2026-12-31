// gedung kota bersama: satu set bentuk untuk Stage 4, 5, dan 8 (gedung Bandung
// milik Stage 7 ada di stage7/stage7City.js). muka bangunan menghadap +z; `put`
// menerima tiap mesh, `M` set bahan milik stage. deterministik, murni dekor:
// tanpa blocker, nav, lampu, dan papan nama. THREE global (CDN r128).

import { gfxReady } from '../core/gfx.js';
import { BAY } from '../utils/towerKit.js';

function hash1(n) {
    let x = Math.imul(n ^ 0x9e3779b9, 0x85ebca6b);
    x ^= x >>> 13; x = Math.imul(x, 0xc2b2ae35); x ^= x >>> 16;
    return (x >>> 0) / 4294967296;
}
export const rnd = (seed, k) => hash1(seed * 7919 + k * 337 + 11);
export const rr = (seed, k, a, b) => a + (b - a) * rnd(seed, k);
export const ri = (seed, k, a, b) => a + Math.floor(rnd(seed, k) * (b - a + 1));
export const pick = (seed, k, arr) => arr[Math.min(arr.length - 1,
    Math.floor(rnd(seed, k) * arr.length))];

export function bx(put, mat, sx, sy, sz, x, y, z, yaw = 0) {
    const o = new THREE.Mesh(new THREE.BoxGeometry(sx, sy, sz), mat);
    o.position.set(x, y, z); if (yaw) o.rotation.y = yaw;
    o.castShadow = false; o.receiveShadow = false; put(o); return o;
}
export function cyl(put, mat, rt, rb, h, seg, x, y, z) {
    const o = new THREE.Mesh(new THREE.CylinderGeometry(rt, rb, h, seg), mat);
    o.position.set(x, y, z);
    o.castShadow = false; o.receiveShadow = false; put(o); return o;
}
export function cone(put, mat, r, h, seg, x, y, z) {
    const o = new THREE.Mesh(new THREE.ConeGeometry(r, h, seg), mat);
    o.position.set(x, y, z);
    o.castShadow = false; o.receiveShadow = false; put(o); return o;
}
// Atap limasan/perisai: kerucut 4 sisi yang SUDAH diputar di level geometry agar
// penskalaan (w,1,d) menghasilkan alas persegi panjang sejajar sumbu — kalau
// diputar di level objek, alasnya berubah jadi belah ketupat.
export function hipRoof(put, mat, w, d, h, x, yBase, z) {
    const g = new THREE.ConeGeometry(0.70711, h, 4).rotateY(Math.PI / 4);
    const o = new THREE.Mesh(g, mat);
    o.scale.set(w, 1, d); o.position.set(x, yBase + h / 2, z);
    o.castShadow = false; o.receiveShadow = false; put(o); return o;
}

// Deret jendela menyala menghadap jalan (+z). Satu-satunya emissive lingkungan
// di lanskap ini selain kepala lampu jalan.
export function litBand(put, M, x, y, z, w) {
    if (gfxReady()) return;   // jendela sudah datang dari fasad
    bx(put, M.lit, w, 2.2, 1.1, x, y, z + 0.7);
}
// Rumah kampung / saung: badan + atap limasan. Bedanya cuma material.
export function house(put, M, x, gy, z, w, d, h, wall, roof) {
    bx(put, wall, w, h, d, x, gy + h / 2, z);
    hipRoof(put, roof, w * 1.16, d * 1.20, h * 0.60, x, gy + h, z);
}
// Bibir atap: list beton menonjol dengan dak gelap di tengahnya.
function roofLip(put, M, x, y, z, w, d) {
    bx(put, M.metal, w + 2.2, 2.4, d + 2.2, x, y - 0.2, z);
    bx(put, M.deck, w - 1.4, 0.8, d - 1.4, x, y + 0.9, z);
}
// Ruko: petak sempit selebar satu jendela, kanopi menerus, etalase menyala — TANPA papan nama.
export function ruko(put, M, x, gy, z, w, d, h, seed, k) {
    const n = Math.max(1, Math.floor(w / BAY + 0.47)), uw = w / n, bh = h * 0.92, wall = pick(seed, k, [M.panel, M.wallTan, M.concrete]);
    bx(put, wall, w, bh, d, x, gy + bh / 2, z);
    roofLip(put, M, x, gy + bh, z, w, d);
    for (let u = 0; u <= n; u++)                                         // dinding pembatas petak
        bx(put, M.metal, 1.4, bh + 4, d + 1.4, x - w / 2 + uw * u, gy + bh / 2 + 2, z);
    for (let u = 0; u < n; u++) {
        litBand(put, M, x - w / 2 + uw * (u + 0.5), gy + bh * 0.62, z + d / 2, uw * 0.62);
        if ((u + k) % 2) bx(put, wall, uw * 0.6, 6, d * 0.34, x - w / 2 + uw * (u + 0.5), gy + bh + 3, z - d * 0.2);
    }
    bx(put, M.deck, w + 3, 1.6, 5, x, gy + h * 0.30, z + d / 2 + 2);   // kanopi
    bx(put, M.lit, w * 0.86, 2.6, 1, x, gy + h * 0.16, z + d / 2 + 0.6);  // etalase
}
// Blok kantor/apartemen: badan + setback + tangki air + antena.
export function block(put, M, x, gy, z, w, d, h, seed, k) {
    const wall = pick(seed, k, [M.panel, M.concrete, M.wallTan]);
    bx(put, wall, w, h, d, x, gy + h / 2, z);
    bx(put, wall, w * 0.62, h * 0.22, d * 0.66, x, gy + h + h * 0.11, z);
    roofLip(put, M, x, gy + h, z, w, d);
    roofLip(put, M, x, gy + h * 1.22, z, w * 0.62, d * 0.66);
    for (const s of [-1, 1]) bx(put, M.metal, 2, h, 2, x + s * w * 0.49, gy + h / 2, z + d * 0.49);
    for (let f = 1; f <= 3; f++) litBand(put, M, x, gy + h * (0.22 * f + 0.10), z + d / 2, w * 0.74);
    bx(put, M.metal, w * 0.26, 4, d * 0.26, x + w * 0.22, gy + h + h * 0.22 + 2, z);
    cyl(put, M.metal, 0.6, 0.6, h * 0.16, 4, x - w * 0.22, gy + h + h * 0.22 + h * 0.08, z);
}
// Gudang/bengkel: badan rendah lebar, atap pelana genteng, pintu rol.
export function warehouse(put, M, x, gy, z, w, d, h) {
    bx(put, M.concrete, w, h, d, x, gy + h / 2, z);
    hipRoof(put, M.genteng, w * 1.08, d * 1.14, h * 0.46, x, gy + h, z);
    bx(put, M.deck, w * 0.34, h * 0.72, 1.2, x, gy + h * 0.36, z + d / 2 + 0.6);
}
// Pasar/terminal beratap: kolom + dak lebar + deret kios di bawahnya.
export function marketShed(put, M, x, gy, z, w, d, h) {
    for (let k = 0; k < 4; k++)
        cyl(put, M.metal, 1.2, 1.2, h, 6, x - w / 2 + (k + 0.5) * (w / 4), gy + h / 2, z);
    bx(put, M.deck, w + 4, 2.4, d + 4, x, gy + h + 1.2, z);
    for (let k = 0; k < 3; k++)
        bx(put, pick(k, 2, [M.panel, M.wallTan, M.concrete]), w / 4, h * 0.52, d * 0.5,
            x - w / 2 + (k + 0.8) * (w / 4), gy + h * 0.26, z);
    bx(put, M.lit, w * 0.8, 1.4, 1, x, gy + h * 0.78, z + d / 2 + 1);
}
// Masjid kampung: badan + kubah + menara. Arsitektur, bukan papan nama.
export function mosque(put, M, x, gy, z, s) {
    bx(put, M.panel, s * 2.2, s * 0.9, s * 1.8, x, gy + s * 0.45, z);
    const dm = new THREE.Mesh(new THREE.SphereGeometry(s * 0.68, 10, 6, 0,
        Math.PI * 2, 0, Math.PI / 2), M.deck);
    dm.position.set(x, gy + s * 0.9, z);
    dm.castShadow = false; dm.receiveShadow = false; put(dm);
    cyl(put, M.panel, s * 0.22, s * 0.26, s * 2.4, 6, x + s * 1.4, gy + s * 1.2, z);
    cone(put, M.deck, s * 0.32, s * 0.5, 6, x + s * 1.4, gy + s * 2.6, z);
}

// --- gedung tepi rel Stage 5 ---
function mesh(put, geo, mat, x, y, z, rx = 0, ry = 0, rz = 0) {
    const o = new THREE.Mesh(geo, mat);
    o.position.set(x, y, z); o.rotation.set(rx, ry, rz);
    o.castShadow = false; o.receiveShadow = false; put(o); return o;
}
// Strip jendela menyala; dengan webgl2 jendela menyala sudah datang dari fasad.
const litRow = (put, M, x, y, z, w) => gfxReady() ? null :
    mesh(put, new THREE.BoxGeometry(w, 1.1, 1.1), M.amber, x, y, z + 0.6);
const cornice = (put, M, x, y, z, w, d) =>
    mesh(put, new THREE.BoxGeometry(w + 2, 2, d + 2), M.concrete, x, y - 0.4, z);
// t: 0 menara bertingkat, 1 podium + slab, 2 deret ruko, 3 gudang, 4 blok + tandon
export const railWalls = (M) => [M.wallPanel, M.wallGray, M.wallTan, M.wallBrick, M.wallPale];
export function railBlock(put, M, x, z, w, d, h, t, mat) {
    if (t === 0) {
        // MENARA BERTINGKAT: badan + setback + kepala mesin + antena.
        mesh(put, new THREE.BoxGeometry(w, h, d), mat, x, h / 2, z);
        mesh(put, new THREE.BoxGeometry(w * 0.66, h * 0.34, d * 0.66), mat,
            x, h + h * 0.17, z);
        cornice(put, M, x, h, z, w, d);
        cornice(put, M, x, h * 1.34, z, w * 0.66, d * 0.66);
        mesh(put, new THREE.BoxGeometry(w * 0.26, 5, d * 0.26), M.steel,
            x, h * 1.34 + 2.5, z);
        mesh(put, new THREE.CylinderGeometry(0.5, 0.5, 16, 4), M.steel,
            x, h * 1.34 + 13, z);
        litRow(put, M, x, h * 0.72, z + d / 2, w * 0.7);
    } else if (t === 1) {
        // PODIUM + SLAB: kaki lebar, badan pipih tinggi, mahkota menyala.
        mesh(put, new THREE.BoxGeometry(w * 1.3, h * 0.24, d * 1.2), h > 88 ? mat : M.concrete,
            x, h * 0.12, z);
        mesh(put, new THREE.BoxGeometry(w * 0.8, h, d * 0.6), mat, x, h / 2 + h * 0.24, z);
        cornice(put, M, x, h * 0.24, z, w * 1.3, d * 1.2);
        cornice(put, M, x, h * 1.24, z, w * 0.8, d * 0.6);
        litRow(put, M, x, h * 1.12, z + d * 0.3, w * 0.6);
        litRow(put, M, x, h * 0.62, z + d * 0.3, w * 0.6);
    } else if (t === 2) {
        // DERET RUKO: petak sempit dan kanopi menerus, tanpa papan nama.
        const n = Math.max(1, Math.floor(w / BAY + 0.47)), uw = w / n;
        mesh(put, new THREE.BoxGeometry(w, h * 0.84, d), mat, x, h * 0.42, z);
        cornice(put, M, x, h * 0.84, z, w, d);
        for (let u = 0; u <= n; u++)
            mesh(put, new THREE.BoxGeometry(1.4, h * 0.84 + 4, d + 1.4), M.panel,
                x - w / 2 + uw * u, h * 0.42 + 2, z);
        litRow(put, M, x, h * 0.5, z + d / 2, w * 0.8);
    } else if (t === 3) {
        // GUDANG BERATAP PELANA + pintu rol.
        mesh(put, new THREE.BoxGeometry(w, h * 0.62, d), mat, x, h * 0.31, z);
        mesh(put, new THREE.ConeGeometry(w * 0.62, h * 0.3, 4), M.body,
            x, h * 0.62 + h * 0.15, z, 0, Math.PI / 4);
        mesh(put, new THREE.BoxGeometry(w * 0.4, h * 0.4, 0.8), M.ink,
            x, h * 0.2, z + d / 2 + 0.4);
    } else {
        // BLOK BIASA + TANDON AIR di atapnya (siluet paling Jakarta).
        mesh(put, new THREE.BoxGeometry(w, h, d), mat, x, h / 2, z);
        cornice(put, M, x, h, z, w, d);
        mesh(put, new THREE.BoxGeometry(w * 0.3, 3, d * 0.3), M.steel, x + w * 0.22, h + 1.5, z);
        mesh(put, new THREE.CylinderGeometry(3.2, 3.2, 5, 8), M.panel, x + w * 0.22, h + 5.5, z);
        litRow(put, M, x, h * 0.55, z + d / 2, w * 0.7);
    }
}
export function railHouse(put, M, x, z, w, h, wall, roof) {
    mesh(put, new THREE.BoxGeometry(w, h, w * 0.8), wall, x, h / 2, z);
    mesh(put, new THREE.ConeGeometry(w * 0.78, h * 0.62, 4), roof, x, h + h * 0.31, z, 0, Math.PI / 4);
}
