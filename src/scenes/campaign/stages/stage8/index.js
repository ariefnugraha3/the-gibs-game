// Campaign Stage 8 — CISUMDAWU KILL ZONE.
// GRD LTV-45 berjalan otonom; player hanya snap kiri/kanan sambil menembak.
// Jalan/scenery bergerak dalam fixed pool, gameplay entity tetap stabil.

import { CFG } from '../../../../core/config.js';
import { dialogueMap } from '../../../../core/dialogue.js';
import { player, robots, keys, setCinematicActive } from '../../../../core/state.js';
import {
    scene, camera, viewCam, setCineFocus, addCamShake, CAM_OFF_DEFAULT,
    groundViewExtents,
} from '../../../../core/renderer.js';
import {
    showStageMsg, showStageRadioDialogue, hideStageRadioDialogue,
    setCineBars, setCineFade, showCutsceneSkip, hideCutsceneSkip,
    setBossHud, hideBossHud,
} from '../../../../core/dom.js';
import { updateUI } from '../../../../core/hud.js';
import { releaseInputs } from '../../../../core/input.js';
import { clearMoveTarget } from '../../../../entities/player.js';
import {
    avatarGroup, setAvatarVehiclePose, setAvatarRadioPose,
    avatarVehicleDebug, setAvatarCarried, setAvatarVehicleLean, setAvatarVehicleLeanCage,
} from '../../../../entities/playerAvatar.js';
import { disposeRobot, killRobot, damagePlayerImpact } from '../../../../entities/robots.js';
import { spawnCampaignRobot, countStageRobots } from '../../utility/common.js';
import { beginStageTransition, campaignJumpToStage } from '../../utility/transition.js';
import { registerCampaignWorldRoot } from '../../utility/campaignWorldRegistry.js';
import { saveCampaignStage } from '../../../../core/saveGame.js';
import { stage1Scene } from '../stage1/index.js';
import { stage9Scene } from '../stage9/index.js';
import { applyLightPreset, registerStageLight } from '../../../../world/lighting.js';
import { enterCityEnv } from '../../utility/cityscape.js';
import { PAL, EMISSIVE_MAX } from '../../../../world/palette.js';
import { addMergedStatic } from '../../../../utils/meshBatch.js';
import { rand, clamp } from '../../../../utils/math.js';
import { spawnAmmoDrop, spawnLoot } from '../../../../entities/drops.js';
import { currentWeapon } from '../../../../entities/weapons.js';
import {
    buildTacticalVehicleMesh, resetTacticalVehicleVisual,
    updateTacticalVehicleVisual, tacticalVehicleDebug, wreckTacticalVehicle,
} from '../../../../entities/tacticalVehicle.js';
import {
    buildEnemyPickupMesh, resetEnemyPickupVisual, updateEnemyPickupVisual,
    enemyPickupPassengerWorld, enemyPickupDebug, wreckEnemyPickup,
} from '../../../../entities/enemyPickup.js';
import {
    createCombatGunship, resetCombatGunship, updateCombatGunship, damageCombatGunship,
    combatGunshipDebug,
} from '../../../../entities/combatGunship.js';
import {
    createBarrelDropperRig, resetBarrelDroppers, spawnBarrelDropper,
    updateBarrelDroppers, barrelDropperBulletHits, clearBarrelDroppers, damageBarrelDropper,
    barrelDropperDebug, activeBarrelDroppers, activeDroppedBarrels,
    BARREL_DROPPER_DIMENSIONS, barrelSlotsNeeded,
} from './barrelDropper.js';
import {
    buildStage8Scenery, updateStage8Scenery, setStage8SceneryAct,
    resetStage8Scenery, stage8SceneryDebug, stage8SceneryActs,
    stage8SceneryMaterials, S8_SCENERY_ROWS, S8_SCENERY_AHEAD,
} from './scenery.js';
import { explodeAt, spawnGroundPuff } from '../../../../entities/effects.js';
import { spawnGibs, driftGore } from '../../../../entities/gore.js';
import {
    playLoopSFX, stopLoopSFX, playSFX, sfxTankMove, sfxHeli,
    sfxTankExplode, startBossMusic, stopMusic,
} from '../../../../utils/sfx.js';
import { mergeObjectInPlace } from '../../../../utils/meshBatch.js';
import { LEAVE_SEC, asciiClose, asciiFollow, asciiOn, asciiScript } from '../../../../ascii/cine.js';

// `PLAYER_X` adalah PUSAT kamera arena, bukan lagi posisi player. Player bisa
// maju/mundur sampai dekat tepi layar, jadi posisi hidupnya dibaca lewat
// `currentX` — pola yang sama persis dengan
// `currentZ` yang jadi sumber kebenaran ketika kemudi bebas menggantikan snap
// lajur (2026-08-19). Yang masih memakai PUSAT hanyalah batas arena dan titik
// start; semua yang MENGEJAR player memakai posisi hidupnya.
const OX = 270000, OZ = 0, PLAYER_X = OX;
// Nada genangan bangkai kendaraan: HITAM, bukan hijau. Hanya robot yang
// punya cairan coolant hijau (aturan user 2026-07-18).
const LTV_OIL = 0x141210;
const ROAD_MODULES = 20, MODULE_LEN = 84, ROAD_SPAN = ROAD_MODULES * MODULE_LEN;
// PENGAWAL BOS = SATU PASANG (2026-08-19, permintaan user): tepat satu truk
// barel + satu carrier robot. Jumlahnya adalah bentuk mekaniknya, bukan
// angka yang bisa diretune, jadi ia konstan di sini — persis seperti
// `TRAIN_CAR_COUNT` Stage 5 — dan poolnya diturunkan darinya.
const BOSS_ESCORT_TRUCKS = 1, BOSS_ESCORT_CARRIERS = 1;
const AIRPORT_X = OX + 1320;
const ASPHALT_LANES = Object.freeze([0, 1, 2, 4, 5, 6]);
const LANE_MULTIPLIERS = Object.freeze([-3, -2, -1, 0, 1, 2, 3]);
// Public default coordinates; live gameplay tetap membaca laneWidth dari CFG
// di laneWorldZ() agar retune tidak memerlukan perubahan logika scene.
export const S8_LANES = Object.freeze([-52.5, -35, -17.5, 0, 17.5, 35, 52.5]);
// Indonesia berkendara di sisi kiri; arah perjalanan +X berarti carriageway
// kiri berada di sisi -Z. Mulai di lajur tengah carriageway tersebut.
export const S8_START = Object.freeze({ x: PLAYER_X, z: S8_LANES[1] });
export const S8_AIRPORT = Object.freeze({ x: AIRPORT_X, z: 0 });

export const STAGE8_DIALOGUE = dialogueMap('campaign.stage8.lines');

let built = false, worldRoot = null, roadRoot = null, airportRoot = null;
let tacticalVehicle = null, gunship = null, staticBatch = [], scenery = null;
let barrelRig = null, haulersSpawned = 0;
// PENGAWAL BOS: satu PASANGAN (truk barel + carrier robot) yang dilacak
// lewat referensinya sendiri, bukan lewat pencacah. `bossEscortT < 0`
// berarti belum ada jadwal berjalan.
let bossEscortT = -1, bossEscortWaves = 0, bossHauler = null, bossCarrier = null;
const roadModules = [], pickupPool = [], dustPool = [], stageLights = [];
let roadWraps = 0, dustCursor = 0;

// MAJU/MUNDUR (2026-08-20, permintaan user "selain mobil player bisa belok
// kiri kanan, mobil player bisa bergerak ke depan dan ke belakang").
// `currentX` adalah sumber kebenaran posisi memanjang; `advanceVel` lajunya.
let currentX = PLAYER_X, advanceVel = 0;
// Batas maju/mundur mengikuti tepi tampilan, bukan angka arena simetris.
// Perspektif membuat ruang yang terlihat di depan lebih panjang daripada di
// belakang, jadi kedua batas memang harus berbeda.
let advanceMinOffset = -96, advanceMaxOffset = 96;
let advanceViewMinX = -96, advanceViewMaxX = 96;
let advanceBoundsFov = NaN, advanceBoundsAspect = NaN;
function refreshAdvanceBounds() {
    const fov = viewCam?.fov ?? 50, aspect = viewCam?.aspect ?? 1;
    if (fov === advanceBoundsFov && aspect === advanceBoundsAspect) return;
    const C = CFG.campaign.stage8;
    const view = groundViewExtents(CFG.player.eyeHeight, 0, driveCam);
    const inset = Math.max(0, C.advanceScreenInset ?? 42);
    const roadLimit = ROAD_SPAN / 2 - Math.max(0, C.pickupEntryInset ?? 24);
    advanceViewMinX = view.minX; advanceViewMaxX = view.maxX;
    advanceMinOffset = Math.max(view.minX + inset, -roadLimit);
    advanceMaxOffset = Math.min(view.maxX - inset, roadLimit);
    if (advanceMinOffset > advanceMaxOffset) {
        const mid = (advanceMinOffset + advanceMaxOffset) * 0.5;
        advanceMinOffset = mid; advanceMaxOffset = mid;
    }
    advanceBoundsFov = fov; advanceBoundsAspect = aspect;
}
const advanceMinX = () => { refreshAdvanceBounds(); return PLAYER_X + advanceMinOffset; };
const advanceMaxX = () => { refreshAdvanceBounds(); return PLAYER_X + advanceMaxOffset; };
// Laju maju/mundur puncak. DIJEPIT di bawah `roadSpeed` (dikali
// ADVANCE_SPEED_CAP) karena kalau player boleh mundur lebih cepat daripada
// aspal bergulir, rodanya harus berputar TERBALIK sementara seluruh
// pemandangan masih menyapu ke belakang: mengerem tak boleh jadi mundur.
const ADVANCE_SPEED_CAP = 0.9;
function advancePeakSpeed() {
    const C = CFG.campaign.stage8;
    const want = Math.max(0, C.advanceSpeed ?? 76);
    return Math.min(want, roadSpeed() * ADVANCE_SPEED_CAP);
}
// Laju kendaraan TERHADAP ASPAL: inilah yang diputar roda dan yang menentukan
// arah jalan sebenarnya, bukan `roadSpeed` sendirian.
const groundSpeed = () => Math.max(0, roadSpeed() + advanceVel);

