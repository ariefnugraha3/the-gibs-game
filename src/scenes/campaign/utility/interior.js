// interior.js — MATERIAL DINDING & LANTAI gedung campaign stage 1-3.
// Desain ulang 2026-07-18 (permintaan user: lebih bagus, futuristis, wajar,
// CERAH). Ganti tekstur cokelat-kusam lama dengan PANEL FASILITAS abu-abu
// hangat TERANG + aksen strip/nat TEAL (PAL.tech) yang MENYALA lembut — sesuai
// panduan GIBS 2045 (emissive <= EMISSIVE_MAX, teal satu-satunya aksen tech).
// Dibagikan ketiga stage indoor supaya konsisten & tanpa duplikasi.
//
// Catatan r128: peta sekunder (emissiveMap/normalMap) memakai transform UV dari
// `map` (repeat diffuse) — jadi dibangun repeat 1,1 lalu ikut repeat diffuse.

import { makeTexture, makeNormalMap, speckle } from '../../../utils/textures.js';
import { PAL, EMISSIVE_MAX, skin } from '../../../world/palette.js';

const TEAL = '#2fb8a6';   // PAL.tech (aksen tech sipil)

// =====================  LANTAI  =====================
// Panel besar terang + nat gelap ber-bevel + garis nat TEAL menyala (grid saat
// di-tile) — kesan ubin fasilitas dengan lampu tersembunyi di sela panel.
function floorDiffuse(repX, repY) {
    return makeTexture(256, 256, (g, w, h) => {
        g.fillStyle = '#aaa396'; g.fillRect(0, 0, w, h);
        speckle(g, w, h, ['#b0a99c', '#a39c8f', '#b4ada0', '#9d968a'], 260, 1, 4);
        const sh = g.createLinearGradient(0, 0, w, h);                        // ubin sedikit cembung
        sh.addColorStop(0, 'rgba(236,230,218,0.22)'); sh.addColorStop(1, 'rgba(70,66,58,0.16)');
        g.fillStyle = sh; g.fillRect(0, 0, w, h);
        g.fillStyle = '#5d584f'; g.fillRect(0, 0, w, 4); g.fillRect(0, 0, 4, h);   // nat
        g.fillStyle = 'rgba(238,232,220,0.5)'; g.fillRect(4, 4, w - 4, 2); g.fillRect(4, 4, 2, h - 4);
        g.fillStyle = 'rgba(66,62,55,0.4)'; g.fillRect(4, h - 5, w, 2); g.fillRect(w - 5, 4, 2, h);
        g.fillStyle = 'rgba(47,184,166,0.42)'; g.fillRect(0, h - 3, w, 3); g.fillRect(w - 3, 0, 3, h);
    }, repX, repY);
}
// Mask emissive lantai: hanya garis nat TEAL yang menyala (dim).
function floorEmissive() {
    return makeTexture(256, 256, (g, w, h) => {
        g.fillStyle = '#000'; g.fillRect(0, 0, w, h);
        g.fillStyle = '#a9cfc7'; g.fillRect(0, h - 3, w, 3); g.fillRect(w - 3, 0, 3, h);
    }, 1, 1);
}
export function buildInteriorFloorMat(repX, repY) {
    // LAMBERT (bukan Phong): lantai MATTE — TANPA specular sama sekali supaya tak
    // memantulkan sorot lampu / silau (permintaan user 2026-07-18). Aksen teal
    // tetap dari emissiveMap (self-illum, bukan pantulan). NormalMap dihapus agar
    // nat tak menangkap kilau terang; kedalaman cukup dari nat gelap di diffuse.
    const m = new THREE.MeshLambertMaterial({
        map: floorDiffuse(repX, repY),
        emissiveMap: floorEmissive(),
        emissive: new THREE.Color(PAL.tech),
        emissiveIntensity: Math.min(EMISSIVE_MAX, 0.4),
    });
    skin(m, 'terrazzo', [0.5, 0, 0, 0.5]);
    return m;
}

