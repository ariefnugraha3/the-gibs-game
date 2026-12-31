// Cahaya dasar yang dipakai SEMUA scene: ambient + hemisphere + directional
// (matahari/bulan apokaliptik, pembawa bayangan) + rim biru. Preset intensitas
// per-lingkungan (outdoor/indoor) hanya menyentuh uniform — tanpa recompile.

import { setQualityLightRef, renderer, viewCam } from '../core/renderer.js';
import { gfxReady } from '../core/gfx.js';
import { activeLook } from './looks.js';
import { prelinkDone } from '../core/prelink.js';
import { setViewSun } from '../core/viewlist.js';

export let ambLight = null, hemiLight = null, dirLight = null, rimLight = null;

export function createBaseLights(scene) {
    // Ambient bernuansa hangat-kusam + cahaya bulan kemerahan dari horizon
    ambLight = new THREE.AmbientLight(0xffd9b3, 0.3);
    scene.add(ambLight);
    hemiLight = new THREE.HemisphereLight(0x4a2c1a, 0x0a0a12, 0.4); // langit oranye / tanah gelap
    scene.add(hemiLight);
    dirLight = new THREE.DirectionalLight(0xff7b3a, 0.7);          // sinar oranye matahari/bulan apokaliptik
    dirLight.position.set(-220, 260, -280);
    dirLight.castShadow = true;
    dirLight.shadow.mapSize.set(2048, 2048);
    dirLight.shadow.camera.left = -320; dirLight.shadow.camera.right = 320;
    dirLight.shadow.camera.top = 320; dirLight.shadow.camera.bottom = -320;
    dirLight.shadow.camera.near = 20; dirLight.shadow.camera.far = 1200;
    dirLight.shadow.bias = -0.0004;
    dirLight.shadow.normalBias = 1.5;
    scene.add(dirLight);
    scene.add(dirLight.target);   // target ikut scene agar bayangan bisa mengikuti player
    setViewSun(dirLight);
    setQualityLightRef(dirLight); // applyQuality (renderer.js) mengatur shadow map dirLight

    // Rim biru dingin dari arah berlawanan: memisahkan siluet robot dari tanah
    rimLight = new THREE.DirectionalLight(0x5a76c8, 0.22);
    rimLight.position.set(300, 200, 350);
    scene.add(rimLight);

    if (gfxReady()) for (let i = 0; i < poolSize; i++) {
        const l = new THREE.PointLight(0xffffff, 0, 100, 2);
        scene.add(l);
        pool.push(l);
    }
}

// KOLAM LAMPU: lampu stage hanya DATA (di layer tersembunyi). Yang benar-benar
// dirender selalu `poolSize` lampu terdekat dari fokus kamera, jadi jumlah lampu
// di shader sama di semua stage: satu set program, tanpa kompilasi per stage.
const LAMP_LAYER = 29;
const pool = [], fxLights = [];
let poolSize = 8;
export const setLightPoolSize = (n) => { if (!pool.length) poolSize = n; };
export const registerFxLight = (l) => { fxLights.push(l); };
const _lp = { v: null };
const ranked = [];