let phase = 'opening', complete = false, stageElapsed = 0;
let groundSpawnT = 0, bossApproachT = 0;
let pickupsSpawned = 0, pickupsDestroyed = 0, firstPickupShown = false;
// KEMUDI BEBAS, BUKAN SNAP ANTAR LAJUR (2026-08-19, permintaan user "coba buat
// agar mobil player tidak snap ke kiri dan ke kanan dong. coba bikin lebih
// fleksibel"). `currentZ` kini SUMBER KEBENARAN — posisi lateral yang menerus —
// dan `laneIndex` hanyalah pembacaan lajur TERDEKAT darinya. Itulah yang membuat
// perubahan ini murah: seluruh sistem yang bertanya "player di lajur mana"
// (telegraph bos, kejaran truk barel) tetap berjalan apa adanya.
let laneIndex = 1, currentZ = S8_START.z, steerVel = 0;
let deathDelayT = 0, cine = null, vehicleLoop = null, rotorLoop = null;
const cineCam = new THREE.Vector3().copy(CAM_OFF_DEFAULT);
// Gameplay Stage 8 membutuhkan pandangan lebar untuk membaca carrier dari
// belakang sekaligus telegraph boss di lajur depan. Semua komponen offset awal
// dikalikan faktor yang sama agar kamera mundur tepat 20% tanpa mengubah sudut.
const DRIVE_CAM_PULLBACK = 1.20;
const driveCam = new THREE.Vector3(
    -112 * DRIVE_CAM_PULLBACK,
    106 * DRIVE_CAM_PULLBACK,
    102 * DRIVE_CAM_PULLBACK,
);
const mountPos = new THREE.Vector3();

let dialogueCurrent = null, dialogueQueue = [], dialogueSeen = new Set();
let dialogueT = 0, dialogueChars = 0;

function box(parent, mat, sx, sy, sz, x, y, z) {
    const m = new THREE.Mesh(new THREE.BoxGeometry(sx, sy, sz), mat);
    m.position.set(x, y, z); m.castShadow = true; m.receiveShadow = true; parent.add(m); return m;
}
function buildRoadModule(index, M) {
    const g = new THREE.Group();
    g.position.set(OX + (index - (ROAD_MODULES - 1) / 2) * MODULE_LEN, 0, OZ);
    const laneW = CFG.campaign.stage8.laneWidth;
    const carriageW = laneW * 3, carriageZ = laneW * 2;
    const shoulderZ = laneW * 3.5 + 6, railZ = laneW * 3.5 + 13;
    // Dua carriageway dan median yang benar-benar dapat dilintasi player.
    box(g, M.asphalt, MODULE_LEN + 1, 0.7, carriageW, 0, -0.22, -carriageZ);
    box(g, M.asphalt, MODULE_LEN + 1, 0.7, carriageW, 0, -0.22, carriageZ);
    box(g, M.grass, MODULE_LEN + 1, 0.82, laneW, 0, -0.14, 0);
    box(g, M.shoulder, MODULE_LEN + 1, 0.48, 12, 0, -0.36, -shoulderZ);
    box(g, M.shoulder, MODULE_LEN + 1, 0.48, 12, 0, -0.36, shoulderZ);
    // Garis lajur putus-putus dan tepi median.
    for (const z of [-laneW * 2.5, -laneW * 1.5, laneW * 1.5, laneW * 2.5])
        for (let x = -34; x <= 34; x += 22)
        box(g, M.white, 11, 0.08, 0.7, x, 0.17, z);
    for (const z of [-laneW * 0.5, laneW * 0.5])
        box(g, M.amber, MODULE_LEN, 0.09, 0.55, 0, 0.18, z);
    // Guardrail, reflector, tiang dan scenery berganti secara modular.
    for (const z of [-railZ, railZ]) {
        box(g, M.steel, MODULE_LEN, 0.45, 0.55, 0, 3.7, z);
        for (let x = -36; x <= 36; x += 18) box(g, M.steel, 0.55, 7.4, 0.55, x, 0, z);
    }
    // Lanskap latar TIDAK lagi dibangun di sini (2026-08-17, permintaan user
    // "perbaiki background di Stage 8"): tiga baris prop generik `index % 3`
    // (dua pohon / dua gudang / dua kerucut abu-abu) diganti pool lanskap dua
    // babak milik `scenery.js`. Modul jalan sekarang hanya berisi PERKERASAN
    // dan bangunan jalan tol — dek, marka, guardrail, gantry, portal, jembatan.
    if (index === 2 || index === 7) {
        const gantry = new THREE.Group(); gantry.position.set(0, 0, 0); g.add(gantry);
        const gantryZ = railZ + 3;
        for (const z of [-gantryZ, gantryZ]) box(gantry, M.steel, 2, 32, 2, 0, 16, z);
        box(gantry, M.steel, 2, 2, gantryZ * 2 + 2, 0, 31, 0);
    }
    // Landmark perjalanan ikut pool modul yang sama: tidak ada mesh baru saat
    // runtime. Bentuknya sengaja cutaway agar arena tetap terbaca top-down.
    if (index === 4) {
        // Portal cut-and-cover Cisumdawu: rangka berat + deret rib TERBUKA,
        // tanpa atap opak yang dapat menutupi player dan riders dari kamera.
        // Talud sampingnya beton (bukan lagi batu gelap) supaya ia terbaca
        // sebagai bangunan jalan di KEDUA babak lanskap, bukan bukit yang
        // tiba-tiba nongol di tengah kota.
        for (const x of [-36, -18, 0, 18, 36]) {
            for (const z of [-72, 72]) box(g, M.concrete, 3.5, 31, 6, x, 15.5, z);
            box(g, M.concrete, 3.5, 4, 148, x, 31, 0);
        }
        for (const z of [-84, 84]) box(g, M.concrete, MODULE_LEN, 16, 14, 0, 8, z);
        box(g, M.hazard, 5, 3, 128, -39, 27, 0);
    } else if (index === 6) {
        // Jembatan: pylon di luar carriageway dan rangka samping membuat
        // pergantian elevasi terbaca tanpa mengubah permukaan fisika.
        for (const x of [-25, 25]) for (const z of [-78, 78]) {
            box(g, M.steel, 5, 42, 5, x, 21, z);
            box(g, M.hazard, 10, 2, 10, x, 41, z);
        }
        for (const z of [-76, 76]) {
            box(g, M.steel, MODULE_LEN, 2, 2, 0, 12, z);
            for (let x = -36; x <= 36; x += 12)
                box(g, M.steel, 1, 18, 1, x, 9, z);
        }
    }
    const welded = mergeObjectInPlace(g);
    roadRoot.add(welded); roadModules.push(welded);
}

function buildAirport(M) {
    airportRoot = new THREE.Group(); worldRoot.add(airportRoot);
    const props = [];
    const add = (sx, sy, sz, x, y, z, mat) => {
        const m = new THREE.Mesh(new THREE.BoxGeometry(sx, sy, sz), mat);
        m.position.set(x, y, z); m.castShadow = true; m.receiveShadow = true;
        props.push(m); return m;
    };
    add(900, 1.2, 430, AIRPORT_X, -0.7, 0, M.concrete);
    add(650, 0.5, 105, AIRPORT_X, 0, 0, M.asphalt);
    for (let x = AIRPORT_X - 280; x <= AIRPORT_X + 280; x += 36)
        add(18, 0.08, 1, x, 0.35, 0, M.white);
    add(260, 52, 100, AIRPORT_X + 250, 26, -125, M.panel);
    add(270, 8, 112, AIRPORT_X + 250, 56, -125, M.hazard);
    add(170, 36, 76, AIRPORT_X + 85, 18, 145, M.gunmetal);
    for (const z of [-195, 195]) for (let x = AIRPORT_X - 330; x <= AIRPORT_X + 330; x += 82) {
        add(2, 28, 2, x, 14, z, M.steel); add(13, 1, 3, x, 28, z, M.amber);
    }
    staticBatch = addMergedStatic(airportRoot, props);
    // Pesawat siluet jauh untuk mengikat identitas bandara tanpa aset eksternal.
    const plane = new THREE.Group(); plane.position.set(AIRPORT_X + 170, 3, 85); airportRoot.add(plane);
    box(plane, M.white, 54, 4, 7, 0, 4, 0);
    box(plane, M.white, 13, 2, 58, -4, 4, 0);
    box(plane, M.hazard, 12, 8, 2, -24, 8, 0);
    airportRoot.visible = false;
}

function buildFx(M) {
    for (let i = 0; i < 24; i++) {
        const m = new THREE.Mesh(new THREE.BoxGeometry(1.4, 0.45, 2.2), M.dust);
        m.visible = false; m.userData.life = 0; worldRoot.add(m); dustPool.push(m);
    }
}

