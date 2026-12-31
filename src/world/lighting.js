// Cahaya dasar yang dipakai SEMUA scene: ambient + hemisphere + directional
// (matahari/bulan apokaliptik, pembawa bayangan) + rim biru. Preset intensitas
// per-lingkungan (outdoor/indoor) hanya menyentuh uniform — tanpa recompile.

import { setQualityLightRef, renderer, viewCam } from '../core/renderer.js';
import { gfxReady } from '../core/gfx.js';
import { activeLook } from './looks.js';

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

// Kamera bayangan mengikuti player, dikunci ke kisi texel supaya tepi bayangan
// tidak berkedip saat kamera bergerak. Arah matahari datang dari looks.js.
const SHADOW_HALF = 235;
export function updateShadowFollow(camera) {
    if (!pool.length) {
        dirLight.position.set(camera.position.x - 220, 260, camera.position.z - 280);
        dirLight.target.position.set(camera.position.x, 0, camera.position.z);
        return;
    }
    const sd = activeLook().sunDir;
    const c = dirLight.shadow.camera;
    if (c.right !== SHADOW_HALF) {
        c.left = -SHADOW_HALF; c.right = SHADOW_HALF; c.top = SHADOW_HALF; c.bottom = -SHADOW_HALF;
        c.near = 20; c.far = 1000; c.updateProjectionMatrix();
    }
    const step = SHADOW_HALF * 2 / dirLight.shadow.mapSize.x * 4;
    const x = Math.round(camera.position.x / step) * step, z = Math.round(camera.position.z / step) * step;
    const y = Math.abs(camera.position.y) > 40 ? Math.round(camera.position.y / step) * step : 0;
    dirLight.position.set(x + sd[0], y + sd[1], z + sd[2]);
    dirLight.target.position.set(x, y, z);
}