export function updateLightPool(fx, fz, out) {
    if (!pool.length) return;
    if (!_lp.v) _lp.v = new THREE.Vector3();
    const look = activeLook();
    ranked.length = 0;
    for (const e of stageLights) {
        const L = e.light;
        if (e.key !== activeLightKey || !L.visible || L.intensity < 0.004) continue;
        L.getWorldPosition(_lp.v);
        const d = Math.hypot(_lp.v.x - fx, _lp.v.z - fz) - L.distance * 0.3;
        ranked.push({ L, d, x: _lp.v.x, y: _lp.v.y, z: _lp.v.z });
    }
    ranked.sort((a, b) => a.d - b.d);
    const cut = ranked.length > poolSize ? ranked[poolSize].d : Infinity;
    if (out) out.length = 0;
    for (let i = 0; i < poolSize; i++) {
        const p = pool[i], r = ranked[i];
        if (!r) { p.intensity = 0; continue; }
        const fade = Math.min(1, Math.max(0, (cut - r.d) / 26));
        p.position.set(r.x, r.y, r.z);
        p.color.copy(r.L.color);
        p.distance = r.L.distance || 160;
        p.intensity = r.L.intensity * fade * look.lamp;
        if (out && out.length < 5 && fade > 0) out.push({
            x: r.x, y: r.y, z: r.z, r: p.color.r, g: p.color.g, b: p.color.b,
            k: p.intensity * 0.5, range: Math.min(70, p.distance * 0.42) * look.volRange,
        });
    }
    if (out) for (const L of fxLights) {
        if (L.intensity < 0.02 || out.length >= 8) continue;
        L.getWorldPosition(_lp.v);
        out.push({
            x: _lp.v.x, y: _lp.v.y, z: _lp.v.z, r: L.color.r, g: L.color.g, b: L.color.b,
            k: L.intensity * 0.45, range: L.distance * 0.35,
        });
    }
}

// WARNA DASAR = persis nilai createBaseLights. Ditulis eksplisit supaya preset
// yang MENGGANTI warna (mis. `midnight`) selalu dipulihkan oleh preset lain —
// applyLightPreset dipanggil di enter() setiap scene, jadi tak ada jejak.
const BASE_COLORS = Object.freeze({
    ambColor: 0xffd9b3, skyColor: 0x4a2c1a, groundColor: 0x0a0a12,
    dirColor: 0xff7b3a, rim: 0.22, rimColor: 0x5a76c8,
});

// Preset kabut + intensitas cahaya per lingkungan (uniform saja — tanpa recompile)
export const LIGHT_PRESETS = {
    outdoor: { fogNear: 220, fogFar: 1700, amb: 0.3, hemi: 0.4, dir: 0.7 },   // taman / jalan raya
    // Stage 10 flight: memakai EMPAT lampu dasar yang sama (tanpa menambah
    // directional/point light ke shader), dengan semua intensitas outdoor
    // diturunkan tepat 25% sesuai revisi visual user.
    flight: { fogNear: 220, fogFar: 1700,
        amb: 0.225, hemi: 0.3, dir: 0.525, rim: 0.165 },
    indoor: { fogNear: 50, fogFar: 700, amb: 0.34, hemi: 0.42, dir: 0.5 },   // interior TERANG futuristik (dicerahkan 2026-07-18)
    night: { fogNear: 160, fogFar: 1150, amb: 0.15, hemi: 0.2, dir: 0.32 },  // taman malam (campaign stage 3)
    // MALAM SUNGGUHAN (2026-08-10): Stage 7 pernah memakai ini untuk pass
    // "lebih gelap lagi", tetapi kini kembali ke `night` agar brightness setara
    // Stage 4. `midnight` tetap tersedia sebagai preset bulan dingin untuk
    // kebutuhan khusus; jangan dipakai stage lain tanpa sengaja karena ia
    // mengubah warna, bukan sekadar angka intensitas.
    midnight: {
        fogNear: 190, fogFar: 1050, amb: 0.04, hemi: 0.045, dir: 0.06,
        ambColor: 0xb9c4d6, skyColor: 0x232c3c, groundColor: 0x08090c,
        dirColor: 0x8fa0c8, rim: 0.12, rimColor: 0x3c4c78,
    },
};

export function applyLightPreset(scene, name) {
    const p = { ...BASE_COLORS, ...LIGHT_PRESETS[name] };
    scene.fog.near = p.fogNear; scene.fog.far = p.fogFar;
    if (ambLight) { ambLight.intensity = p.amb; ambLight.color.setHex(p.ambColor); }
    if (hemiLight) {
        hemiLight.intensity = p.hemi;
        hemiLight.color.setHex(p.skyColor);
        if (hemiLight.groundColor) hemiLight.groundColor.setHex(p.groundColor);
    }
    if (dirLight) { dirLight.intensity = p.dir; dirLight.color.setHex(p.dirColor); }
    if (rimLight) { rimLight.intensity = p.rim; rimLight.color.setHex(p.rimColor); }
}