function buildWorld() {
    worldRoot = new THREE.Group(); scene.add(worldRoot);
    roadRoot = new THREE.Group(); worldRoot.add(roadRoot);
    const M = {
        asphalt: new THREE.MeshLambertMaterial({ color: PAL.rubber }),
        shoulder: new THREE.MeshLambertMaterial({ color: PAL.ink }),
        grass: new THREE.MeshLambertMaterial({ color: PAL.leaf }),
        concrete: new THREE.MeshLambertMaterial({ color: PAL.concrete }),
        steel: new THREE.MeshLambertMaterial({ color: PAL.steel }),
        white: new THREE.MeshLambertMaterial({ color: PAL.white }),
        amber: new THREE.MeshLambertMaterial({ color: PAL.amberDim, emissive: PAL.amber,
            emissiveIntensity: EMISSIVE_MAX * 0.35 }),
        hazard: new THREE.MeshLambertMaterial({ color: PAL.hazard }),
        gunmetal: new THREE.MeshLambertMaterial({ color: PAL.gunmetal }),
        panel: new THREE.MeshLambertMaterial({ color: PAL.panel }),
        dust: new THREE.MeshBasicMaterial({ color: PAL.concrete, transparent: true,
            opacity: 0.58, depthWrite: false }),
    };
    for (let i = 0; i < ROAD_MODULES; i++) buildRoadModule(i, M);
    // LANSKAP DUA BABAK (2026-08-17): kota Bandung -> persawahan Jawa Barat.
    // Ia hidup DI BAWAH `roadRoot` supaya swap ke Kertajati (roadRoot.visible =
    // false) memadamkannya bersama jalan, tanpa cabang tambahan.
    scenery = buildStage8Scenery(roadRoot, OX, OZ);
    buildAirport(M); buildFx(M);

    tacticalVehicle = buildTacticalVehicleMesh(7, PAL.gunmetal);
    worldRoot.add(tacticalVehicle.group);
    // Slot carrier: cap jalanan, dan minimal satu pengawal bos + satu slot
    // cadangan karena BANGKAI pengawal masih memakai slotnya beberapa detik
    // sesudah mati sementara penggantinya sudah boleh lahir.
    const pickupSlots = Math.max(3, CFG.campaign.stage8.maxActivePickups,
        BOSS_ESCORT_CARRIERS + 1);
    for (let i = 0; i < pickupSlots; i++) {
        const p = buildEnemyPickupMesh(7); worldRoot.add(p.group); pickupPool.push(p);
    }
    gunship = createCombatGunship(4.8);
    // MUSUH BAREL (2026-08-17, permintaan user). Pool tetap seperti pool lain
    // Stage 8: dua truk + slot barel, semuanya lahir di sini. Jumlah slotnya
    // DITURUNKAN DARI CONFIG (2026-08-18, permintaan user "lebih banyak ...
    // interval lebih singkat"): satu muatan penuh dapat berada di aspal
    // sekaligus — umur satu barel (dari `leadOffset` sampai dibuang di belakang
    // player) lebih panjang daripada seluruh rentetan jatuhnya — jadi pool yang
    // dipatok akan kelaparan diam-diam begitu `dropCount` dinaikkan.
    const bdC = CFG.campaign.stage8.barrelDropper;
    // Duel bos memakai TEPAT SATU truk MENETAP (2026-08-19) — satu pasang
    // pengawal, tak pernah dua — jadi capnya tak pernah melebihi cap jalanan.
    // Slot truknya tetap dilebihkan karena BANGKAI masih memakai slotnya
    // beberapa detik walau tak lagi dihitung aktif.
    const maxTrucks = Math.max(bdC.maxActive || 1, BOSS_ESCORT_TRUCKS);
    barrelRig = createBarrelDropperRig(worldRoot, 7, maxTrucks + 2,
        barrelSlotsNeeded(maxTrucks));

    // Konfigurasi lampu tetap: delapan lampu arena + empat apron, tidak pernah
    // dibuat/dihapus saat boss atau arrival muncul.
    for (let i = 0; i < 8; i++) {
        const L = new THREE.PointLight(i % 2 ? PAL.amber : PAL.tech, 0.42, 190);
        L.position.set(OX + (i - 3.5) * 70, 30, i % 2 ? 90 : -90);
        scene.add(L); registerStageLight('campaign-8', L); stageLights.push(L);
    }
    for (let i = 0; i < 4; i++) {
        const L = new THREE.PointLight(PAL.amber, 0.38, 180);
        L.position.set(AIRPORT_X - 180 + i * 120, 28, i % 2 ? 155 : -155);
        scene.add(L); registerStageLight('campaign-8', L); stageLights.push(L);
    }
}

export function ensureWorld() {
    if (built) return;
    built = true; buildWorld();
    registerCampaignWorldRoot({
        key: 'campaign-8', root: worldRoot, lightsKey: 'campaign-8',
        bounds: { x0: OX - 3000, x1: OX + 3000, z0: OZ - 2000, z1: OZ + 2000 },
        warmupViews: [{ x: S8_START.x, y: 0, z: S8_START.z }],
    });
}
export const worldBuilt = () => built;

function renderDialogue() {
    if (!dialogueCurrent) { hideStageRadioDialogue(); return; }
    dialogueChars = clamp(dialogueChars | 0, 0, dialogueCurrent.text.length);
    showStageRadioDialogue(dialogueCurrent.speaker,
        dialogueCurrent.text.slice(0, dialogueChars), dialogueChars < dialogueCurrent.text.length);
}
function nextDialogue() {
    dialogueCurrent = dialogueQueue.shift() || null; dialogueT = 0; dialogueChars = 0;
    renderDialogue();
}
function queueDialogue(key, repeat = false) {
    const line = STAGE8_DIALOGUE[key];
    if (!line || (!repeat && dialogueSeen.has(key))) return false;
    if (!repeat) dialogueSeen.add(key);
    dialogueQueue.push({ key, ...line }); if (!dialogueCurrent) nextDialogue(); return true;
}
function updateDialogue(dt) {
    if (!dialogueCurrent) return;
    const D = CFG.campaign.dialogue; dialogueT += dt;
    while (dialogueCurrent) {
        const sec = dialogueCurrent.text.length / Math.max(1, D.cps) + Math.max(0, D.holdSec);
        if (dialogueT < sec) {
            dialogueChars = Math.floor(dialogueT * Math.max(1, D.cps)); renderDialogue(); return;
        }
        dialogueChars = dialogueCurrent.text.length; renderDialogue(); dialogueT -= sec; nextDialogue();
    }
}
function resetDialogue() {
    dialogueCurrent = null; dialogueQueue = []; dialogueSeen = new Set();
    dialogueT = 0; dialogueChars = 0; hideStageRadioDialogue();
}

function roadSpeed() { return CFG.campaign.stage8.roadSpeed; }
function laneWorldZ(index) {
    const i = clamp(index | 0, 0, LANE_MULTIPLIERS.length - 1);
    return OZ + LANE_MULTIPLIERS[i] * CFG.campaign.stage8.laneWidth;
}

function spawnDust(x, z, burst = false) {
    if (!dustPool.length) return;
    const n = burst ? 4 : 1;
    for (let i = 0; i < n; i++) {
        const d = dustPool[dustCursor++ % dustPool.length];
        d.visible = true; d.userData.life = burst ? 0.8 : 0.42;
        d.position.set(x + rand(-7, 7), 1.1, z + rand(-5, 5));
        d.scale.setScalar(burst ? rand(1.2, 2) : 0.8);
    }
}
function updateDust(dt) {
    for (const d of dustPool) if (d.visible) {
        d.userData.life -= dt; d.position.x -= roadSpeed() * dt * 0.45;
        d.position.y += dt * 3.5; d.scale.multiplyScalar(1 + dt * 1.4);
        if (d.userData.life <= 0) d.visible = false;
    }
}
// BABAK LANSKAP (2026-08-17, permintaan user): Cisumdawu berangkat dari
// pinggiran KOTA BANDUNG, lalu — "ketika hampir melawan boss" — berpindah ke
// PERSAWAHAN JAWA BARAT dan TETAP di sana sepanjang duel gunship sampai
// Kertajati. Ambangnya diturunkan dari kemajuan pengejaran (bagian carrier yang
// sudah hancur), bukan waktu, supaya peralihannya selalu mendarat tepat sebelum
// carrier terakhir — jauh sebelum boss benar-benar datang.
function sceneryTargetAct() {
    if (phase !== 'opening' && phase !== 'highway' && phase !== 'groundPursuit') return 'rice';
    const C = CFG.campaign.stage8;
    const frac = C.scenery?.riceAfterFraction ?? 0.65;
    return pickupsDestroyed / Math.max(1, C.groundPickupTarget) >= frac ? 'rice' : 'city';
}
function updateRoad(dt) {
    if (!roadRoot.visible) return;
    const dx = roadSpeed() * dt;
    for (const g of roadModules) {
        g.position.x -= dx;
        while (g.position.x < OX - ROAD_SPAN / 2) { g.position.x += ROAD_SPAN; roadWraps++; }
    }
    updateStage8Scenery(scenery, dt, roadSpeed());
    // SISA TEMPUR IKUT JALAN, BUKAN KENDARAAN PLAYER (2026-08-17, permintaan
    // user "ketika robot dan mobilnya hancur, serpihan mereka tertinggal di
    // tempat, tidak ikut bergerak"). Stage 8 adalah arena koordinat-stabil:
    // GRD LTV-45 tinggal di dalam jendela sempit sekitar `PLAYER_X` (ia bisa
    // maju/mundur sejak 2026-08-20, tapi tak pernah menempuh jalan itu sendiri)
    // dan jalanlah yang bergulir. Serpihan, bangkai dan genangan coolant yang
    // dibiarkan di koordinat dunianya karena itu praktis diam TERHADAP
    // KENDARAAN — di layar ia terlihat terseret ikut jalan
    // selamanya. `driftGore` menggulirkannya pada laju tanah yang sama persis,
    // jadi ia benar-benar ditinggalkan di aspal. Ini masalah yang sama dengan
    // perjalanan Stage 5 (2026-08-09) dan memakai helper yang sama.
    // TANPA pengecualian: berbeda dari gerbong kereta Stage 5 yang punya lantai,
    // di sini tidak ada satu pun permukaan yang ikut kendaraan — apa pun yang
    // jatuh (termasuk pelat armor player yang pecah) jatuh ke jalan.
    driftGore(dx);
}
// Babak tujuan dievaluasi SEKALI di ujung frame, sesudah kill carrier dibukukan
// — kalau dievaluasi di dalam `updateRoad` (yang berjalan sebelum
// `updatePickups`), carrier ke-N yang melewati ambang baru terbaca satu frame
// kemudian. Stage hanya menetapkan babak TUJUAN; pergantiannya menjalar lewat
// wrap dan satu tata-ulang di luar layar (lihat scenery.js aturan 2).
function syncSceneryAct() { setStage8SceneryAct(scenery, sceneryTargetAct()); }

// KONTEKS PENGANGKUT BAREL. `viewMaxX`/`roadEdge` memakai perhitungan yang sama
// persis dengan `spawnPickup`, jadi truk pun tak pernah menyembul di tengah layar.
function barrelCtx(dt) {
    const C = CFG.campaign.stage8;
    const view = groundViewExtents(CFG.player.eyeHeight, 0, driveCam);
    const gameplay = !cine && !complete;
    return {
        dt, playerX: currentX, playerZ: currentZ,
        laneIndex, laneZ: laneWorldZ, roadSpeed: roadSpeed(),
        viewFocusX: PLAYER_X, viewMaxX: view.maxX,
        // DUA JANGKAR YANG BERBEDA. `playerX` di atas IKUT player (truk
        // mengejarnya), tetapi kamera dan ujung pool jalan terikat PUSAT arena.
        // Dengan begitu mobil boleh berpindah sampai tepi layar tanpa membuat
        // truk lahir di tengah tampilan atau di luar aspal.
        roadMaxX: PLAYER_X + ROAD_SPAN / 2 - C.pickupEntryInset,
        offscreenMargin: C.pickupOffscreenMargin,
        // Menjatuhkan barel dan menabrak player hanya saat permainan berjalan;
        // sepanjang cutscene truknya tetap ikut jalan tetapi berhenti bekerja.
        dropping: gameplay, canHit: gameplay,
    };
}
function onHaulerKilled(t) {
    const value = CFG.campaign.stage8.barrelDropper.loot;
    if (value > 0) spawnLoot(currentX, t.z, value, 1);
}
function updateHaulers(dt) {
    if (!barrelRig || !roadRoot.visible) return;
    updateBarrelDroppers(barrelRig, barrelCtx(dt));
    if (!cine && !complete) barrelDropperBulletHits(barrelRig, onHaulerKilled);
}

