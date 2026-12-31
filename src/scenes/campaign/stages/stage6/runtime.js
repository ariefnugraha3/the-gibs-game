// Stage 6 — RUNTIME BERSAMA kedua chapter (arrival + hq).
//
// Sama seperti Stage 5: chapter adalah SUB-SCENE yang memakai kontrak hook scene
// biasa tetapi TIDAK pernah melewati `core/sceneManager` — `activeScene` tetap
// `stage6Scene`, sehingga checkpoint, stageStats, restart dan modal apa pun tak
// berubah perilaku. Arrival -> HQ memakai overlay loading internal stage, bukan
// shop/sceneManager, agar shader/tekstur chapter HQ dipanaskan sebelum kontrol
// kembali.

import { CFG } from '../../../../core/config.js';
import { dialogueMap } from '../../../../core/dialogue.js';
import { player, robots, bullets, stats, setCinematicActive } from '../../../../core/state.js';
import {
    scene, viewCam, renderer, composer, postFxOn,
    CAM_OFF_DEFAULT, setCineFocus,
} from '../../../../core/renderer.js';
import { showLoading, loadingStep, hideLoading } from '../../../../core/preload.js';
import {
    showStageRadioDialogue, hideStageRadioDialogue,
    setCineBars, setCineFade, hideCutsceneSkip,
} from '../../../../core/dom.js';
import { setAvatarRadioPose } from '../../../../entities/playerAvatar.js';
import { disposeRobot, queueBoom } from '../../../../entities/robots.js';
import { spawnBloodBurst } from '../../../../entities/effects.js';
import { spawnMachineWreckFx } from '../../../../entities/spawnMachine.js';
import { beginMachineExit, stepMachineExit, EXIT_SEC } from '../../../../entities/machineBirth.js';
import { spawnCampaignRobot, scaleSpawnCounts } from '../../utility/common.js';
import { rand, segPointDist2 } from '../../../../utils/math.js';

// Naskah dipatok sebagai data agar smoke bisa memeriksa teks dan urutannya.
export const STAGE6_DIALOGUE = dialogueMap('campaign.stage6.lines');

// --- Fase (dimiliki chapter yang sedang aktif) -----------------------------
export let phase = 'opening';
export const setPhase = p => { phase = p; };
export let complete = false;
export const setComplete = v => { complete = v; };

// --- Cine bersama ----------------------------------------------------------
export let cine = null;
export const setCine = c => { cine = c; };
export const cineCam = { x: CAM_OFF_DEFAULT.x, y: CAM_OFF_DEFAULT.y, z: CAM_OFF_DEFAULT.z };

export function cleanupCine(revealSec = 0) {
    cine = null; hideCutsceneSkip(); setCineFocus(null); setCineBars(false);
    setCineFade(0, revealSec); setCinematicActive(false); setAvatarRadioPose(false);
}

// --- Manajer CHAPTER (sub-scene) -------------------------------------------
export let sub = null;
let subLoading = false;
let subLoadingRun = 0;

const chapterLoadingMinMs = () => {
    const v = CFG.campaign.stage6?.chapterLoadingMinMs;
    return typeof v === 'number' ? Math.max(0, v) : 900;
};

const renderWarmFrame = () => {
    if (composer && postFxOn) composer.render();
    else if (renderer) renderer.render(scene, viewCam);
};

async function minChapterHold(t0) {
    const rem = chapterLoadingMinMs() - (Date.now() - t0);
    if (rem > 0) await new Promise(r => setTimeout(r, rem));
}

function enterSubNow(next, opts = {}) {
    if (sub && sub.exit) sub.exit();
    sub = next;
    if (next && next.enter) next.enter(opts);
}

async function runSubLoading(next, opts = {}) {
    const t0 = Date.now();
    const run = ++subLoadingRun;
    subLoading = true;
    setCinematicActive(true);
    showLoading();
    await loadingStep(12, opts.loadingLabel || 'Loading headquarters...');
    if (run !== subLoadingRun) return;
    enterSubNow(next, { ...opts, loading: false, fade: false });
    setCinematicActive(true);
    setCineBars(false); setCineFade(1, 0);
    await loadingStep(58, 'Preparing headquarters...');
    if (run !== subLoadingRun) return;
    if (renderer) renderer.compile(scene, viewCam);
    await loadingStep(76, 'Warming up...');
    for (let i = 0; i < 3; i++) {
        renderWarmFrame();
        await loadingStep(84 + i * 5, 'Warming up...');
        if (run !== subLoadingRun) return;
    }
    await loadingStep(100, 'Ready!');
    if (run !== subLoadingRun) return;
    await minChapterHold(t0);
    if (run !== subLoadingRun) return;
    hideLoading();
    setCinematicActive(false);
    setCineFade(0, CFG.campaign.stage6?.fadeSec ?? 0.5);
    subLoading = false;
}