// ===== LAMPU MILIK STAGE: hanya stage AKTIF yang menyala =====
// (2026-07-26, keluhan user "stage 4 masih agak berat".) Ketujuh dunia campaign
// + survival hidup berdampingan di SATU scene, jadi SEMUA lampu ruangan/jalannya
// (18+12+12+12) ikut terhitung sekaligus: three merender maju, shader Lambert/Phong
// MELOOPING setiap point light untuk SETIAP FRAGMEN — 57 iterasi per piksel walau
// 45 di antaranya milik stage yang jauh & intensitasnya 0. Paling terasa di stage 4
// yang layarnya penuh bidang tanah raksasa (6000x3000) + tumpukan trotoar/marka.
//
// `projectObject` three MELEWATI objek `visible === false` (lampu tak terkumpul),
// jadi mematikan lampu stage non-aktif memotong NUM_POINT_LIGHTS jadi ~seperempat.
// Lampu GLOBAL (kolam ledakan effects.js, kilat moncong weapons.js) TIDAK didaftar
// di sini — selalu menyala.
//
// Konsekuensinya jumlah light BERUBAH saat pindah stage = shader rekompilasi. Itu
// sebabnya `precompileStageLightSets()` (dipanggil sekali setelah ketujuh dunia
// campaign dibangun) mengompilasi program untuk SETIAP konfigurasi lampu di muka,
// jadi transisi stage tetap tanpa hitch — aturan "tanpa rekompilasi saat main"
// tetap dipegang.
const stageLights = [];      // [{ key, light }]
let activeLightKey = null;

export function registerStageLight(key, light) {
    stageLights.push({ key, light });
    if (gfxReady()) light.layers.set(LAMP_LAYER);
    if (activeLightKey !== null) light.visible = (key === activeLightKey);
}

export function setActiveStageLights(key) {
    if (!key || key === activeLightKey) return;
    activeLightKey = key;
    for (const e of stageLights) e.light.visible = (e.key === key);
}

// Kompilasi program shader untuk SETIAP konfigurasi lampu stage, sekali, saat
// dunia campaign baru dibangun (masih di layar loading). `renderer.compile` hanya
// menelusuri objek yang TERLIHAT, jadi tiap putaran cuma menyentuh material stage
// itu. Tanpa ini, hitch-nya pindah ke frame pertama tiap transisi stage.
export function precompileStageLightSets(scene) {
    if (!renderer || !viewCam || !stageLights.length) return 0;
    if (pool.length) { renderer.compile(scene, viewCam); return 1; }
    const restore = activeLightKey;
    const keys = [...new Set(stageLights.map(e => e.key))];
    for (const k of keys) {
        setActiveStageLights(k);
        renderer.compile(scene, viewCam);
    }
    activeLightKey = null;                 // paksa setActiveStageLights menerapkan lagi
    setActiveStageLights(restore || keys[0]);
    return keys.length;
}

const noopLightYield = async () => { };

export async function precompileStageLightSetsProgressive(scene, afterStep = noopLightYield) {
    await prelinkDone();
    if (!renderer || !viewCam || !stageLights.length) return 0;
    if (pool.length) { renderer.compile(scene, viewCam); return 1; }
    const restore = activeLightKey;
    const keys = [...new Set(stageLights.map(e => e.key))];
    let compiled = 0;
    try {
        for (const k of keys) {
            setActiveStageLights(k);
            renderer.compile(scene, viewCam);
            compiled++;
            await afterStep(k, compiled);
        }
    } finally {
        activeLightKey = null;                 // paksa setActiveStageLights menerapkan lagi
        setActiveStageLights(restore || keys[0]);
    }
    return compiled;
}

export const stageLightsDebug = () => ({
    active: activeLightKey,
    total: stageLights.length,
    visible: stageLights.reduce((n, e) => n + (e.light.visible ? 1 : 0), 0),
    keys: [...new Set(stageLights.map(e => e.key))],
});