function syncVehicle(dt = 0) {
    if (!tacticalVehicle) return;
    // Gunner anchor lokal x=-0,62 m; scaleX sudah memuat normalisasi panjang,
    // jadi body tetap tepat di bawah pivot setelah dimensi GRD berubah.
    tacticalVehicle.group.position.set(currentX + 0.62 * tacticalVehicle.scaleX, 0, currentZ);
    // Moncong ikut mengarah ke tujuan kemudi. Objek menghadap +x, dan Ry positif
    // memutar hidungnya ke -z, jadi tandanya dibalik. Murni visual, tetapi
    // inilah yang membuat kemudi bebas terbaca sebagai menyetir.
    const bodyYaw = playerVehicleYaw();
    tacticalVehicle.group.rotation.y = bodyYaw;
    // BAN DEPAN IKUT BERBELOK (2026-08-19, permintaan user). Sudutnya bukan
    // angka rasa: kendaraan melaju ke depan pada `roadSpeed` sambil bergeser
    // menyamping pada `steerVel`, jadi arah jalannya yang sebenarnya adalah
    // `atan2(lateral, maju)` — dan itulah ke mana ban depan harus menunjuk.
    // Yaw badan dikurangkan karena rodanya anak dari grup yang SUDAH ter-yaw;
    // tanpa itu setirnya terhitung dua kali. Tanda negatif: objek menghadap +x,
    // dan Ry positif memutar hidungnya ke -z.
    const travelYaw = -Math.atan2(steerVel, Math.max(1, groundSpeed()));
    updateTacticalVehicleVisual(tacticalVehicle, dt, {
        doorOpen: 0, hatchOpen: phase === 'arrival' || phase === 'complete' ? 0 : 1,
        // Roda berputar pada laju terhadap ASPAL, bukan laju gulir jalan: ketika
        // player menambah atau mengurangi laju, itulah yang terlihat di bannya.
        engineOn: !complete, speed: groundSpeed(),
        steer: travelYaw - bodyYaw,
    });
}

// Lajur TERDEKAT dari posisi lateral menerus: satu-satunya cara `laneIndex`
// diperbarui sekarang.
function nearestLane(z) {
    const w = CFG.campaign.stage8.laneWidth;
    return clamp(Math.round((z - OZ) / w) + 3, 0, LANE_MULTIPLIERS.length - 1);
}
// Pita median (rumput/tanah) — dipakai untuk perlambatan dan debu, bukan lagi
// untuk memilih durasi perpindahan slot.
function onMedianBand(z) {
    return Math.abs(z - laneWorldZ(3)) < CFG.campaign.stage8.laneWidth * 0.5;
}
function updateLaneControl(dt) {
    const C = CFG.campaign.stage8;
    // A/D DITAHAN, bukan tepi tombol: kendaraan menyetir selama tombolnya
    // ditekan dan berhenti di mana pun ia dilepas.
    const dir = (keys.d ? 1 : 0) - (keys.a ? 1 : 0);
    // Laju menyamping maksimum diturunkan dari `laneChangeSec` yang sudah ada,
    // jadi satu lajur tetap memakan waktu yang sama seperti sebelum kemudi ini
    // ada — yang berubah rasanya, bukan kecepatannya.
    const maxV = C.laneWidth / Math.max(0.05, C.laneChangeSec);
    const wasMedian = onMedianBand(currentZ);
    // Rumput median memperlambat, memakai perbandingan `medianChangeSec` yang
    // sudah ada supaya angka itu tetap berarti setelah snap-nya hilang.
    const cap = maxV * (wasMedian
        ? Math.max(0.05, C.laneChangeSec) / Math.max(0.05, C.medianChangeSec) : 1);
    // Percepatan/redaman: INILAH yang membuatnya terasa analog. Dilepas pun ia
    // masih meluncur sebentar, bukan berhenti mendadak di garis lajur.
    const ease = Math.min(1, dt / Math.max(0.02, C.steerEaseSec ?? 0.18));
    const prevVel = steerVel;
    steerVel += (dir * cap - steerVel) * ease;
    if (!dir && Math.abs(steerVel) < 0.4) steerVel = 0;
    const lo = laneWorldZ(0), hi = laneWorldZ(LANE_MULTIPLIERS.length - 1);
    const next = clamp(currentZ + steerVel * dt, lo, hi);
    if (next <= lo || next >= hi) steerVel = 0;   // menekan pagar tepi jalan
    // HEMPASAN INERSIA (2026-08-19, permintaan user "ketika berbelok, major
    // gibran tidak menampilkan animasi jalan. tampilkan animasi seperti
    // terhempas. tau kan? aksi reaksi newton"). Yang dikirim adalah PERCEPATAN
    // menyampingnya, dinormalisasi terhadap percepatan puncak yang mungkin
    // (laju puncak dicapai dalam `steerEaseSec`) — bukan kecepatannya, karena
    // yang melempar tubuh memang perubahan kecepatan. Rig avatar yang membalik
    // tandanya.
    const peakAccel = maxV / Math.max(0.02, C.steerEaseSec ?? 0.18);
    const accel = dt > 0 ? (steerVel - prevVel) / dt : 0;
    setAvatarVehicleLean(clamp(accel / peakAccel, -1, 1));
    currentZ = next;
    laneIndex = nearestLane(currentZ);
    // MAJU/MUNDUR (2026-09-13). W/S ditahan seperti kontrol pesawat Stage 10:
    // input langsung memberi laju, dan lepas input langsung menghentikan laju.
    const fwd = (keys.w ? 1 : 0) - (keys.s ? 1 : 0);
    const peakA = advancePeakSpeed();
    advanceVel = fwd * peakA;
    const advanceLo = advanceMinX(), advanceHi = advanceMaxX();
    const nx = clamp(currentX + advanceVel * dt, advanceLo, advanceHi);
    // Menekan ujung jendela: hentikan lajunya, supaya arah baliknya tak lengket.
    if (nx <= advanceLo || nx >= advanceHi) advanceVel = 0;
    currentX = nx;
    const nowMedian = onMedianBand(currentZ);
    if (nowMedian !== wasMedian) { spawnDust(currentX - 8, currentZ, true); addCamShake(0.8); }
    else if (nowMedian && Math.abs(steerVel) > 1 && Math.random() < dt * 18)
        spawnDust(currentX - 10, currentZ, false);
    camera.position.set(currentX, CFG.player.eyeHeight, currentZ);
    player.vy = 0; player.onGround = true; syncVehicle(dt);
}

function freePickup() { return pickupPool.find(p => !p.active); }
function activePursuerCount() {
    let n = 0; for (const z of robots) if (z.stage === 8 && z.mounted) n++; return n;
}
function activePickupCount() { return pickupPool.filter(p => p.active && !p.wreck).length; }

// Mengembalikan carrier yang lahir (bukan boolean) supaya duel bos bisa
// melacak pasangan pengawalnya lewat referensi, bukan lewat pencacah.
function spawnPickup(classes, eventIndex) {
    const p = freePickup(); if (!p) return null;
    const C = CFG.campaign.stage8;
    resetEnemyPickupVisual(p); p.active = true; p.group.visible = true;
    p.eventIndex = eventIndex;
    // Entry bergantian dari belakang/depan agar carrier selalu lahir di ujung
    // fixed road pool, jauh di luar tapak pandang. Semuanya tetap searah +X.
    const fromRear = pickupsSpawned % 2 === 0;
    p.entrySide = fromRear ? 'rear' : 'front';
    const dir = fromRear ? -1 : 1;
    // Semua carrier menghadap +X. Kendaraan dari ujung depan adalah target
    // yang lebih lambat dan sedang disusul, bukan kendaraan yang melawan arus.
    // Karena Indonesia memakai lajur kiri, keduanya masuk di carriageway -Z.
    const laneSet = [0, 1, 2];
    const sameSide = pickupPool.filter(q => q.active && !q.wreck
        && q.entrySide === p.entrySide).length - 1;
    p.lane = laneSet[(pickupsSpawned / 2 | 0) % laneSet.length];
    const view = groundViewExtents(CFG.player.eyeHeight, 0, driveCam);
    // Entry harus memenuhi DUA syarat berjangkar berbeda (2026-08-20): berada
    // di ujung POOL JALAN — benda dunia, terikat PUSAT arena — dan berada di
    // luar TAPAK PANDANG, yang ikut bergerak bersama player. Diambil yang
    // paling jauh ke luar, jadi keduanya selalu terpenuhi sekaligus.
    const roadEnd = PLAYER_X + (fromRear ? -1 : 1) * (ROAD_SPAN / 2 - C.pickupEntryInset);
    p.entryViewEdgeX = PLAYER_X + (fromRear ? view.minX : view.maxX);
    const outsideView = p.entryViewEdgeX
        + (fromRear ? -C.pickupOffscreenMargin : C.pickupOffscreenMargin);
    p.entryX = fromRear ? Math.min(roadEnd, outsideView) : Math.max(roadEnd, outsideView);
    p.targetX = currentX + dir * (C.pickupCombatOffset
        + Math.max(0, sameSide) * C.pickupCombatSpacing);
    p.group.position.set(p.entryX, 0, laneWorldZ(p.lane));
    p.group.rotation.y = 0;
    p.passengers = [];
    for (let i = 0; i < 3; i++) {
        spawnCampaignRobot(p.group.position.x, p.group.position.z, 8, classes[i], true);
        const z = robots[robots.length - 1];
        z.mounted = true; z.mountSlot = i; z.pickup = p; z.state = 'mounted';
        z.moving = false; z.aiming = true; z.encounter = `pickup-${pickupsSpawned + 1}`;
        p.passengers.push(z);
    }
    pickupsSpawned++;
    if (!firstPickupShown) {
        firstPickupShown = true; queueDialogue('pickupSystem'); queueDialogue('pickupGibran');
        showStageMsg('DESTROY ALL THREE RIDERS TO DISABLE EACH PURSUIT VEHICLE', 5200);
    }
    return p;
}