// =====================  DINDING  =====================
// Panel vertikal abu hangat terang + rim atas terang (siluet dari atas) + STRIP
// TEAL menyala di dekat puncak (terlihat dari kamera top-down oblique).
const STRIP_Y = 40, STRIP_H = 7;   // posisi strip di kanvas 256 (dekat PUNCAK dinding)
function wallDiffuse() {
    return makeTexture(256, 256, (g, w, h) => {
        g.fillStyle = '#96907f'; g.fillRect(0, 0, w, h);
        speckle(g, w, h, ['#9b9585', '#8f8979', '#a09a8b', '#8a8475'], 200, 2, 6);
        const ao = g.createLinearGradient(0, 0, 0, h);                        // bagian bawah lebih kotor
        ao.addColorStop(0, 'rgba(255,250,238,0.16)'); ao.addColorStop(0.45, 'rgba(0,0,0,0)'); ao.addColorStop(1, 'rgba(30,26,20,0.42)');
        g.fillStyle = ao; g.fillRect(0, 0, w, h);
        g.fillStyle = 'rgba(214,207,194,0.6)'; g.fillRect(0, 0, w, 10);       // bibir atas
        g.fillStyle = 'rgba(36,33,29,0.6)'; g.fillRect(0, 10, w, 2);
        g.fillStyle = 'rgba(40,37,32,0.5)'; g.fillRect(w / 2 - 1, 60, 3, h - 100);   // satu nat panel
        g.fillStyle = 'rgba(222,216,203,0.35)'; g.fillRect(w / 2 + 2, 60, 2, h - 100);
        g.fillStyle = '#23292a'; g.fillRect(0, STRIP_Y - 5, w, STRIP_H + 10); // rumah lampu
        g.fillStyle = TEAL; g.fillRect(0, STRIP_Y, w, STRIP_H);
        g.fillStyle = '#4b483f'; g.fillRect(0, h - 40, w, 40);                // plin baja di kaki dinding
        g.fillStyle = 'rgba(200,194,180,0.4)'; g.fillRect(0, h - 40, w, 3);
        g.fillStyle = 'rgba(20,18,15,0.7)'; g.fillRect(0, h - 5, w, 5);
        g.fillStyle = 'rgba(24,22,18,0.7)';
        for (const bx of [22, w / 2 - 22, w / 2 + 22, w - 22]) { g.beginPath(); g.arc(bx, h - 21, 3.4, 0, 6.283); g.fill(); }
    }, 1, 1);
}
// Mask emissive dinding: hanya STRIP TEAL yang menyala.
function wallEmissive() {
    return makeTexture(256, 256, (g, w, h) => {
        g.fillStyle = '#000'; g.fillRect(0, 0, w, h);
        g.fillStyle = '#eafff9'; g.fillRect(0, STRIP_Y, w, STRIP_H);
    }, 1, 1);
}
function wallHeight(g, w, h) {
    g.fillStyle = 'rgb(150,150,150)'; g.fillRect(0, 0, w, h);
    g.fillStyle = 'rgb(180,180,180)'; g.fillRect(0, 0, w, 6);                  // rim atas menonjol
    g.fillStyle = 'rgb(92,92,92)';                                            // nat & alur strip = turun
    g.fillRect(w / 2 - 1, 30, 2, h - 50);
    g.fillRect(0, STRIP_Y / 2 - 2, w, STRIP_H / 2 + 4);
}

export function buildInteriorWallMat() {
    const m = new THREE.MeshPhongMaterial({
        map: wallDiffuse(),
        normalMap: makeNormalMap(128, 128, wallHeight, 2),
        emissiveMap: wallEmissive(),
        emissive: new THREE.Color(PAL.tech),
        emissiveIntensity: Math.min(EMISSIVE_MAX, 0.7),
        shininess: 18, specular: 0x24262a,
    });
    skin(m, 'plaster', [0.34, 0, 0.3, 0.6]);
    return m;
}