export function enterSub(next, opts = {}) {
    if (opts.loading) {
        if (!subLoading) runSubLoading(next, opts);
        return;
    }
    enterSubNow(next, opts);
}

export function updateSubFade() { return subLoading; }

export function resetSub() { sub = null; subLoading = false; subLoadingRun++; hideLoading(); }
export const subFadeDebug = () => ({
    pending: false, sec: 0, loading: subLoading, loadingMinMs: chapterLoadingMinMs(),
});

// --- Mesin dialog (SATU antrean untuk seluruh stage; tak pernah di-reset
// antar chapter supaya urutan naskah tetap utuh) ---------------------------
let dialogueCurrent = null, dialogueQueue = [], dialogueSeen = new Set();
let dialogueT = 0, dialogueChars = 0, dialogueHook = null;

export const setDialogueHook = fn => { dialogueHook = fn; };

function renderDialogue() {
    if (!dialogueCurrent) { hideStageRadioDialogue(); return; }
    dialogueChars = Math.max(0, Math.min(dialogueCurrent.text.length, dialogueChars | 0));
    showStageRadioDialogue(dialogueCurrent.speaker,
        dialogueCurrent.text.slice(0, dialogueChars), dialogueChars < dialogueCurrent.text.length);
}

function nextDialogue() {
    dialogueCurrent = dialogueQueue.shift() || null;
    dialogueT = 0; dialogueChars = 0;
    if (dialogueCurrent) { if (dialogueHook) dialogueHook(dialogueCurrent.key); }
    else setAvatarRadioPose(false);
    renderDialogue();
}

export function queueDialogue(key, repeat = false) {
    const line = STAGE6_DIALOGUE[key];
    if (!line || (!repeat && dialogueSeen.has(key))) return false;
    if (!repeat) dialogueSeen.add(key);
    dialogueQueue.push({ key, ...line });
    if (!dialogueCurrent) nextDialogue();
    return true;
}

export function updateDialogue(dt) {
    if (!dialogueCurrent) return;
    const D = CFG.campaign.dialogue;
    dialogueT += dt;
    while (dialogueCurrent) {
        const sec = dialogueCurrent.text.length / Math.max(1, D.cps) + Math.max(0, D.holdSec);
        if (dialogueT < sec) {
            dialogueChars = Math.floor(dialogueT * Math.max(1, D.cps)); renderDialogue(); return;
        }
        dialogueChars = dialogueCurrent.text.length; renderDialogue();
        dialogueT -= sec; nextDialogue();
    }
}

export function resetDialogue() {
    dialogueCurrent = null; dialogueQueue = []; dialogueSeen = new Set();
    dialogueT = 0; dialogueChars = 0; hideStageRadioDialogue();
}

// Putuskan dialog aktif/antrean tanpa menghapus `seen`. Dipakai saat pindah
// Arrival -> HQ agar kalimat chapter lama tidak ikut terbawa ke kantor.
export function clearDialogueQueue() {
    dialogueCurrent = null; dialogueQueue = [];
    dialogueT = 0; dialogueChars = 0;
    hideStageRadioDialogue(); setAvatarRadioPose(false);
}

export const dialogueIdle = () => !dialogueCurrent && !dialogueQueue.length;
export const dialogueSeenKey = k => dialogueSeen.has(k);
export const dialogueCurrentLine = () => dialogueCurrent;
export const dialogueCharCount = () => dialogueChars;

export const stage6DialogueDebug = () => ({
    key: dialogueCurrent?.key || null,
    speaker: dialogueCurrent?.speaker || '', text: dialogueCurrent?.text || '',
    chars: dialogueChars,
    shown: dialogueCurrent ? dialogueCurrent.text.slice(0, dialogueChars) : '',
    typing: !!dialogueCurrent && dialogueChars < dialogueCurrent.text.length,
    queued: dialogueQueue.map(x => x.key), seen: [...dialogueSeen],
});

// --- Robot -----------------------------------------------------------------
export function countEncounter(name) {
    let n = 0;
    for (const z of robots) if (z.stage === 6 && z.encounter === name) n++;
    return n;
}

export function spawnOne(cls, p, encounter, active = true) {
    spawnCampaignRobot(p.x + rand(-2.5, 2.5), p.z + rand(-2.5, 2.5), 6, cls, active);
    const z = robots[robots.length - 1]; z.encounter = encounter;
    return z;
}

// SATU pintu masuk untuk seluruh populasi kedua chapter stage 6, jadi
// `CFG.campaign.stage6.robotCountMul` (2026-08-16, permintaan user: DUA KALI
// lipat) cukup dipasang di sini — hall, alarm sinyal, grid, exfil, office dan
// purge ikut sekaligus, dengan perbandingan C/B/A tiap encounter tetap utuh.
// Fabrikator `M` tak ikut: ia mencetak terus sampai dihancurkan dan sudah
// dipagari `machineMaxAlive`.
export const scaledEncounter = counts => {
    const n = scaleSpawnCounts([counts.C | 0, counts.B | 0, counts.A | 0], 6);
    return { C: n[0], B: n[1], A: n[2] };
};