function destroyPickup(p) {
    if (p.wreck) return;
    p.wreck = true; p.wreckT = 0; pickupsDestroyed++;
    const px = p.group.position.x, pz = p.group.position.z;
    explodeAt(new THREE.Vector3(px, 7, pz), 0.1, 0, sfxTankExplode);
    // HANCUR BERKEPING-KEPING (2026-08-18, permintaan user "mobil yang dikendarai
    // musuh juga hancur berkeping-keping") — sistem bangkai yang sama dengan
    // GRD LTV-45 milik player. Nada genangannya HITAM: hanya robot yang punya
    // coolant hijau.
    spawnGibs(px, 9, pz, 14, -1, 0, 2.0, PAL.gunmetal, 0.4, LTV_OIL);
    spawnGibs(px, 6, pz, 8, 1, 0.4, 1.5, PAL.steel, 0.4, LTV_OIL);
    spawnGroundPuff(px, pz, 0x6b5a44, 6, 1.6);
    wreckEnemyPickup(p);
    addCamShake(2.6);
    if (pickupsDestroyed % Math.max(1, CFG.campaign.stage8.ammoEveryDestroyedPickups) === 0) {
        const w = player.owned[currentWeapon] ? currentWeapon : 'pistol';
        spawnAmmoDrop(currentX, currentZ, w, 12);
    }
}

// Both vehicles may yaw while changing lanes, so collision uses their drawn
// length/width envelopes rather than a generous circular proximity test.
function vehicleBoxesOverlap(ax, az, aLength, aWidth, aYaw, bx, bz, bLength, bWidth, bYaw) {
    const dx = bx - ax, dz = bz - az;
    const afx = Math.cos(aYaw), afz = -Math.sin(aYaw);
    const asx = Math.sin(aYaw), asz = Math.cos(aYaw);
    const bfx = Math.cos(bYaw), bfz = -Math.sin(bYaw);
    const bsx = Math.sin(bYaw), bsz = Math.cos(bYaw);
    const al = aLength * 0.5, aw = aWidth * 0.5;
    const bl = bLength * 0.5, bw = bWidth * 0.5;
    const overlaps = (ux, uz) => Math.abs(dx * ux + dz * uz) <=
        al * Math.abs(afx * ux + afz * uz) + aw * Math.abs(asx * ux + asz * uz)
        + bl * Math.abs(bfx * ux + bfz * uz) + bw * Math.abs(bsx * ux + bsz * uz);
    return overlaps(afx, afz) && overlaps(asx, asz) && overlaps(bfx, bfz) && overlaps(bsx, bsz);
}

function playerVehicleYaw() {
    const maxV = CFG.campaign.stage8.laneWidth
        / Math.max(0.05, CFG.campaign.stage8.laneChangeSec);
    return -clamp(steerVel / maxV, -1, 1) * 0.16;
}

function pickupHitsPlayerVehicle(p) {
    if (!p || p.wreck || !tacticalVehicle || !p.dimensionsWorld) return false;
    const playerDims = tacticalVehicle.dimensionsWorld;
    const playerX = currentX + 0.62 * tacticalVehicle.scaleX;
    return vehicleBoxesOverlap(playerX, currentZ, playerDims.length, playerDims.width,
        playerVehicleYaw(), p.group.position.x, p.group.position.z,
        p.dimensionsWorld.length, p.dimensionsWorld.width, p.group.rotation.y);
}

function detonatePickup(p, playerDamage = 0) {
    if (!p || !p.active || p.wreck) return false;
    const px = p.group.position.x, pz = p.group.position.z;
    // A carrier is one target with its mounted crew. Leaving riders alive on
    // a wreck would make the encounter impossible to finish.
    for (let i = robots.length - 1; i >= 0; i--)
        if (robots[i].pickup === p) killRobot(i, { cause: 'explosion' });
    destroyPickup(p);
    if (playerDamage > 0) damagePlayerImpact(playerDamage, px, pz);
    return true;
}

function updatePickups(dt) {
    const C = CFG.campaign.stage8;
    for (const p of pickupPool) if (p.active) {
        const living = p.passengers.filter(z => robots.includes(z));
        if (!p.wreck && living.length === 0) destroyPickup(p);
        if (p.wreck) {
            // Bangkai MENGEREM lalu DIAM DI JALAN (2026-08-17, permintaan user):
            // laju surutnya turun 1,35x -> 1,0x laju tanah dalam setengah detik,
            // jadi ia terbaca berhenti di aspal dan ditinggalkan — bukan terus
            // meluncur mundur lebih cepat daripada jalan di bawahnya.
            p.group.position.x -= roadSpeed() * dt * Math.max(1, 1.35 - p.wreckT * 0.7);
            updateEnemyPickupVisual(p, dt, { active: true, wreck: true, speed: C.pickupSpeed });
            if (p.wreckT >= C.pickupWreckSec || p.group.position.x < currentX - 250)
                resetEnemyPickupVisual(p);
            continue;
        }
        p.group.position.x += (p.targetX - p.group.position.x)
            * Math.min(1, dt * C.pickupApproachRate);
        // Sedikit lane weaving, tanpa memakai median.
        p.group.position.z += (laneWorldZ(p.lane) - p.group.position.z) * Math.min(1, dt * 2.2);
        updateEnemyPickupVisual(p, dt, { active: true, wreck: false, speed: C.pickupSpeed });
        if (pickupHitsPlayerVehicle(p)) detonatePickup(p, C.pickupRamDamage ?? 40);
    }
}

function updateGroundSpawner(dt) {
    const C = CFG.campaign.stage8;
    if (pickupsSpawned >= C.groundPickupTarget) return;
    groundSpawnT -= dt;
    if (groundSpawnT > 0 || activePickupCount() >= C.maxActivePickups || !freePickup()) return;
    const loads = C.groundLoads || [];
    const classes = loads.length ? loads[pickupsSpawned % loads.length] : ['B', 'B', 'A'];
    if (spawnPickup(classes, pickupsSpawned)) {
        groundSpawnT = C.groundSpawnGapSec;
        // SATU PENGANGKUT BAREL SETIAP `everyPickups` CARRIER ROBOT (2026-08-17,
        // permintaan user "munculkan 1 setiap setelah 5 mobil pickup robot yang
        // muncul"). Hitungannya memakai carrier yang MUNCUL, bukan yang hancur,
        // jadi ia tidak bisa dihindari dengan menunda pertempuran.
        const every = Math.max(1, C.barrelDropper.everyPickups | 0);
        if (pickupsSpawned % every === 0) spawnHauler();
    }
}
// TANPA PENGUMUMAN KEDATANGAN (2026-08-19, permintaan user "hilangkan prompt
// info kedatangan mobil barel, player gak sebodoh itu"). Dulu pengangkut
// pertama memicu dua baris radio + satu pesan tutorial yang mengeja mekaniknya.
// Semuanya dibuang: truknya sudah menelegraphkan dirinya sendiri — ia masuk dari
// depan, meluncur ke lajur player, dan membuka pintu belakangnya sebelum barel
// pertama keluar. Menjelaskan tiga isyarat yang sudah terlihat itu meremehkan
// pemainnya.
function spawnHauler(opts) {
    const t = spawnBarrelDropper(barrelRig, barrelCtx(0), opts);
    if (!t) return null;
    haulersSpawned++;
    return t;
}

function finishOpening(skipped = false) {
    asciiClose(LEAVE_SEC);
    if (skipped) resetDialogue();
    cleanupCine(CFG.campaign.stage8.fadeSec); phase = 'highway';
    showStageMsg('SURVIVE THE CISUMDAWU PURSUIT', 5000);
}
function startOpening() {
    releaseInputs(); clearMoveTarget(); keys.w = keys.a = keys.s = keys.d = false;
    // Scene dimasukkan ketika transisi shop masih pause. Jangan pasang overlay
    // hitam di enter(): updateMode belum berjalan untuk memudarkannya dan layar
    // akan tampak freeze sampai pointer-lock dilanjutkan oleh player.
    setCinematicActive(true); setCineBars(true); setCineFade(0, 0);
    cine = { kind: 'opening', t: 0, fadeIn: true,
        dialogueStarted: false, fading: false, fadeT: 0 };
    cineCam.set(-135, 88, 92); setCineFocus(currentX + 12, currentZ, true);
    asciiScript('toll', CFG.campaign.stage8.openingDialogueDelaySec);
    showCutsceneSkip(() => finishOpening(true));
}

function startGunshipIntro() {
    if (phase === 'gunshipIntro' || phase === 'gunshipBattle') return;
    // Duel udara adalah babak sendiri: truk barel yang masih hidup dan barel
    // yang masih menggelinding dibersihkan supaya tak ada rintangan darat yang
    // menggantung selama cutscene bos.
    clearBarrelDroppers(barrelRig);
    hideBossHud();
    phase = 'gunshipIntro'; releaseInputs(); clearMoveTarget();
    setCinematicActive(true); setCineBars(true); setCineFade(1, 0);
    resetCombatGunship(gunship, { active: true, x: currentX + 150, y: 55, z: 0, holdSec: 1 });
    startRotorLoop();
    cine = { kind: 'gunship', t: 0, fadeIn: false,
        dialogueStarted: false, fading: false, fadeT: 0 };
    cineCam.set(-90, 92, 118); setCineFocus(currentX + 100, 0, true);
    showCutsceneSkip(() => finishGunshipIntro(true));
}
function finishGunshipIntro(skipped = false) {
    if (skipped) resetDialogue();
    cleanupCine(CFG.campaign.stage8.fadeSec); phase = 'gunshipBattle';
    startBossMusic(); showStageMsg('DESTROY THE N.U.S.A. COMBAT GUNSHIP', 4500);
    syncGunshipBossHud();
}

function startArrival() {
    if (phase === 'arrival' || complete) return;
    phase = 'arrival'; releaseInputs(); clearMoveTarget();
    // Truk barel MENETAP tak pernah berlalu sendiri (2026-08-19), jadi sisa yang
    // masih hidup saat bos jatuh harus dibersihkan di sini — persis seperti
    // intro gunship membersihkannya — supaya tak ada truk musuh yang ikut
    // terbawa ke dalam cutscene kedatangan Kertajati.
    clearBarrelDroppers(barrelRig);
    setCinematicActive(true); setCineBars(true); setCineFade(1, CFG.campaign.stage8.fadeSec);
    cine = { kind: 'arrival', stage: 'fadeOut', t: 0, stageT: 0, swapped: false };
    cineCam.set(-120, 86, 88); showCutsceneSkip(finishStage);
}
function swapToAirport() {
    if (cine?.swapped) return;
    cine.swapped = true; roadRoot.visible = false; airportRoot.visible = true;
    // Bandara punya koordinatnya sendiri: jendela maju/mundur ditinggalkan di
    // jalan raya, jadi posisi memanjangnya di-seed ulang ke sini.
    currentX = AIRPORT_X - 210; advanceVel = 0;
    // Bangkai pengawal bos (2026-08-19) bisa masih tergeletak di aspal ketika
    // cutscene kedatangan mulai; `updatePickups` berhenti selama cine, jadi ia
    // didaur ulang di sini — selagi layar HITAM, bukan saat masih terlihat.
    for (const p of pickupPool) resetEnemyPickupVisual(p);
    currentZ = 0; laneIndex = nearestLane(0); steerVel = 0;
    camera.position.set(AIRPORT_X - 210, CFG.player.eyeHeight, 0);
    tacticalVehicle.group.position.set(camera.position.x + 0.62 * tacticalVehicle.scaleX, 0, 0);
    setAvatarVehiclePose(true, tacticalVehicle.gunnerPoseHeight);
    setCineFocus(camera.position.x + 120, 0, true);
    setCineFade(0, CFG.campaign.stage8.fadeSec);
    queueDialogue('arrivalSystem'); queueDialogue('arrivalCommand'); queueDialogue('arrivalGibran');
}