export const activeStageLightsKey = () => activeLightKey;

// Kamera bayangan dipas-kan ke tapak pandang layar (bukan kotak besar di sekitar
// player): tepi bayangan lebih tajam dan yang digambar ke peta bayangan lebih
// sedikit. Dikunci ke kisi texel supaya tepinya tidak berkedip saat bergerak.
const SHADOW_HALF = 235, SHADOW_STEP = 24;
const _sh = { z: null, x: null, y: null, p: null, hx: 0, hy: 0 };
export function updateShadowFollow(camera) {
    if (!pool.length) {
        dirLight.position.set(camera.position.x - 220, 260, camera.position.z - 280);
        dirLight.target.position.set(camera.position.x, 0, camera.position.z);
        return;
    }
    if (!_sh.z) for (const k of ['z', 'x', 'y', 'p']) _sh[k] = new THREE.Vector3();
    const sd = activeLook().sunDir, { x: X, y: Y, z: Z, p } = _sh;
    const cp = camera.position, base = Math.abs(cp.y) > 40 ? cp.y - 14 : 0;
    Z.set(sd[0], sd[1], sd[2]).normalize();
    X.set(Z.z, 0, -Z.x).normalize(); Y.crossVectors(Z, X);
    // delapan titik: sudut layar pada bidang tanah dan setinggi benda
    let x0 = Infinity, x1 = -Infinity, y0 = Infinity, y1 = -Infinity, wide = !viewCam;
    const eye = viewCam.position;
    for (let i = 0; i < 8 && !wide; i++) {
        p.set(i & 1 ? 1 : -1, i & 2 ? 1 : -1, 0.5).unproject(viewCam).sub(eye);
        const h = eye.y - base - (i & 4 ? 26 : -3), t = -h / p.y;
        if (!(p.y < 0) || !(t > 0) || t * Math.hypot(p.x, p.y, p.z) > 620) { wide = true; break; }
        p.multiplyScalar(t).add(eye);
        const a = p.dot(X), b = p.dot(Y);
        x0 = Math.min(x0, a); x1 = Math.max(x1, a); y0 = Math.min(y0, b); y1 = Math.max(y1, b);
    }
    let hx = SHADOW_HALF, hy = SHADOW_HALF, cx, cy;
    if (!wide) {
        hx = Math.ceil((x1 - x0) / 2 / SHADOW_STEP) * SHADOW_STEP + 4;
        hy = Math.ceil((y1 - y0) / 2 / SHADOW_STEP) * SHADOW_STEP + 4;
        wide = hx > SHADOW_HALF * 1.25 || hy > SHADOW_HALF * 1.25;
    }
    if (wide) {
        hx = hy = SHADOW_HALF; p.set(cp.x, base, cp.z); cx = p.dot(X); cy = p.dot(Y);
    } else { cx = (x0 + x1) / 2; cy = (y0 + y1) / 2; }
    const c = dirLight.shadow.camera, map = dirLight.shadow.mapSize;
    if (_sh.hx !== hx || _sh.hy !== hy) {
        _sh.hx = hx; _sh.hy = hy;
        c.left = -hx; c.right = hx; c.top = hy; c.bottom = -hy;
        c.near = 20; c.far = 1000; c.updateProjectionMatrix();
    }
    const tx = hx * 2 / map.x, ty = hy * 2 / map.y;
    cx = Math.round(cx / tx) * tx; cy = Math.round(cy / ty) * ty;
    // titik pada bidang tanah dengan koordinat cahaya (cx, cy)
    const k = (base - X.y * cx - Y.y * cy) / Z.y;
    p.set(X.x * cx + Y.x * cy + Z.x * k, base, X.z * cx + Y.z * cy + Z.z * k);
    dirLight.target.position.copy(p);
    dirLight.position.set(p.x + sd[0], p.y + sd[1], p.z + sd[2]);
}