export function spawnEncounter(points, name, counts, active = true) {
    if (!points || !counts) return 0;
    const want = scaledEncounter(counts);
    let k = 0;
    for (const cls of ['C', 'B', 'A'])
        for (let i = 0; i < Math.max(0, want[cls] | 0); i++, k++)
            spawnOne(cls, points[k % points.length], name, active);
    return k;
}

// Robot cetakan mesin berbaris keluar lewat pintunya, satu per satu.
const machineExits = [];
export function spawnFromMachine(m, name, counts, waves = 1) {
    const at = { x: m.x, z: m.z, y: 0, yaw: m.group.rotation.y };
    let k = 0;
    for (let w = 0; w < waves; w++) {
        const want = scaledEncounter(counts);
        for (const cls of ['C', 'B', 'A']) for (let i = 0; i < (want[cls] | 0); i++, k++) {
            const z = spawnOne(cls, m.hatch, name, true), p = z.mesh.position;
            machineExits.push(beginMachineExit(z, m.rig, at, { x: p.x, z: p.z }, EXIT_SEC, k * 0.38));
        }
    }
}
export function stepMachineExits(dt) {
    for (let i = machineExits.length - 1; i >= 0; i--)
        if (stepMachineExit(machineExits[i], dt) !== 'run') machineExits.splice(i, 1);
}

export function clearStageRobots() {
    machineExits.length = 0;
    for (let i = robots.length - 1; i >= 0; i--) {
        if (robots[i].stage !== 6) continue;
        disposeRobot(robots[i]); scene.remove(robots[i].mesh); robots.splice(i, 1);
    }
}

// --- Mesin pembuat robot (dipakai KEDUA chapter) ---------------------------
// Sapuan segmen prev->now: peluru senapan menempuh puluhan unit per frame, jadi
// uji titik per frame akan menembus rangka selebar apa pun.
function circleEntryT(x0, z0, x1, z1, cx, cz, r2) {
    const dx = x1 - x0, dz = z1 - z0;
    const fx = x0 - cx, fz = z0 - cz;
    const a = dx * dx + dz * dz;
    const c = fx * fx + fz * fz - r2;
    if (c < 0) return 0;
    if (a < 1e-9) return null;
    const q = 2 * (fx * dx + fz * dz);
    const disc = q * q - 4 * a * c;
    if (disc <= 0) return null;
    const t = (-q - Math.sqrt(disc)) / (2 * a);
    return t >= 0 && t <= 1 ? t : null;
}

export function machineBulletHit(b, list, hitRadius, blockedBeforeHit = null) {
    const r2 = Math.max(1, hitRadius) ** 2;
    const bx = b.mesh.position.x, bz = b.mesh.position.z;
    let hit = null, hitT = Infinity;
    for (const m of list) {
        if (!m.alive) continue;
        if (segPointDist2(b.px, 0, b.pz, bx, 0, bz, m.x, 0, m.z) >= r2) continue;
        const t = circleEntryT(b.px, b.pz, bx, bz, m.x, m.z, r2);
        if (t == null || t >= hitT) continue;
        const x = b.px + (bx - b.px) * t, z = b.pz + (bz - b.pz) * t;
        if (blockedBeforeHit && blockedBeforeHit(b, m, b.px, b.pz, x, z)) continue;
        hit = m; hitT = t;
    }
    if (!hit) return false;
    if (b.explosive) {
        hit.hp -= (b.damage != null ? b.damage : CFG.grenade.damage);
    } else {
        hit.hp -= (b.damage != null ? b.damage : CFG.weapons.bulletDamage) * (player.dmgMul || 1);
        stats.hits++;
        spawnBloodBurst(bx, 12 + Math.random() * 6, bz, b.dir.x, b.dir.z, 2, 0.5, 1.4, 0xffb24a);
    }
    hit.hitT = 1;
    return true;
}

export function machineBulletHits(list, hitRadius) {
    for (let j = bullets.length - 1; j >= 0; j--) {
        const b = bullets[j];
        if (!machineBulletHit(b, list, hitRadius)) continue;
        // Jalur batch membuang pelurunya sendiri, jadi ledakan impact juga
        // diantrikan di sini. Jalur bulletBlocked mengembalikan true dan
        // membiarkan updateBullets mengantrikannya tepat satu kali.
        if (b.explosive) {
            queueBoom(b.mesh.position.x, b.mesh.position.y, b.mesh.position.z,
                b.explodeR, false, 0, b.damage, b.boomSfx);
        }
        scene.remove(b.mesh); bullets.splice(j, 1);
    }
}

// Ledakan penghancurnya; bangkai gosongnya sendiri milik `wreckSpawnMachine`.
export function machineWreckFx(x, z) {
    spawnMachineWreckFx(x, z);
}