function cleanupCine(revealSec = 0) {
    cine = null; hideCutsceneSkip(); setCineFocus(null); setCineBars(false);
    setCineFade(0, revealSec); setCinematicActive(false); setAvatarRadioPose(false);
}
function finishStage() {
    if (complete) return;
    complete = true; phase = 'complete'; resetDialogue();
    hideBossHud();
    roadRoot.visible = false; airportRoot.visible = true;
    stopVehicleLoop(); stopRotorLoop(); stopMusic();
    resetCombatGunship(gunship, { active: false });
    cleanupCine(0); setAvatarVehiclePose(false); setAvatarCarried(false);
    if (avatarGroup) avatarGroup.visible = true;
    camera.position.set(AIRPORT_X + 105, CFG.player.eyeHeight, 14);
    beginStageTransition(stage9Scene);
}

function updateCine(dt) {
    if (!cine) return;
    cine.t += dt; if (cine.stageT != null) cine.stageT += dt;
    const C = CFG.campaign.stage8;
    if (cine.kind !== 'arrival' && !cine.fadeIn) {
        cine.fadeIn = true; setCineFade(0, C.fadeSec);
    }
    if (cine.kind === 'opening') {
        updateRoad(dt * 0.55); syncVehicle(dt);
        const k = Math.min(1, cine.t / Math.max(1, C.openingMinSec));
        cineCam.x = -135 + k * 35; cineCam.y = 88 + k * 18; cineCam.z = 92 - k * 18;
        setCineFocus(currentX + 10 + k * 22, currentZ, true);
        if (!cine.dialogueStarted && cine.t >= C.openingDialogueDelaySec) {
            cine.dialogueStarted = true;
            queueDialogue('openingSystem'); queueDialogue('openingGibran'); queueDialogue('openingCommand');
        }
        asciiFollow(dialogueCurrent);
        if (!cine.fading && cine.t >= C.openingMinSec && !dialogueCurrent && !dialogueQueue.length) {
            if (asciiOn()) { finishOpening(false); return; }
            cine.fading = true; cine.fadeT = 0; setCineFade(1, C.fadeSec);
        }
        if (cine.fading && (cine.fadeT += dt) >= C.fadeSec) finishOpening(false);
    } else if (cine.kind === 'gunship') {
        updateRoad(dt); syncVehicle(dt);
        gunship.parts.group.position.x = currentX + 188 - Math.min(1, cine.t / 5) * 52;
        gunship.parts.group.position.y = 58 - Math.min(1, cine.t / 5) * 16;
        gunship.parts.rotor.rotation.y += dt * 28; gunship.parts.tailRotor.rotation.z += dt * 34;
        setCineFocus(gunship.parts.group.position.x, gunship.parts.group.position.z, true);
        if (!cine.dialogueStarted && cine.t >= 0.5) {
            cine.dialogueStarted = true; queueDialogue('gunshipCommand'); queueDialogue('gunshipGibran');
        }
        if (!cine.fading && cine.t >= C.gunshipIntroMinSec && !dialogueCurrent && !dialogueQueue.length) {
            cine.fading = true; cine.fadeT = 0; setCineFade(1, C.fadeSec);
        }
        if (cine.fading && (cine.fadeT += dt) >= C.fadeSec) finishGunshipIntro(false);
    } else if (cine.kind === 'arrival') {
        if (cine.stage === 'fadeOut') {
            updateRoad(dt); syncVehicle(dt);
            if (cine.stageT >= C.fadeSec) {
                cine.stage = 'airport'; cine.stageT = 0; swapToAirport();
            }
        } else {
            const k = Math.min(1, cine.stageT / Math.max(6, C.arrivalMinSec));
            camera.position.x = AIRPORT_X - 210 + k * 315; camera.position.z = 0;
            tacticalVehicle.group.position.set(camera.position.x + 0.62 * tacticalVehicle.scaleX, 0, 0);
            updateTacticalVehicleVisual(tacticalVehicle, dt, {
                doorOpen: 0, hatchOpen: 1 - Math.min(1, k * 2), engineOn: k < 0.94,
                speed: roadSpeed() * (1 - k),
            });
            if (k > 0.58 && avatarGroup) avatarGroup.visible = false;
            setCineFocus(camera.position.x + 75, 0, true);
            cineCam.x = -120 - k * 24; cineCam.y = 86 + k * 28; cineCam.z = 88 + k * 16;
            if (cine.stageT >= C.arrivalMinSec && !dialogueCurrent && !dialogueQueue.length)
                finishStage();
        }
    }
}

function updateJourney(dt) {
    if (phase === 'highway') phase = 'groundPursuit';
    if (!['groundPursuit', 'bossApproach'].includes(phase)) return;
    updateRoad(dt); updatePickups(dt);
    if (phase === 'groundPursuit') {
        updateGroundSpawner(dt);
        if (pickupsDestroyed >= CFG.campaign.stage8.groundPickupTarget) {
            phase = 'bossApproach'; bossApproachT = 0;
            showStageMsg('ALL PURSUIT VEHICLES DESTROYED — AIR CONTACT INBOUND', 4400);
        }
    } else {
        bossApproachT += dt;
        if (bossApproachT >= CFG.campaign.stage8.bossApproachDelaySec
            && activePursuerCount() === 0) startGunshipIntro();
    }
}

// PENGAWAL BOS: SATU PASANG TRUK BAREL + CARRIER ROBOT (2026-08-19, permintaan
// user "ketika HP gunship kurang dari 50% maka akan muncul 1 mobil barel dan 1
// mobil robot. dan jika mobil barel DAN mobil robot itu hancur, maka 3 detik
// kemudian akan spawn lagi"). Empat aturan.
//
// (1) Gerbangnya dibaca dari HP BOS, bukan dari waktu, jadi tekanan darat ini
//     selalu tiba tepat saat duelnya berbalik.
// (2) Pasangannya DILACAK LEWAT REFERENSI, bukan lewat timer berulang: selama
//     salah satu dari keduanya masih hidup tak ada jadwal yang berjalan sama
//     sekali. Inilah bedanya dengan versi interval sebelumnya — player yang
//     menembak cepat DIBERI jeda, player yang mengabaikannya tidak pernah
//     ditumpuki truk baru.
// (3) Jeda respawn baru mulai berdetak ketika KEDUANYA hancur, jadi menyisakan
//     satu kendaraan berarti menahan gelombang berikutnya.
// (4) Truk baremnya `endless`: ia tak pernah berlalu, jadi player benar-benar
//     harus membagi tembakan antara bos di udara dan dua kendaraan di aspal.
function bossEscortLive() {
    const t = bossHauler, p = bossCarrier;
    return (!!t && t.active && !t.wreck) || (!!p && p.active && !p.wreck);
}
function spawnBossEscort() {
    const C = CFG.campaign.stage8.bossEscort || {};
    bossHauler = spawnHauler({ endless: true, maxActive: BOSS_ESCORT_TRUCKS });
    const load = C.load && C.load.length === 3 ? C.load : ['B', 'B', 'A'];
    bossCarrier = spawnPickup(load, pickupsSpawned);
    bossEscortWaves++;
    return !!(bossHauler || bossCarrier);
}
function updateBossEscort(dt) {
    const C = CFG.campaign.stage8.bossEscort || {};
    if (phase !== 'gunshipBattle' || !gunship || gunship.dead) return;
    if (gunship.hp > gunship.maxHp * (C.hpFrac ?? 0.5)) return;
    // Selama pasangannya masih ada yang hidup, tak ada hitungan mundur apa pun.
    if (bossEscortLive()) { bossEscortT = -1; return; }
    if (bossEscortT < 0)
        bossEscortT = bossEscortWaves === 0
            ? (C.firstDelaySec ?? 4) : (C.respawnDelaySec ?? 3);
    bossEscortT -= dt;
    if (bossEscortT > 0) return;
    bossEscortT = -1;
    spawnBossEscort();
}
// PENGAWAL IKUT MELEDAK SAAT BOS JATUH (2026-08-19, permintaan user "jika
// gunship dikalahkan dan masih ada mobil itu, maka mobil itu akan langsung
// meledak juga"). Keduanya dihabisi lewat jalur kematian NORMAL-nya —
// `damageBarrelDropper` dan `destroyPickup` — jadi ledakan, bangkai, gib dan
// loot-nya identik dengan kendaraan yang ditembak player; tak ada jalur
// penghapusan diam-diam. Penumpang yang masih hidup mati bersama kendaraannya
// dengan sebab `explosion`, jadi rangkanya benar-benar hancur.
function detonateBossEscort() {
    if (barrelRig) for (const t of barrelRig.trucks)
        if (t.active && !t.wreck) damageBarrelDropper(barrelRig, t, t.hp, onHaulerKilled);
    for (const p of pickupPool) if (p.active && !p.wreck) {
        for (let i = robots.length - 1; i >= 0; i--)
            if (robots[i].pickup === p) killRobot(i, { cause: 'explosion' });
        destroyPickup(p);
    }
    bossHauler = null; bossCarrier = null; bossEscortT = -1;
}

function updateBoss(dt) {
    if (phase !== 'gunshipBattle' && phase !== 'gunshipDeath') return;
    updateRoad(dt); updatePickups(dt); updateBossEscort(dt);
    updateCombatGunship(gunship, dt, {
        playerLane: laneIndex, laneZ: laneWorldZ, roadX: currentX,
        // Kecepatan lateral + pemeta lajur: dipakai meriam untuk MEMIMPIN
        // gerakan player alih-alih mengunci lajur saat telegraph dimulai.
        playerVZ: steerVel, laneOf: nearestLane,
        bossX: currentX + 130, bossZ: 0, allowAttack: phase === 'gunshipBattle',
    });
    if (phase === 'gunshipBattle' && gunship.dead) {
        phase = 'gunshipDeath'; stopMusic(); stopRotorLoop(); deathDelayT = -1;
        hideBossHud();
        // Kendaraan pengawal yang masih hidup ikut meledak SEKETIKA di frame
        // yang sama — bukan dibersihkan diam-diam nanti saat cutscene.
        detonateBossEscort();
    }
    if (phase === 'gunshipDeath' && gunship.deathDone) {
        if (deathDelayT < 0) {
            deathDelayT = 0; queueDialogue('bossDown');
            showStageMsg('COMBAT GUNSHIP DESTROYED — KERTAJATI AHEAD', 4200);
        }
        deathDelayT += dt;
        if (deathDelayT >= CFG.campaign.stage8.gunshipDeathDelaySec
            && !dialogueCurrent && !dialogueQueue.length) startArrival();
    }
    syncGunshipBossHud();
}

function syncGunshipBossHud() {
    if (phase !== 'gunshipBattle' || !gunship || !gunship.active || gunship.dead) {
        hideBossHud();
        return;
    }
    const B = CFG.campaign.bosses.gunship;
    const attackState = gunship.attackState || 'cooldown';
    const state = gunship.hp <= gunship.maxHp * (B.enrageHpFrac ?? 0.5) ? 'ENRAGED'
        : attackState === 'telegraph' ? 'TARGETING'
            : attackState === 'mg' ? 'MACHINE GUN'
                : attackState === 'cannon' ? 'CANNON'
                    : attackState === 'missile' ? 'MISSILE LOCK'
                        : 'ENGAGED';
    setBossHud({
        name: 'N.U.S.A. COMBAT GUNSHIP',
        hp: gunship.hp,
        maxHp: gunship.maxHp,
        state,
    });
}

// KENDARAAN IKUT MATI BERSAMA PENGEMUDINYA (2026-08-18, permintaan user "buat
// agar saat player mati, mobil GRD LTV-45 meledak dan hancur berkeping-keping").
// Dipanggil satu kali dari `startPlayerDeath` lewat hook `onPlayerDeath`, karena
// `updateMode` scene TIDAK dijalankan selama sekuens kematian. Karena itu
// gerakannya dititipkan pada dua sistem yang tetap ditick saat sekarat: gib
// balistik (`spawnGibs`) dan ledakan (`explodeAt`) — sementara bangkai
// kendaraannya sendiri adalah pose sekali-jadi dari `wreckTacticalVehicle`.
// Nol mesh/material/PointLight baru, jadi mati pun tak bisa memicu recompile.
function wreckPlayerVehicle(dirx = -1, dirz = 0) {
    if (!tacticalVehicle || tacticalVehicle.wrecked) return;
    const x = tacticalVehicle.group.position.x || currentX;
    const z = tacticalVehicle.group.position.z || currentZ;
    stopVehicleLoop();
    // Satu bola api besar di kabin, satu lagi rendah di kolong: sekali ledak di
    // satu titik terbaca datar dari kamera oblik Stage 8.
    explodeAt(new THREE.Vector3(x, 12, z), 0.1, 0, sfxTankExplode);
    explodeAt(new THREE.Vector3(x - 6, 4, z), 0.1, 0, sfxTankExplode);
    spawnGroundPuff(x, z, 0x6b5a44, 10, 2.2);
    // Kepingan: pelat bodi ke arah dorongan yang membunuh player, sisanya
    // menyebar 360 derajat. Genangannya HITAM — hanya robot yang bercairan hijau.
    spawnGibs(x, 14, z, 16, dirx, dirz, 2.6, PAL.gunmetal, 0.4, LTV_OIL);
    spawnGibs(x, 9, z, 12, -dirx, -dirz, 2.0, PAL.steel, 0.4, LTV_OIL);
    spawnGibs(x, 6, z, 8, 0, 1, 1.5, PAL.rubber, 0.4, LTV_OIL);
    addCamShake(26);
    wreckTacticalVehicle(tacticalVehicle);
}

function resetStage() {
    phase = 'opening'; complete = false; stageElapsed = 0;
    groundSpawnT = CFG.campaign.stage8.groundStartDelaySec; bossApproachT = 0;
    pickupsSpawned = 0; pickupsDestroyed = 0;
    firstPickupShown = false; deathDelayT = 0;
    laneIndex = 1; steerVel = 0;
    currentX = PLAYER_X; advanceVel = 0;
    advanceBoundsFov = NaN; advanceBoundsAspect = NaN;
    currentZ = laneWorldZ(1); roadWraps = 0; dustCursor = 0;
    resetDialogue(); stopVehicleLoop(); stopRotorLoop(); stopMusic();
    hideBossHud();
    if (cine) cleanupCine(0);
    roadRoot.visible = true; airportRoot.visible = false;
    for (let i = 0; i < roadModules.length; i++)
        roadModules[i].position.x = OX + (i - (ROAD_MODULES - 1) / 2) * MODULE_LEN;
    resetStage8Scenery(scenery); resetBarrelDroppers(barrelRig);
    haulersSpawned = 0;
    bossEscortT = -1; bossEscortWaves = 0; bossHauler = null; bossCarrier = null;
    for (const p of pickupPool) resetEnemyPickupVisual(p);
    for (const d of dustPool) d.visible = false;
    resetCombatGunship(gunship, { active: false });
    resetTacticalVehicleVisual(tacticalVehicle); tacticalVehicle.group.visible = true;
    if (avatarGroup) avatarGroup.visible = true;
    setAvatarVehiclePose(true, tacticalVehicle.gunnerPoseHeight); setAvatarRadioPose(false);
    // PIVOTNYA DIBAWA KENDARAAN, BUKAN BERJALAN (pola yang sama dengan gerbong
    // Stage 5): gait avatar diturunkan dari perpindahan pivot, dan sejak kemudi
    // bebas ada, pivot itu bergeser menyamping tiap kali menyetir — tanpa ini
    // Major Gibran terlihat BERJALAN ke samping setiap kali membanting setir.
    setAvatarCarried(true); setAvatarVehicleLean(0);
    // Batas hempasan = bukaan hatch tempat ia berdiri, diambil dari rig
    // kendaraannya sendiri (2026-08-19, permintaan user "agar major gibran masih
    // tetap berada di area lubang di atas mobil") — bukan angka yang dikarang di
    // sini, jadi mengubah bentuk hatch ikut mengubah batasnya.
    setAvatarVehicleLeanCage(tacticalVehicle.hatchHalfZ);
    setCineBars(false); setCineFade(0, 0); syncVehicle(0);
}

function startVehicleLoop() {
    if (vehicleLoop) return;
    vehicleLoop = playLoopSFX(sfxTankMove, 0.18);
    try { vehicleLoop.playbackRate = 1.65; } catch (e) { }
}
function stopVehicleLoop() { if (vehicleLoop) { stopLoopSFX(vehicleLoop); vehicleLoop = null; } }
function startRotorLoop() {
    if (rotorLoop) return; rotorLoop = playLoopSFX(sfxHeli, 0.42);
    try { rotorLoop.playbackRate = 1.18; } catch (e) { }
}
function stopRotorLoop() { if (rotorLoop) { stopLoopSFX(rotorLoop); rotorLoop = null; } }

export function stage8Walk(x, z, radius = 0) {
    return x >= advanceMinX() + radius && x <= advanceMaxX() - radius
        && z >= laneWorldZ(0) - 12 + radius && z <= laneWorldZ(6) + 12 - radius;
}

export const stage8DialogueDebug = () => ({
    key: dialogueCurrent?.key || null, speaker: dialogueCurrent?.speaker || '',
    text: dialogueCurrent?.text || '', chars: dialogueChars,
    shown: dialogueCurrent ? dialogueCurrent.text.slice(0, dialogueChars) : '',
    typing: !!dialogueCurrent && dialogueChars < dialogueCurrent.text.length,
    queued: dialogueQueue.map(x => x.key), seen: [...dialogueSeen],
});
export const stage8ConvoyDebug = () => ({
    spawned: pickupsSpawned, destroyed: pickupsDestroyed,
    target: CFG.campaign.stage8.groundPickupTarget,
    remaining: Math.max(0, CFG.campaign.stage8.groundPickupTarget - pickupsDestroyed),
    spawnTimer: groundSpawnT, activePickups: activePickupCount(),
    activeRiders: activePursuerCount(), maxActive: CFG.campaign.stage8.maxActivePickups,
    pickups: pickupPool.map(enemyPickupDebug),
});
export const stage8RoadDebug = () => ({
    speed: roadSpeed(), wraps: roadWraps,
    roadSpan: ROAD_SPAN, pickupEntryInset: CFG.campaign.stage8.pickupEntryInset,
    moduleCount: roadModules.length, modulePositions: roadModules.map(g => g.position.x),
    roadVisible: !!roadRoot?.visible, airportVisible: !!airportRoot?.visible,
    laneIndex, currentZ, steerVel, onMedian: onMedianBand(currentZ),
    steerMaxV: CFG.campaign.stage8.laneWidth
        / Math.max(0.05, CFG.campaign.stage8.laneChangeSec),
    // MAJU/MUNDUR (2026-08-20). `centerX` sengaja ikut dilaporkan supaya smoke
    // menguji simpangan terhadap PUSAT arena, bukan terhadap angka mutlak.
    currentX, advanceVel, centerX: PLAYER_X,
    advanceMinOffset: advanceMinX() - PLAYER_X,
    advanceMaxOffset: advanceMaxX() - PLAYER_X,
    advanceScreenInset: CFG.campaign.stage8.advanceScreenInset ?? 42,
    viewMinX: advanceViewMinX, viewMaxX: advanceViewMaxX,
    advanceMaxV: advancePeakSpeed(),
    groundSpeed: groundSpeed(),
    vehicleYaw: tacticalVehicle ? tacticalVehicle.group.rotation.y : 0,
});
// Konteks yang dipakai SEMUA pengejar darat (truk barel, dan lewat pola yang
// sama carrier + gunship). Diekspor supaya smoke bisa menguji bahwa ia ikut
// posisi HIDUP player sesudah `PLAYER_X` turun pangkat jadi pusat arena.
export const stage8HaulerCtxDbg = () => barrelCtx(0);
export const stage8SceneryStateDebug = () => ({
    ...stage8SceneryDebug(scenery), targetAct: sceneryTargetAct(),
    riceAfterFraction: CFG.campaign.stage8.scenery?.riceAfterFraction ?? 0.65,
    aheadThreshold: S8_SCENERY_AHEAD, rows: S8_SCENERY_ROWS,
});
export const stage8SceneryActDebug = () => ({
    ...stage8SceneryActs(scenery), targetAct: sceneryTargetAct(),
});
export const stage8HaulerDebug = () => ({
    ...barrelDropperDebug(barrelRig), spawned: haulersSpawned,
    dimensionsMeters: { ...BARREL_DROPPER_DIMENSIONS },
});
// Kait debug pengangkut barel: pola yang sama dengan `stage8DamageGunshipForDebug`
// — smoke menguji KONTRAK-nya tanpa harus merakit peluru palsu.
export const stage8SpawnHaulerDbg = opts => !!spawnHauler(opts);
export const stage8BossEscortDbg = () => {
    const C = CFG.campaign.stage8.bossEscort || {};
    const truck = bossHauler, car = bossCarrier;
    return {
        timer: bossEscortT, waves: bossEscortWaves,
        hpFrac: C.hpFrac ?? 0.5, respawnDelaySec: C.respawnDelaySec ?? 3,
        firstDelaySec: C.firstDelaySec ?? 4,
        trucks: BOSS_ESCORT_TRUCKS, carriers: BOSS_ESCORT_CARRIERS,
        truckLive: !!truck && truck.active && !truck.wreck,
        carrierLive: !!car && car.active && !car.wreck,
        truckWreck: !!truck && truck.wreck, carrierWreck: !!car && car.wreck,
        pairLive: bossEscortLive(),
        armed: !!gunship && !gunship.dead && phase === 'gunshipBattle'
            && gunship.hp <= gunship.maxHp * (C.hpFrac ?? 0.5),
    };
};
export const stage8DetonateEscortDbg = () => detonateBossEscort();
export const stage8ClearHaulersDbg = () => clearBarrelDroppers(barrelRig);
export const stage8DamageHaulerDbg = dmg => {
    const t = barrelRig?.trucks.find(v => v.active && !v.wreck);
    return t ? damageBarrelDropper(barrelRig, t, dmg, onHaulerKilled) : false;
};
// Smoke seam: position one live carrier on the player vehicle, then use the
// normal update path that detects and resolves the body collision.
export const stage8RamPickupDbg = () => {
    const p = pickupPool.find(v => v.active && !v.wreck);
    if (!p || !tacticalVehicle) return false;
    p.group.position.set(currentX + 0.62 * tacticalVehicle.scaleX, 0, currentZ);
    p.group.rotation.y = playerVehicleYaw();
    updatePickups(0);
    return p.wreck;
};
export const stage8SceneryPoolDbg = () => scenery;
export const stage8SceneryMatsDbg = () => stage8SceneryMaterials();
export const stage8WorldDebug = () => ({
    built, origin: { x: OX, z: OZ }, airport: { ...S8_AIRPORT },
    lanePositions: LANE_MULTIPLIERS.map((_, i) => laneWorldZ(i)),
    gameplayCamera: { x: driveCam.x, y: driveCam.y, z: driveCam.z,
        distance: Math.hypot(driveCam.x, driveCam.y, driveCam.z),
        pullback: DRIVE_CAM_PULLBACK },
    pools: { road: roadModules.length, pickups: pickupPool.length, dust: dustPool.length,
        missiles: gunship?.missiles?.length || 0, shells: gunship?.shells?.length || 0 },
    scenery: stage8SceneryDebug(scenery),
    haulers: { trucks: barrelRig?.trucks.length || 0, barrels: barrelRig?.barrels.length || 0 },
    lights: stageLights.length, staticBatches: staticBatch.length,
    sceneRoots: { world: !!worldRoot, road: !!roadRoot, airport: !!airportRoot },
});
export const stage8Debug = () => ({
    phase, objective: stage8Scene.hudStatus(), complete, stageElapsed,
    groundSpawnT, bossApproachT,
    laneIndex, currentZ, cinematic: !!cine,
    convoy: stage8ConvoyDebug(), gunship: combatGunshipDebug(gunship),
    haulersActive: activeBarrelDroppers(barrelRig),
    barrelsOut: activeDroppedBarrels(barrelRig),
    vehicle: tacticalVehicleDebug(tacticalVehicle), avatar: avatarVehicleDebug(),
    deathDelayT,
});
export const stage8EnemyPickupDebug = (index = 0) => enemyPickupDebug(pickupPool[index]);
export const stage8GunshipDebug = () => combatGunshipDebug(gunship);
export const stage8DamageGunshipForDebug = dmg => damageCombatGunship(gunship, dmg);
export const stage8StaticBatchDbg = () => staticBatch;
export const stage8RestoreVehicleDbg = () => resetTacticalVehicleVisual(tacticalVehicle);

export const stage8Scene = {
    id: 'campaign-8', lightsKey: 'campaign-8',
    tutorialProfile: 'stage8',
    enter() {
        saveCampaignStage(8); ensureWorld();
        for (let i = robots.length - 1; i >= 0; i--) {
            disposeRobot(robots[i]); scene.remove(robots[i].mesh); robots.splice(i, 1);
        }
        resetStage(); applyLightPreset(scene, 'night'); enterCityEnv();
        camera.position.set(currentX, CFG.player.eyeHeight, currentZ);
        camera.quaternion.set(0, -0.7071, 0, 0.7071);
        player.vy = 0; player.onGround = true; startVehicleLoop(); startOpening(); updateUI();
    },
    exit() {
        resetDialogue(); if (cine) cleanupCine(0);
        hideBossHud();
        stopVehicleLoop(); stopRotorLoop(); stopMusic();
        setAvatarVehiclePose(false); setAvatarRadioPose(false);
        setAvatarCarried(false); setAvatarVehicleLean(0); setAvatarVehicleLeanCage(0);
        if (avatarGroup) avatarGroup.visible = true;
        for (const p of pickupPool) resetEnemyPickupVisual(p);
        clearBarrelDroppers(barrelRig);
        resetCombatGunship(gunship, { active: false });
    },
    restartScene: () => stage1Scene,
    cheatSkipToStage: n => campaignJumpToStage(n),
    awardKill(z) {
        const value = CFG.drops.loot?.[z.kind] ?? CFG.drops.loot.C;
        // X dipindah ke samping kendaraan agar loot tetap dapat diambil dalam
        // arena koordinat-stabil; Z mempertahankan lajur pickup yang dibunuh.
        spawnLoot(currentX, z.mesh.position.z, value, 1);
    },

    updateMode(dt) {
        stageElapsed += dt; updateDialogue(dt); updateCine(dt); updateDust(dt);
        updateHaulers(dt);
        if (cine || complete) { syncSceneryAct(); updateUI(); return; }
        updateJourney(dt); updateBoss(dt); syncVehicle(dt); syncSceneryAct(); updateUI();
    },
    updatePlayerControl(dt) { updateLaneControl(dt); return true; },
    cameraAnchor() {
        if (cine || phase === 'arrival' || phase === 'complete') return null;
        return { x: PLAYER_X, y: CFG.player.eyeHeight, z: S8_START.z };
    },
    onPlayerDeath(dirx, dirz) { wreckPlayerVehicle(dirx, dirz); },
    allowsPlayerAction(action) { return !['moveTarget', 'dodge', 'melee'].includes(action); },

    playerCollide(pos) {
        // Bukan lagi dipaku ke satu titik: sumbu X sekarang DIJEPIT ke jendela
        // maju/mundur, persis seperti Z dijepit ke lebar carriageway.
        const free = phase === 'arrival' || phase === 'complete';
        pos.x = free ? pos.x : clamp(currentX, advanceMinX(), advanceMaxX());
        pos.z = free ? pos.z : currentZ;
    },
    groundHeight: () => 0,
    bulletBlocked: () => false,
    blastBlocked: () => false,
    grenadeCollide() { },
    robotAI(z) {
        if (z.stage !== 8 || !z.mounted || !z.pickup || z.pickup.wreck) return { skip: true };
        enemyPickupPassengerWorld(z.pickup, z.mountSlot, mountPos);
        z.mesh.position.copy(mountPos); z.groundY = mountPos.y;
        z.state = 'mounted'; z.moving = false; z.aiming = true; z.losOK = true;
        const dx = camera.position.x - z.mesh.position.x, dz = camera.position.z - z.mesh.position.z;
        z.mesh.rotation.y = Math.atan2(dx, dz);
        return { chaseDist: Math.hypot(dx, dz) };
    },
    clampRobot(z) {
        if (z.mounted && z.pickup) {
            enemyPickupPassengerWorld(z.pickup, z.mountSlot, mountPos); z.mesh.position.copy(mountPos);
        }
    },
    clampDropPos(x, z) {
        return [clamp(x, currentX - 20, currentX + 24),
            clamp(z, laneWorldZ(0), laneWorldZ(6))];
    },
    hudStatus() {
        if (phase === 'opening') return 'Survive the ambush';
        if (phase === 'groundPursuit' || phase === 'highway')
            return 'Destroy the pursuit vehicles';
        if (phase === 'bossApproach')
            return 'Prepare for incoming air contact';
        if (phase === 'gunshipIntro') return 'Track the airborne contact';
        if (phase === 'gunshipBattle') return 'Destroy the combat gunship';
        if (phase === 'gunshipDeath') return 'Confirm the gunship kill';
        if (phase === 'arrival') return 'Approach the airport';
        return 'Complete the route';
    },
    radarLandmarks(plot) {
        if (phase === 'gunshipBattle' || phase === 'gunshipDeath') {
            const p = gunship.parts.group.position;
            plot(p.x - camera.position.x, p.z - camera.position.z, '#ff4a3c', 6, true); return;
        }
        for (const p of pickupPool) if (p.active && !p.wreck)
            plot(p.group.position.x - camera.position.x, p.group.position.z - camera.position.z,
                '#ffb03b', 4, true);
        // Pengangkut barel dan barel yang menggelinding dipetakan MERAH: ancaman
        // posisi, bukan tembakan — player harus membacanya sebelum ia tiba.
        const bd = barrelDropperDebug(barrelRig);
        if (bd) {
            for (const t of bd.trucks) if (t.active && !t.wreck)
                plot(t.x - camera.position.x, t.z - camera.position.z, '#ff4a3c', 5, true);
            for (const b of bd.dropped)
                plot(b.x - camera.position.x, b.z - camera.position.z, '#ff4a3c', 3, true);
        }
    },
    get camOffset() { return cine ? cineCam : driveCam; },
};
