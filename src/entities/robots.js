// Robot manusia prosedural: pabrik mesh (varian profesi), animasi rig, daur
// hidup (kill/dispose), dan loop update bersama. Logika GERAK per mode
// (kejar+vault survival / idle+aktivasi campaign) milik scene aktif lewat
// hook scene.robotAI(z, dt, step) — modul ini menangani bagian yang sama di
// semua scene: cakaran, animasi rig, dan hit test peluru.

import { ankleAt, footAt, makeGait, setStride, solveLeg } from '../utils/gait.js';
import { CFG, CAMP_M } from '../core/config.js';
import { recordAchievementRobotKill, recordAchievementHit } from '../core/achievements.js';
import { player, robots, bullets, enemyBullets, addScore, stats, _dir, godMode, dodgeInvuln, GEO, MAT, makeEnemyBulletMesh } from '../core/state.js';
import { scene, camera, addCamShake } from '../core/renderer.js';
import { activeScene } from '../core/sceneManager.js';
import { rand, clamp, segPointDist2 } from '../utils/math.js';
import {
    playSFX, sfxRobotBite, sfxRobotWindup, sfxRobotAlert, sfxRobotDeath, sfxRobotShatter, sfxRobotSliced,
    sfxHit, sfxArmorHit, sfxArmorBreak, sfxHitMetal, sfxZap,
    sfxRobotShot, sfxRobotShotHeavy, sfxTurretShot, startBattleMusic,
} from '../utils/sfx.js';
import { crosshair, flashDamage, showHitDir, showPickup } from '../core/dom.js';
import { updateUI } from '../core/hud.js';
import { spawnBloodBurst, explodeAt, spawnGroundPuff, spawnMuzzleFlash } from './effects.js';
import { spawnCorpse, bisectCorpse, gibRobot, spawnGibs, spawnBloodDecal } from './gore.js';
import { spawnDrop } from './drops.js';
import { startPlayerDeath, isPlayerDying } from '../core/game.js';
import { addHitStop } from '../core/timeScale.js';   // HIT-STOP saat cakar mendarat
import { PAL, skin } from '../world/palette.js';           // token warna "GIBS 2045" (rangka mesin)
import { batchRig, releaseRigs, exposeRig } from '../utils/rigBatch.js';
import { taper, chamfer, box, tube } from '../utils/shapes.js';

// Ceritanya: tentara mesin pemberontak yang menyerbu Jakarta. Dibangun
// prosedural dari primitif murah (silinder + elipsoid + kotak, tanpa file
// model). Tampilan per KELAS (2026-07-12): pelat armor berwarna kelas —
// C perunggu (melee), B perak (penembak), A emas (penembak berat), boss gelap —
// plus visor & inti daya EMISIF senada supaya kelas terbaca sekilas dari atas.
// DIGELAPKAN 2026-08-11 (permintaan user: warna lama "terlalu cerah, seperti
// badut") — pelat armor = area TERBESAR yang terlihat dari kamera top-down
// (pelat dada, tutup kepala, dua paha, dua bantalan bahu), jadi di sinilah
// kesan "badut" itu lahir dan di sinilah potongannya.
//
// LOGAM BERTINGKAT 2026-08-11 (permintaan user, menggantikan hijau/kuning/merah):
// C perunggu -> B perak -> A emas. Ini kebetulan lebih baik daripada warna lama:
// urutannya SENDIRI sudah menyatakan ancaman (medali perunggu<perak<emas), jadi
// kelas terbaca tanpa perlu menghafal "merah = paling bahaya".
//
// Tiga hal yang jangan "dirapikan":
// 1. PERAK ITU TAK BER-HUE — identitasnya LEBIH TERANG, bukan warna. Karena itu
//    B (L 0,33) sengaja lebih terang dari perunggu (0,24) & emas (0,30), dan
//    itulah satu-satunya yang memisahkannya dari rangka PAL.gunmetal (L 0,25).
//    Menggelapkan B "biar senada" = kelas B kehilangan pelatnya sama sekali.
// 2. PERUNGGU vs EMAS sama-sama hangat, jadi jaraknya DILEBARKAN dengan sengaja
//    (hue 24 vs 47 + terang 0,24 vs 0,30). Menyeret keduanya saling mendekat
//    membuat C & A tertukar dari kejauhan.
// 3. INTI DAYA (glow) = versi VIVID logam yang sama, bukan warna lain: ia yang
//    memikul identitas kelas dari jauh begitu pelatnya gelap. Core B sengaja
//    putih-dingin nyaris tanpa saturasi — itu "perak" versi menyala.
// Semua tetap di bawah pagu gelap (L <= 0,35) dan dijaga assert ROBOT WARNA.
export const CLASS_LOOK = {
    C: { armor: 0x5d371d, glow: 0xca6421 },      // PERUNGGU gelap (grunt melee)
    B: { armor: 0x4d545b, glow: 0xa6bbc9 },      // PERAK gelap (penembak)
    A: { armor: 0x796620, glow: 0xe3b81c },      // EMAS gelap (penembak berat)
    boss: { armor: 0x3a2f42, glow: 0xcc253d },   // ungu-gelap + visor merah (raksasa melee)
};
// MATA/VISOR robot = MERAH untuk SEMUA kelas (permintaan user 2026-07-14) —
// tampak menyeramkan & seragam; identitas kelas tetap terbaca dari PELAT ARMOR
// + INTI DAYA (core) yang masih memakai warna kelas (CLASS_LOOK.glow).
const EYE_RED = 0xff2020;

export const CLAW_TIME = 0.4;   // durasi animasi sabetan (mekanik jeda cakar dari CFG)
export const RECOIL_T = 0.25;   // durasi hentakan tembakan robot A/B (visual; dipakai fireRobotBullet + rig)
// Pose diam senapan di tangan (dipakai saat build + dikembalikan usai juggle idle A)
const GUN_IDLE_Y = -3.9, GUN_IDLE_RX = Math.PI / 2;

// Sudut penyerang relatif LAYAR (0 = atas layar, + = searah jarum jam) —
// dipakai indikator arah serangan (showHitDir). Top-down 2026-07-11: kamera
// render ber-yaw tetap menghadap -z, jadi atas layar = -z dunia & kanan layar
// = +x dunia — sudutnya murni dari ofset dunia, TIDAK lagi dari yaw pivot
// (yaw pivot kini = arah bidik kursor, bukan arah pandang).
export function attackerAngle(ax, az) {
    const dx = ax - camera.position.x, dz = az - camera.position.z;
    return Math.atan2(dx, -dz);
}

// reachMul utk robot berskala: badan pejal (bodyBlockRadius x scl) MENDORONG
// player — tanpa ini kelas besar (A/boss) mendorong player keluar dari jangkauan
// cakarnya sendiri dan tak pernah bisa menyerang. Invarian dasar game
// (body 7.5 < stop 8.0 < claw 8.5) dipertahankan pada skala berapa pun:
// stop = player.radius + stopRange*reachMul harus >= body + 0.5.
// scl 1 menghasilkan tepat 1.0 (perilaku lama byte-identik).
export function reachForScale(scl, base = 1) {
    const need = (CFG.robot.bodyBlockRadius * scl + 0.5 - CFG.player.radius)
        / CFG.robot.stopRange;
    return Math.max(base, need);
}

// (tintRobot & applyClassTint DIHAPUS 2026-07-12 — warna kini DIBANGUN langsung
// per kelas di buildRobotMesh lewat CLASS_LOOK; boss juga lewat jalur yang sama.)

// Geometri bersama suku cadang MESIN (dipakai ulang antar instance; JANGAN
// di-dispose saat robot mati — hanya materialnya yang per-instance).
// Rig digabung jadi satu draw call oleh batchRig, jadi jumlah bagian bebas.
// Tinggi pivot tidak berubah: panggul 5.7, bahu 9.6, kepala 10.3.
const RG = {
    torso: taper(2.0, 1.45, 3.25, 1.95, 2.9),
    abdomen: tube(0.86, 0.95, 0.5, 8),
    rib: box(2.35, 0.2, 1.72),
    pec: taper(1.35, 0.5, 1.5, 0.34, 1.5, 0, -0.16),
    sternum: box(0.34, 1.7, 0.3),
    core: tube(0.42, 0.42, 0.3, 10),
    coreRim: tube(0.62, 0.7, 0.24, 10),
    collar: taper(2.3, 1.7, 1.3, 1.3, 0.6),
    pelvis: taper(1.5, 1.15, 2.2, 1.5, 0.95),
    loin: taper(0.55, 0.22, 1.05, 0.34, 1.3),
    hipPlate: taper(0.3, 0.95, 0.42, 1.25, 1.25),
    pack: chamfer(2.1, 2.5, 1.05, 0.28),
    vent: box(1.25, 0.14, 0.12),
    pipe: tube(0.2, 0.26, 1.9, 7),
    pipeTip: tube(0.15, 0.15, 0.14, 7),
    spine: box(0.5, 0.34, 0.4),
    neck: tube(0.42, 0.55, 0.9, 8),
    skull: chamfer(1.7, 1.45, 1.75, 0.38, 0.88),
    jaw: taper(0.85, 0.9, 1.35, 1.2, 0.62, 0, -0.1),
    brow: taper(1.8, 1.2, 1.35, 1.1, 0.5, 0, -0.35),
    crest: taper(0.3, 1.9, 0.16, 1.1, 0.55, 0, -0.35),
    visor: box(1.42, 0.3, 0.3),
    ear: tube(0.38, 0.38, 0.24, 8),
    antenna: tube(0.05, 0.07, 1.5, 5),
    antennaTip: box(0.2, 0.26, 0.2),
    pad: taper(1.65, 1.95, 1.05, 1.35, 0.95, -0.12, 0),
    padTrim: box(1.72, 0.18, 2.02),
    padSpike: new THREE.ConeGeometry(0.24, 1.0, 5),
    padLight: box(0.5, 0.1, 0.16),
    shoulder: tube(0.6, 0.6, 1.0, 8),
    arm: tube(0.4, 0.34, 1.5, 7),
    elbow: tube(0.42, 0.42, 0.95, 8),
    fore: chamfer(0.98, 1.75, 1.05, 0.2, 1.12),
    foreRib: box(1.12, 0.16, 1.14),
    wrist: tube(0.3, 0.34, 0.5, 7),
    palm: box(0.72, 0.5, 0.62),
    claw: new THREE.ConeGeometry(0.19, 1.5, 5),
    gunBody: chamfer(0.52, 2.5, 0.76, 0.12),
    gun: tube(0.13, 0.13, 1.9, 8),
    gunShroud: tube(0.23, 0.23, 1.15, 6),
    gunMuzzle: tube(0.26, 0.2, 0.5, 8),
    gunMag: taper(0.24, 0.42, 0.28, 0.56, 0.95),
    gunStock: taper(0.3, 0.9, 0.38, 0.7, 0.62),
    gunSight: box(0.16, 0.26, 0.7),
    gunCell: box(0.58, 0.16, 0.7),
    hipBall: tube(0.58, 0.58, 0.95, 8),
    thigh: taper(0.92, 0.98, 1.22, 1.32, 2.35),
    thighBar: tube(0.14, 0.14, 2.1, 5),
    kneeHub: tube(0.44, 0.44, 1.12, 8),
    kneePad: taper(0.72, 0.42, 0.96, 0.3, 1.0, 0, -0.12),
    shin: taper(0.66, 0.72, 0.98, 1.12, 2.1),
    calf: tube(0.3, 0.24, 1.7, 6),
    greave: taper(0.52, 0.2, 0.8, 0.26, 1.7),
    foot: taper(1.18, 1.75, 0.8, 1.0, 0.56, 0, -0.18),
    toe: taper(0.46, 0.85, 0.38, 0.45, 0.42, 0, -0.16),
    heel: taper(0.6, 0.6, 0.45, 0.4, 0.5, 0, 0.1),
};

// Bangun 1 robot per KELAS ('C'|'B'|'A'|'boss'). Material dibuat per-instance
// (jitter keausan offsetHSL tiap unit beda + dispose aman); geometri dibagi (RG).
// Rig pivot pinggul/lutut/bahu/kepala digerakkan animateRobotRig; menghadap +Z
// (di-lookAt ke player oleh AI), kaki di y=0. Penembak (B/A) diberi LENGAN
// MERIAM kanan + antena; melee (C/boss) bertangan cakar.
export function buildRobotMesh(cls = 'C', raw = false) {
    const L = CLASS_LOOK[cls] || CLASS_LOOK.C;
    const mat = (hex, gloss, metal) => skin(new THREE.MeshLambertMaterial({
        color: new THREE.Color(hex).offsetHSL(0, 0, rand(-0.045, 0.035))   // aus/kusam, tiap unit beda
    }), 'armor', [gloss, metal, 0.7, 0.5]);
    const armor = mat(L.armor, 0.62, 0.7);           // pelat warna kelas (C hijau / B kuning / A merah)
    // RANGKA DIGELAPKAN 2026-08-11 (permintaan user, sepaket dgn CLASS_LOOK):
    // dulu PAL.steel 0x7c848c — abu-abu terang yang menutupi torso, kepala,
    // kedua lengan & kedua betis, jadi ia penyumbang KECERAHAN kedua terbesar
    // setelah pelat armor. PAL.gunmetal adalah token "logam utama prop/mesin",
    // jadi robot kini sewarna mesin lain di dunia ini. Kontras ke sendi
    // (PAL.ink) sengaja disisakan supaya siluetnya tetap terbaca dari atas.
    const metal = mat(PAL.gunmetal, 0.55, 0.6);      // rangka logam mesin
    const joint = mat(PAL.ink, 0.6, 0.5);           // sendi/aktuator gelap
    const dark = mat(0x14171b, 0.5, 0.4);           // laras/telapak/ransel
    // Inti daya menyala warna kelas (Lambert emissive = program sama, tanpa recompile)
    const glow = new THREE.MeshLambertMaterial({ color: 0x0c0e10, emissive: new THREE.Color(L.glow) });
    // Mata/visor (+ ujung antena penembak) = MERAH utk semua kelas — program Lambert-emissif sama
    const eye = new THREE.MeshLambertMaterial({ color: 0x120404, emissive: new THREE.Color(EYE_RED) });

    const group = new THREE.Group();   // outer: di-lookAt AI
    const inner = new THREE.Group();   // bob badan naik-turun
    group.add(inner);
    // shadow=false utk bagian kecil: memangkas draw call depth pass tanpa
    // mengubah siluet bayangan (torso/kepala/paha/betis/lengan tetap caster).
    const mk = (geo, m, x, y, z, parent, shadow = true) => {
        const b = new THREE.Mesh(geo, m);
        b.position.set(x, y, z);
        b.castShadow = shadow;
        parent.add(b);
        return b;
    };

    const ranged = cls === 'B' || cls === 'A', heavy = cls === 'A' || cls === 'boss';
    const rx = (m, a) => { m.rotation.x = a; return m; };
    const rz = (m, a) => { m.rotation.z = a; return m; };

    // Badan bawah (y < 6.3 tinggal di paruh bawah saat terbelah pedang)
    mk(RG.pelvis, metal, 0, 5.75, 0, inner);
    rx(mk(RG.loin, armor, 0, 5.2, 0.78, inner, false), -0.12);
    for (const sx of [-1, 1]) rz(mk(RG.hipPlate, armor, sx * 1.42, 5.55, 0, inner, false), sx * 0.2);
    // Perut beruas + torso + pelat dada + inti daya
    mk(RG.abdomen, joint, 0, 6.42, 0, inner, false);
    mk(RG.abdomen, dark, 0, 6.88, 0, inner, false);
    mk(RG.torso, metal, 0, 8.45, 0, inner);
    mk(RG.rib, joint, 0, 7.45, 0, inner, false);
    for (const sx of [-1, 1]) rx(mk(RG.pec, armor, sx * 0.86, 8.85, 1.0, inner, false), -0.1);
    mk(RG.sternum, dark, 0, 8.3, 1.02, inner, false);
    rx(mk(RG.coreRim, dark, 0, 7.72, 1.0, inner, false), Math.PI / 2);
    rx(mk(RG.core, glow, 0, 7.72, 1.12, inner, false), Math.PI / 2);
    mk(RG.collar, armor, 0, 10.0, -0.05, inner, false);
    mk(RG.neck, dark, 0, 10.35, 0, inner, false);
    // Punggung: ransel daya berventilasi — sisi yang paling sering dilihat kamera
    mk(RG.pack, dark, 0, 8.65, -1.42, inner);
    mk(RG.rib, armor, 0, 9.82, -1.42, inner, false).scale.set(0.8, 1.2, 0.52);
    for (let i = 0; i < 3; i++) mk(RG.vent, glow, 0, 8.05 + i * 0.5, -1.97, inner, false);
    for (let i = 0; i < 3; i++) mk(RG.spine, joint, 0, 6.6 + i * 0.42, -0.98, inner, false);
    if (heavy) for (const sx of [-1, 1]) {
        rx(mk(RG.pipe, metal, sx * 0.78, 10.3, -1.75, inner, false), -0.28);
        rx(mk(RG.pipeTip, glow, sx * 0.78, 11.22, -2.02, inner, false), -0.28);
    }

    // Kepala: helm bersudut + rahang + celah visor menyala
    const headG = new THREE.Group();
    headG.position.set(0, 10.3, 0);
    inner.add(headG);
    mk(RG.skull, metal, 0, 1.25, 0, headG);
    rx(mk(RG.brow, armor, 0, 2.02, 0.08, headG, false), 0.1);
    mk(RG.jaw, dark, 0, 0.5, 0.3, headG, false);
    mk(RG.visor, eye, 0, 1.36, 0.82, headG, false);
    for (const sx of [-1, 1]) rz(mk(RG.ear, joint, sx * 0.9, 1.2, -0.05, headG, false), Math.PI / 2);
    if (heavy) mk(RG.crest, armor, 0, 2.45, -0.1, headG, false);
    if (ranged) {   // antena penembak (penanda kelas ranged)
        mk(RG.antenna, dark, 0.92, 2.5, -0.35, headG, false);
        mk(RG.antennaTip, eye, 0.92, 3.3, -0.35, headG, false);
    }

    // Kaki: pivot pinggul -> paha; pivot lutut -> betis + pelindung lutut + telapak
    const mkLeg = (sx) => {
        const hip = new THREE.Group(); hip.position.set(sx, 5.7, 0); inner.add(hip);
        rz(mk(RG.hipBall, joint, 0, 0, 0, hip, false), Math.PI / 2);
        mk(RG.thigh, armor, 0, -1.5, 0.05, hip);
        rx(mk(RG.thighBar, metal, sx * 0.62, -1.6, -0.35, hip, false), 0.12);
        const knee = new THREE.Group(); knee.position.set(0, -3.0, 0); hip.add(knee);
        rz(mk(RG.kneeHub, joint, 0, 0, 0, knee, false), Math.PI / 2);
        rx(mk(RG.kneePad, armor, 0, 0.12, 0.58, knee, false), -0.16);
        mk(RG.shin, metal, 0, -1.35, 0.02, knee);
        mk(RG.greave, armor, 0, -1.25, 0.56, knee, false);
        mk(RG.calf, joint, 0, -1.3, -0.5, knee, false);
        // PIVOT PERGELANGAN (2026-07-28): telapak dulu mesh langsung di betis =
        // kaku seperti bidak catur. Kini ia anak grup `ankle` di titik yang SAMA
        // (geometri dunia identik saat rotasi 0) sehingga telapak bisa MENJEJAK
        // saat menolak & MENDATAR saat mendarat.
        const ankle = new THREE.Group(); ankle.position.set(0, -2.5, 0); knee.add(ankle);
        mk(RG.foot, dark, 0, -0.04, 0.3, ankle, false);
        for (const t of [-0.32, 0.32]) mk(RG.toe, joint, t, -0.1, 1.42, ankle, false);
        mk(RG.heel, joint, 0, -0.06, -0.72, ankle, false);
        return { hip, knee, ankle };
    };
    const legL = mkLeg(-1.0), legR = mkLeg(1.0);

    // Lengan: pivot bahu (pose dasar per kelas di animateRobotRig).
    // SENAPAN DIPEGANG utk kelas penembak — grup senjata diputar 90° sehingga
    // larasnya searah lengan yang menodong (terbaca jelas dari atas; peluru
    // musuh spawn dari muzzle ujung laras). Kelas B = senapan di TANGAN KANAN
    // saja; kelas A = DUA senapan (kiri & kanan, menembak bergantian —
    // 2026-07-12). Lengan tanpa senapan = tangan cakar.
    const mkArm = (sx, gunArm) => {
        const sh = new THREE.Group(); sh.position.set(sx, 9.6, 0); inner.add(sh);
        const sd = Math.sign(sx);
        rz(mk(RG.pad, armor, sd * 0.28, 0.42, 0, sh), -sd * 0.16);
        rz(mk(RG.padTrim, joint, sd * 0.3, -0.06, 0, sh, false), -sd * 0.16);
        rz(mk(RG.padLight, glow, sd * 0.42, 0.9, -0.42, sh, false), -sd * 0.16);
        if (!ranged) rz(mk(RG.padSpike, dark, sd * 0.72, 1.05, 0.1, sh, false), -sd * 0.55);
        rz(mk(RG.shoulder, joint, 0, 0, 0, sh, false), Math.PI / 2);
        mk(RG.arm, metal, 0, -1.0, 0, sh);
        rz(mk(RG.elbow, joint, 0, -1.85, 0, sh, false), Math.PI / 2);
        // lengan cakar punya siku; lengan senapan tetap satu ruas supaya moncongnya tak bergeser
        const el = new THREE.Group(); el.position.set(0, gunArm ? 0 : -1.85, 0); sh.add(el);
        const e0 = -el.position.y;
        mk(RG.fore, armor, 0, -2.85 + e0, 0, el);
        mk(RG.foreRib, dark, 0, -3.3 + e0, 0, el, false);
        mk(RG.wrist, joint, 0, -3.85 + e0, 0, el, false);
        let mz = null, gunG = null;
        if (gunArm) {
            // Grup senapan di "tangan": +Z lokal grup = arah -Y lengan (menjulur)
            gunG = new THREE.Group();
            gunG.position.set(0, GUN_IDLE_Y, 0.1);
            gunG.rotation.x = GUN_IDLE_RX;
            sh.add(gunG);
            const H = Math.PI / 2;
            rx(mk(RG.gunBody, dark, 0, 0.05, 0.4, gunG, false), H);
            rx(mk(RG.gunShroud, metal, 0, 0.12, 2.0, gunG, false), H);
            rx(mk(RG.gun, dark, 0, 0.12, 2.4, gunG, false), H);
            rx(mk(RG.gunMuzzle, joint, 0, 0.12, 3.4, gunG, false), H);
            rx(mk(RG.gunMag, armor, 0, -0.68, 0.55, gunG, false), 0.2);
            mk(RG.gunStock, dark, 0, -0.05, -1.15, gunG, false);
            mk(RG.gunSight, joint, 0, 0.55, 0.5, gunG, false);
            mk(RG.gunCell, glow, 0, 0.16, -0.25, gunG, false);
            mz = new THREE.Object3D();
            mz.position.set(0, 0.12, 3.7);   // ujung laras = titik spawn peluru musuh
            gunG.add(mz);
        } else {
            mk(RG.palm, metal, 0, -4.15 + e0, 0, el, false);
            for (const [cx, cz, ax, az] of [[-0.26, 0.2, -0.22, -0.16], [0.26, 0.2, -0.22, 0.16], [0, -0.24, 0.34, 0]]) {
                const c = mk(RG.claw, dark, cx, -4.95 + e0, cz, el, false);
                c.rotation.set(Math.PI + ax, 0, az);
            }
        }
        return { sh, mz, gun: gunG, el: gunArm ? null : el };
    };
    const isRanged = ranged;
    const dual = cls === 'A';   // kelas A: dua senapan
    const aL = mkArm(-2.05, dual), aR = mkArm(2.05, isRanged);
    const armL = aL.sh, armR = aR.sh;
    if (!raw) batchRig(group, { key: 'robot-' + cls, margin: 1.5, rigid: true, ghost: true });

    return {
        group,
        // muzzle = ujung laras senapan KANAN, muzzleL = KIRI (kelas A saja);
        // null utk lengan cakar — titik spawn peluru musuh. gunR/gunL = grup
        // senapan (utk animasi juggle idle kelas A); null utk lengan cakar.
        // eyeMat = material MATA/antena merah (instance per robot — aman dinyalakan
        // sendiri): berdenyar saat ancang-ancang cakar (telegraf, 2026-07-27).
        rig: { inner, thighL: legL.hip, thighR: legR.hip, shinL: legL.knee, shinR: legR.knee, ankleL: legL.ankle, ankleR: legR.ankle, armL, armR, elbowL: aL.el, elbowR: aR.el, head: headG, muzzle: aR.mz, muzzleL: aL.mz, gunR: aR.gun, gunL: aL.gun, eyeMat: eye }
    };
}

// ===== LANGKAH ROBOT (utils/gait.js) =====
// `phase`: 0 = kaki kanan tepat menopang, PI = kaki kiri. Tapak yang menginjak
// bergerak persis secepat tanah; sudut kaki dihitung dari letak tapaknya.
const TAU_R = Math.PI * 2;
const wrapAngR = (a) => { a %= TAU_R; if (a > Math.PI) a -= TAU_R; else if (a < -Math.PI) a += TAU_R; return a; };
export const ROBOT_LEG = { hipY: 5.7, hipX: 1, thigh: 3, shin: 2.5, ankle: 0.32, ball: 1.15, heel: 0.9 };
const robotGait = makeGait(ROBOT_LEG, {
    reach: 6.2, walkReach: 5.4, minDuty: 0.2, ahead: 0.35, toeOff: 0.6, lift: 1.5, trail: 8,
    s: [-3.3, -1.2, 1.7, 2.9], y: [1.7, 2.1, 1.35, 0.7], p: [0.95, 0.75, 0.15, -0.16],
});
const _rf = { s: 0, y: 0, dz: 0, pitch: 0, down: false }, _rl = { hipX: 0, hipZ: 0, knee: 0 };
// Pergelangan (x, y, z) di ruang rig yang tegak -> sudut kaki di dalam `inner` yang
// sedang condong, memuntir, dan miring.
function robotLegTo(r, i, x, y, z, pitch, w) {
    const n = r.inner, hip = i ? r.thighR : r.thighL, knee = i ? r.shinR : r.shinL, ank = i ? r.ankleR : r.ankleL;
    x -= n.position.x; y -= n.position.y; z -= n.position.z;
    let c = Math.cos(n.rotation.x), s = Math.sin(n.rotation.x);
    const y1 = y * c + z * s, z1 = z * c - y * s;
    c = Math.cos(n.rotation.y); s = Math.sin(n.rotation.y);
    const x2 = x * c - z1 * s, z2 = z1 * c + x * s;
    c = Math.cos(n.rotation.z); s = Math.sin(n.rotation.z);
    const x3 = x2 * c + y1 * s, y3 = y1 * c - x2 * s;
    solveLeg(ROBOT_LEG, x3 - (i ? 1 : -1) * ROBOT_LEG.hipX, y3 - ROBOT_LEG.hipY, z2, _rl);
    const a = clamp(pitch - n.rotation.x - _rl.hipX - _rl.knee, -0.7, 0.9);
    const to = (g, k, v) => { g.rotation[k] += (v - g.rotation[k]) * w; };
    to(hip, 'x', _rl.hipX); to(hip, 'z', _rl.hipZ); to(knee, 'x', _rl.knee);
    to(ank, 'x', a); to(ank, 'z', -_rl.hipZ - n.rotation.z);
}
const HEAD_BASE_Y = 10.3;   // headG.position.y saat dibangun (dipulihkan tiap frame)

// Animasi jalan/lompat prosedural pada pivot rig robot manusia.
// Rig dibangun menghadap +Z dan grup di-lookAt ke player, jadi sumbu lateral
// tubuh = sumbu X lokal tiap pivot — cukup putar rotation.x (tanpa quaternion).
export function animateRobotRig(z, dt) {
    const r = z.rig;
    if (!r) return;
    // ===== MIRING SAAT BERBELOK (2026-07-28) =====
    // Robot dulu berputar seperti turret: yaw grup berubah, badannya tetap tegak
    // kaku. Kini massa badan TERTINGGAL ke sisi luar belokan (bank), diredam
    // supaya belokan kecil tak menggoyang. Dipakai bersama oleng langkah di
    // bawah. Dihitung dari perubahan yaw NYATA grup, jadi ikut jalur AI mana pun.
    if (dt > 0 && z.mesh) {
        const yawNow = z.mesh.rotation.y;
        const dy = wrapAngR(yawNow - (z._prevYaw !== undefined ? z._prevYaw : yawNow));
        z._prevYaw = yawNow;
        const target = clamp(-(dy / dt) * 0.055, -0.2, 0.2);
        z._bank = (z._bank || 0) + (target - (z._bank || 0)) * Math.min(1, dt * 7);
    }
    if (z.state === 'jumping') {
        // Pose melompat: paha terangkat, lutut menekuk, lengan terangkat tinggi.
        r.thighL.rotation.x = -1.1; r.thighR.rotation.x = -1.1;
        r.shinL.rotation.x = 1.3; r.shinR.rotation.x = 1.3;
        r.armL.rotation.x = -1.7; r.armR.rotation.x = -1.7;
        for (const e of [r.elbowL, r.elbowR]) if (e) e.rotation.x = -0.5;
        for (const g of [r.ankleL, r.ankleR]) g.rotation.set(0.35, 0, 0);
        r.thighL.rotation.z = r.thighR.rotation.z = 0;
        r.inner.position.y = 0;
        return;
    }
    // DORMAN atau tak punya path: idle SENTINEL per kelas — mesin siaga yang
    // memindai, bukan manekin diam. navIdle tetap ber-state chasing agar
    // pencarian rute terus dicoba dan langsung pulih ketika jalan terbuka.
    if (z.state === 'idle' || z.navIdle) { animateRobotIdle(z, r, dt); return; }
    // Baru aktif dari idle: luruhkan sisa pose siaga (pindaian kepala + sandaran
    // badan) yang tak ditulis oleh cabang jalan/serang, agar tak "macet" miring.
    const dClr = Math.min(1, dt * 6);
    r.head.rotation.y += (0 - r.head.rotation.y) * dClr;
    r.inner.rotation.z += (0 - r.inner.rotation.z) * dClr;
    r.inner.position.x += (0 - r.inner.position.x) * dClr;
    // Senapan kembali ke tangan bila teraktivasi saat juggle idle A masih terbang
    if (r.gunR && r.gunR.position.y !== GUN_IDLE_Y) { r.gunR.position.y = GUN_IDLE_Y; r.gunR.rotation.x = GUN_IDLE_RX; }
    if (z.moving === false) {
        // BERDIRI di jangkauan cakar / idle campaign: kaki lurus & bob hilang
        // (mulus via damping), hanya sisa sway napas kecil di lengan/kepala.
        const damp = Math.min(1, dt * 8);
        r.thighL.rotation.x += (0 - r.thighL.rotation.x) * damp;
        r.thighR.rotation.x += (0 - r.thighR.rotation.x) * damp;
        r.shinL.rotation.x += (0 - r.shinL.rotation.x) * damp;
        r.shinR.rotation.x += (0 - r.shinR.rotation.x) * damp;
        r.inner.position.y += (0 - r.inner.position.y) * damp;
        // Kanal gait baru (2026-07-28) ikut luruh - kalau tidak, robot yang
        // berhenti membeku miring / menjejak di pose langkah terakhirnya.
        for (const g of [r.ankleL, r.ankleR]) { g.rotation.x += (0 - g.rotation.x) * damp; g.rotation.z += (0 - g.rotation.z) * damp; }
        r.thighL.rotation.z += (0 - r.thighL.rotation.z) * damp;
        r.thighR.rotation.z += (0 - r.thighR.rotation.z) * damp;
        z._gaitW = Math.max(0, (z._gaitW === undefined ? 1 : z._gaitW) - dt * 8);
        r.inner.position.x += (0 - r.inner.position.x) * damp;
        r.head.position.y += (HEAD_BASE_Y - r.head.position.y) * damp;
        r.inner.rotation.z = z._bank || 0;   // berbelok di tempat tetap MIRING
        if (!z.ranged) {
            r.armL.rotation.z += (0 - r.armL.rotation.z) * damp;
            r.armR.rotation.z += (0 - r.armR.rotation.z) * damp;
        }
        z._gaitLean = 0; z._gaitTwist = 0; z._gaitHeadX = 0;   // target damping rantai cakar
        z.phase += dt * 1.5;
        const s2 = Math.sin(z.phase);
        if (!z.ranged) {
            r.armL.rotation.x += (-1.15 + s2 * 0.06 - r.armL.rotation.x) * damp;
            r.armR.rotation.x += (-1.15 - s2 * 0.06 - r.armR.rotation.x) * damp;
        }
        for (const e of [r.elbowL, r.elbowR]) if (e) e.rotation.x += (-0.55 - e.rotation.x) * damp;
        r.head.rotation.z = s2 * 0.04;
    } else {
        // ===== LARI MESIN =====
        // Tapak menginjak tanpa tergelincir, tumit terangkat ke belakang, lutut
        // melipat lalu menjulur. Kelas berat (B/A) menopang lebih lama, badannya
        // turun lebih dalam dan bergeser lebih jauh ke kaki tumpu.
        // `gaitVar` = kadens tiap unit sedikit beda, jadi kerumunan tak serentak.
        if (z.gaitVar === undefined) z.gaitVar = 0.88 + Math.random() * 0.26;
        const mass = z.scl || 1;
        const runK = clamp((z.speed - 0.5) / 0.4, 0, 1);
        const cad = (7.5 + z.speed * 7) * z.gaitVar / mass;
        z.phase = (z.phase + dt * cad) % TAU_R;        // jaga presisi sin() jangka panjang
        const ph = z.phase, sw = Math.sin(ph), wt = Math.cos(ph), osc = 0.5 + 0.5 * Math.cos(2 * ph);
        const w = z._gaitW = Math.min(1, (z._gaitW === undefined ? 1 : z._gaitW) + dt * 9);
        const blend = 1 - Math.pow(1 - w, 2), heavy = clamp((mass - 1) * 5, 0, 1);
        setStride(robotGait, z.speed * 60 / mass, cad / TAU_R, runK, 1);
        // badan TURUN saat menopang (tak pernah melenting di atas tinggi berdiri)
        const dip = (0.26 + 0.16 * runK + 0.12 * heavy) * osc, bob = -(0.3 + 0.1 * heavy) - dip;
        const to = (g, k, v) => { g[k] += (v - g[k]) * blend; };
        to(r.inner.position, 'y', bob);
        // massa berpindah ke kaki tumpu (kaki kanan di +x menopang saat cos(ph)=1)
        to(r.inner.position, 'x', wt * (0.16 + 0.16 * heavy));
        to(r.inner.rotation, 'z', -wt * (0.04 + 0.04 * heavy) + (z._bank || 0));
        // Bahu melawan panggul + condong mengejar, dititipkan ke z._gait* supaya
        // rantai cakar di bawah meluruh KE pose ini, bukan ke nol.
        z._gaitTwist = -sw * (0.1 + 0.06 * runK) * (z.ranged ? 0.6 : 1);
        z._gaitLean = z.ranged ? 0.1 + 0.05 * runK : 0.13 + 0.07 * runK;
        z._gaitHeadX = -z._gaitLean * 0.7;             // sensor tetap mengincar walau badan condong
        for (let i = 0; i < 2; i++) {
            footAt(robotGait, (ph - (i ? 0 : Math.PI)) / TAU_R + robotGait.duty / 2, _rf);
            robotLegTo(r, i, (i ? 1 : -1) * (0.72 + 0.2 * heavy), _rf.y, _rf.s + _rf.dz, _rf.pitch, blend);
            if (i) z._downR = _rf.down; else z._downL = _rf.down;
        }
        // KEPALA: distabilkan melawan bob + oleng halus mengikuti langkah.
        r.head.position.y = HEAD_BASE_Y + dip * 0.4;
        r.head.rotation.z = wt * 0.03;
        // Lengan cakar memompa melawan kaki dgn siku terlipat; saat menyerang
        // rantai cakar mengambil alih dari pose ini.
        const lag = Math.sin(ph - 0.3), AR = 0.42 + 0.2 * runK;
        const pump = (arm, elbow, s, out) => {
            if (!z.ranged) { to(arm.rotation, 'x', -0.42 + s * AR); to(arm.rotation, 'z', out * (0.2 + 0.06 * s)); }
            if (elbow) to(elbow.rotation, 'x', z.ranged ? -1.2 + s * 0.35 : -1.0 + s * 0.38);
        };
        pump(r.armL, r.elbowL, lag, -1);
        pump(r.armR, r.elbowR, -lag, 1);
        // HENTAKAN KAKI: tandai saat telapak MENDARAT (th melewati pi/2 & 3pi/2)
        // supaya suara langkah (player.js) jatuh TEPAT di kaki yang menapak.
        const beat = Math.floor(ph / Math.PI + robotGait.duty) & 1;
        if (z._stepBeat !== beat) { z._stepBeat = beat; z.stepPulse = 1; }
    }
    if (z.stepPulse > 0) z.stepPulse = Math.max(0, z.stepPulse - dt * 5);

    // ===== Lengan robot PENEMBAK (2026-07-12): menggantung + ayun saat jalan,
    // TERANGKAT MENGACUNGKAN senapan saat membidik (z.aiming di-set scene AI;
    // di-lerp via z.aimT), dan HENTAKAN RECOIL laras naik sesaat saat menembak
    // (z.recoilT/z.recoilSide dari fireRobotBullet) — tak lagi memakai overlay
    // cakar yang tampak "mencakar ke bawah". B: hanya TANGAN KANAN yang naik
    // (kiri tetap di bawah); A: DUA lengan bersenapan naik, recoil bergantian
    // sesuai laras yang menembak. =====
    if (z.ranged) {
        // ===== MENEMBAK (DIPERTAJAM 2026-07-27) =====
        // Dulu: lengan naik ke pose bidik + SATU bump sinus di rotasi lengan.
        // Tembakannya tak punya letusan, badannya tak menyerap apa pun, dan
        // kakinya tetap berdiri lurus — hasilnya "patung yang menyemburkan
        // bola". Sekarang: KUNCI BIDIK (ayunan mereda + mata menyala menjelang
        // menembak = telegraf), RECOIL TEREDAM (pantulan meluruh, bukan satu
        // bump), SELURUH BADAN menyerap hentakan (torso terdorong mundur +
        // memuntir menjauhi laras yang meletus + kepala tersentak), dan KUDA-
        // KUDA menembak (kaki terpentang, lutut menekuk, condong ke laras).
        z.aimT = (z.aimT || 0) + ((z.aiming ? 1 : 0) - (z.aimT || 0)) * Math.min(1, dt * 8);
        if (z.recoilT > 0) z.recoilT -= dt;
        const s = Math.sin(z.phase);
        const A = z.aimT;
        // KUNCI BIDIK: 0.3 dtk terakhir sebelum tembakan berikutnya, ayunan
        // napas mereda (laras "mengunci") — pemain punya isyarat untuk mencari
        // perlindungan. 0 saat cooldown masih panjang atau belum membidik.
        const lock = A * clamp(1 - (z.fireCd || 0) / 0.3, 0, 1);
        // berlari dengan laras siaga di depan pinggang, bukan terseret ke lantai
        const g = z._gaitW || 0, swing = s * (0.05 + 0.15 * g) * (1 - 0.85 * lock), hang = -0.12 - 0.5 * g;
        const AIM = -1.52;                                        // lengan mengacung horizontal
        // RECOIL: hentakan TAJAM lalu pantulan teredam (dulu satu bump sinus
        // yang naik-turun kalem). u = 0 tepat saat meletus -> 1 saat pulih.
        const u = z.recoilT > 0 ? 1 - z.recoilT / RECOIL_T : 1;
        const env = z.recoilT > 0 ? Math.exp(-5.5 * u) : 0;       // selubung peluruhan
        const kick = 0.46 * env * Math.cos(u * 15);               // ayunan laras teredam
        const fired = z.recoilSide === -1 ? -1 : 1;               // laras yang meletus (A: bergantian)
        // Kanan: selalu bersenapan (B & A) — naik saat membidik + recoil miliknya
        r.armR.rotation.x = (hang - swing) * (1 - A) + AIM * A - (fired > 0 ? kick : kick * 0.25);
        r.armR.rotation.z = 0;
        // Kiri: A = senapan kedua (ikut mengacung, recoil saat gilirannya);
        // B = TETAP DI BAWAH (hanya mengayun mengikuti langkah).
        r.armL.rotation.x = z.kind === 'A'
            ? (hang + swing) * (1 - A) + AIM * A - (fired < 0 ? kick : kick * 0.25)
            : -0.12 - 0.2 * g + swing * (1 + 1.6 * g);
        r.armL.rotation.z = 0;
        // MATA: pendar naik saat mengunci bidik, lalu MENYAMBAR terang tepat
        // saat meletus — denyutnya menandai ritme tembakan dari kejauhan.
        // Di-SNAP ke 1 tepat saat mereda: `aimT` meluruh eksponensial (tak pernah
        // benar-benar 0), jadi tanpa snap pendar diam tertinggal di 1+1e-13.
        if (r.eyeMat) {
            const ei = 1 + 1.1 * lock + 2.4 * env;
            r.eyeMat.emissiveIntensity = ei < 1.001 ? 1 : ei;
        }
        // KUDA-KUDA menembak: kaki terpentang & lutut menekuk saat berdiri
        // membidik (kaki dilurus-damping oleh blok "berdiri" di atas, jadi
        // penulisan di sini yang menang). Tidak diterapkan saat berjalan.
        if (z.moving === false && A > 0.05) {
            r.thighR.rotation.x = -0.30 * A; r.shinR.rotation.x = 0.34 * A;   // kaki belakang menopang
            r.thighL.rotation.x = 0.22 * A; r.shinL.rotation.x = 0.16 * A;    // kaki depan menjejak
        }
        // Simpan selubung recoil utk blok penyerapan badan di bawah (setelah
        // rantai cakar, yang untuk robot ranged selalu masuk cabang damping).
        z._recEnv = env; z._recSide = fired;
    }

    // ===== SERANGAN CAKAR 3 FASE (overhaul 2026-07-13; menimpa pose jalan) =====
    // ANCANG-ANCANG (z.windT dari CFG.robot.clawWindupSec, ditick updateRobots):
    // lengan penyerang TERCOCOK tinggi ke belakang-luar sambil GEMETAR menahan
    // tenaga, badan memuntir ke sisi lengan + merunduk kuda-kuda, kepala menunduk
    // mengincar — telegraf jelas 0.5 dtk sebelum damage (player sempat dodge).
    // SABET (z.clawT): cubic ease-in MELEDAK — lengan menyabet diagonal
    // menyilang badan, torso menghentak untwist + LUNGE maju (inner.position.z),
    // lengan lain mengayun kontra. RECOVERY: smoothstep kembali ke pose jalan.
    // Konvensi rotasi bahu: MINUS = terangkat ke depan/atas (-1.15 pose dasar,
    // -2.9 tercocok di atas kepala), PLUS = melewati gantung ke belakang.
    const atkArm = z.clawSide > 0 ? r.armR : r.armL;
    const offArm = z.clawSide > 0 ? r.armL : r.armR;
    const sSide = z.clawSide > 0 ? 1 : -1;    // sisi puntiran torso
    const zOut = z.clawSide > 0 ? -1 : 1;     // arah "keluar" rotation.z lengan itu
    const atkElb = z.clawSide > 0 ? r.elbowR : r.elbowL, offElb = z.clawSide > 0 ? r.elbowL : r.elbowR;
    // kuda-kuda: letak tapak belakang / depan, angkat tapak depan, tumit belakang
    let sb = 0, sf = 0, up = 0, heel = 0;
    if (z.windT > 0) {
        const k = 1 - z.windT / (z.windDur || 0.5);
        const e = 1 - Math.pow(1 - Math.min(1, k * 1.35), 3);   // easeOut: cepat tercocok lalu MENAHAN
        const tremor = Math.sin(z.phase * 30) * 0.05 * e;       // gemetar menahan tenaga di puncak
        const g = z._wind || (z._wind = { a: atkArm.rotation.x, o: offArm.rotation.x, z: atkArm.rotation.z });
        atkArm.rotation.x = g.a + (-2.9 + tremor - g.a) * e;    // tercocok di atas-belakang
        atkArm.rotation.z = g.z + (zOut * 0.85 - g.z) * e;      // mengembang keluar
        offArm.rotation.x = g.o + (-0.4 - g.o) * e;             // lengan lain turun (kontra)
        if (atkElb) { atkElb.rotation.x += (-1.0 * e - atkElb.rotation.x) * Math.min(1, dt * 16); offElb.rotation.x += (-0.9 - offElb.rotation.x) * Math.min(1, dt * 12); }
        r.inner.rotation.y = sSide * 0.42 * e;                  // torso memuntir ke sisi lengan
        r.inner.rotation.x = -0.14 * e;                         // condong sedikit ke belakang
        r.inner.position.y += (-0.55 * e - r.inner.position.y) * Math.min(1, dt * 10); // kuda-kuda merunduk
        r.head.rotation.x = 0.2 * e;                            // kepala menunduk mengincar
        sb = -1.9 * e; sf = 1.7 * e; heel = 0.45 * e;
        // MATA MENYALA makin terang menjelang sabetan = telegraf yang terbaca
        // dari jauh (bukan cuma pose lengan).
        if (r.eyeMat) r.eyeMat.emissiveIntensity = 1 + 2.2 * e;
    } else if (z.clawT > 0) {
        z.clawT -= dt; z._wind = null;
        // siku melecut lurus saat menyabet, lalu melipat lagi
        if (atkElb) { const q = 1 - Math.max(0, z.clawT) / CLAW_TIME, k = q < 0.38 ? Math.pow(q / 0.38, 2) : 1 - (q - 0.38) / 0.62; atkElb.rotation.x = q < 0.38 ? -1 + 0.92 * k : -0.55 + 0.47 * k; }
        const k = 1 - Math.max(0, z.clawT) / CLAW_TIME;
        if (k < 0.38) {
            const s = Math.pow(k / 0.38, 3);                    // cubic ease-in: sabetan MELEDAK
            atkArm.rotation.x = -2.9 + 3.2 * s;                 // overhead -> menembus depan-bawah (+0.3)
            atkArm.rotation.z = zOut * (0.85 - 1.4 * s);        // menyilang ke sisi seberang (diagonal)
            offArm.rotation.x = -0.4 + 0.75 * s;                // kontra: mengayun ke belakang
            r.inner.rotation.y = sSide * (0.42 - 0.87 * s);     // untwist menghentak melewati tengah
            r.inner.rotation.x = -0.14 + 0.46 * s;              // menghentak condong ke depan
            r.inner.position.z = 2.6 * s;                       // TERJANGAN maju (dulu 1.7 — kurang komit)
            r.inner.position.y += (-0.8 - r.inner.position.y) * Math.min(1, dt * 14);
            r.head.rotation.x = 0.2 - 0.1 * s;
            // kaki belakang menolak dari ujung telapak, kaki depan melangkah menahan terjangan
            sb = -1.9; sf = 1.7 + 2.5 * s; up = 0.8 * Math.sin(Math.PI * s); heel = 0.45 + 0.4 * s;
            if (r.eyeMat) r.eyeMat.emissiveIntensity = 3.2 - 2.2 * s;   // padam lagi setelah menyabet
        } else {
            const s = (k - 0.38) / 0.62, ss = s * s * (3 - 2 * s);   // smoothstep settle
            // GETARAN PASCA-HANTAM: badan bergetar teredam sesaat setelah cakar
            // mendarat — massa logamnya terasa (dulu langsung mulus pulih).
            const j = Math.exp(-7 * s) * Math.sin(s * 26) * 0.12;
            atkArm.rotation.x = 0.3 + (-1.15 - 0.3) * ss + j;
            atkArm.rotation.z = zOut * -0.55 * (1 - ss);
            offArm.rotation.x = 0.35 + (-1.15 - 0.35) * ss - j;
            r.inner.rotation.y = sSide * -0.45 * (1 - ss);
            r.inner.rotation.x = 0.32 * (1 - ss) + j * 0.5;
            r.inner.position.z = 2.6 * (1 - ss);
            r.head.rotation.x = 0.1 * (1 - ss) + j;
            sb = -1.9 * (1 - ss); sf = 4.2 * (1 - ss); up = 0.5 * Math.sin(Math.PI * ss); heel = 0.85 * (1 - ss);
            if (r.eyeMat) r.eyeMat.emissiveIntensity = 1 + (1 - ss);
        }
    } else {
        z._wind = null;
        // Di luar serangan: luruskan sisa puntiran/lunge/tunduk dengan halus
        // (walk/idle tidak menulis inner.rotation & head.rotation.x).
        // Luruh MENUJU pose jalan (bukan nol): sejak gait 2026-07-28 menulis
        // condong badan / puntiran bahu lewat `z._gait*`, meluruhkan ke nol akan
        // menghapusnya tiap frame - serangan kini mereda KE pose berjalan.
        const d2 = Math.min(1, dt * 7);
        r.inner.rotation.x += ((z._gaitLean || 0) - r.inner.rotation.x) * d2;
        r.inner.rotation.y += ((z._gaitTwist || 0) - r.inner.rotation.y) * d2;
        r.inner.position.z += (0 - r.inner.position.z) * d2;
        r.head.rotation.x += ((z._gaitHeadX || 0) - r.head.rotation.x) * d2;
        // Mata kembali ke pendar normal (pose jalan tak menulisnya) — KECUALI
        // robot penembak, yang pendar matanya dikemudikan blok menembak di atas.
        if (r.eyeMat && !z.ranged && r.eyeMat.emissiveIntensity !== 1) {
            r.eyeMat.emissiveIntensity += (1 - r.eyeMat.emissiveIntensity) * d2;
            if (Math.abs(r.eyeMat.emissiveIntensity - 1) < 0.01) r.eyeMat.emissiveIntensity = 1;
        }
    }

    if (z.windT > 0 || z.clawT > 0) {           // kedua tapak tetap di lantai selama menyerang
        const w = Math.min(1, dt * 24), back = sSide > 0 ? 1 : 0;
        ankleAt(ROBOT_LEG, heel, _rf);
        robotLegTo(r, back, (back ? 1 : -1) * 1.15, _rf.y, sb + _rf.dz, heel, w);
        robotLegTo(r, 1 - back, (back ? -1 : 1) * 1.15, ROBOT_LEG.ankle + up, sf, 0, w);
    }

    // ===== PENYERAPAN HENTAKAN BADAN penembak (2026-07-27) =====
    // DI SINI, bukan di blok menembak: rantai cakar di atas selalu masuk cabang
    // damping untuk robot ranged (windT/clawT-nya tak pernah > 0) dan akan
    // menghapus nilai apa pun yang ditulis lebih dulu. Torso TERDORONG MUNDUR,
    // MEMUNTIR menjauhi laras yang meletus, dan kepala tersentak — massa badan
    // ikut menerima tolakan, bukan cuma lengannya.
    if (z.ranged) {
        const env = z._recEnv || 0;
        if (env > 0.001) {
            const sd = z._recSide || 1;
            r.inner.position.z = -1.15 * env;          // lokal +z = arah hadap -> mundur
            r.inner.rotation.x = -0.13 * env;          // dada terangkat menahan tolakan
            r.inner.rotation.y = 0.16 * env * sd;      // memuntir menjauhi laras yang meletus
            r.head.rotation.x = -0.10 * env;           // kepala tersentak ke atas
        }
        // Condong ke laras saat mengunci bidik (agresif, bukan berdiri tegak).
        if (z.aimT > 0.05 && env <= 0.001) r.inner.rotation.x = 0.07 * z.aimT;
    }
}

// ===== IDLE per KELAS (2026-07-14, spesifikasi user) =====
// Robot campaign dorman (state 'idle'). BADAN & KAKI DIAM (tak melompat/rock —
// semua diluruhkan ke netral); yang bergerak hanya KEPALA & LENGAN:
//   SEMUA : kepala celingak-celinguk kiri-kanan (memperhatikan sekitar).
//   C     : sesekali MENAIK-TURUNKAN tangan (kedua cakar diangkat lalu turun).
//   B     : sesekali MENGGOSOK senapannya dgn tangan kiri (mengusap bolak-balik).
//   A     : sesekali MELEMPAR senapan kanannya ke atas lalu menangkapnya
//           kembali (juggle) — grup senjata `rig.gunR` terbang berputar & balik.
// Timing DIACAK per robot (tak seragam). Murni visual.
function animateRobotIdle(z, r, dt) {
    if (z.idleInit === undefined) {
        z.idleInit = 1;
        z.scanA = 0; z.scanTarget = (Math.random() * 2 - 1) * 0.85;
        z.scanHold = 0.5 + Math.random() * 1.2;
        z.idleTempo = 0.85 + Math.random() * 0.4;
        z.gest = 0; z.gestActive = false; z.gestSide = 1;
        z.gestT = 1.5 + Math.random() * 3;
    }
    const smooth = k => Math.min(1, dt * k);
    z.phase += dt * z.idleTempo;

    // -- BADAN & KAKI DIAM: luruhkan semua sisa gerak ke netral (tanpa lompat/goyang).
    r.inner.position.x += (0 - r.inner.position.x) * smooth(8);
    r.inner.position.y += (0 - r.inner.position.y) * smooth(8);
    r.inner.position.z += (0 - r.inner.position.z) * smooth(8);
    r.inner.rotation.z += (0 - r.inner.rotation.z) * smooth(8);
    r.thighL.rotation.x += (0 - r.thighL.rotation.x) * smooth(6);
    r.thighR.rotation.x += (0 - r.thighR.rotation.x) * smooth(6);
    r.shinL.rotation.x += (0 - r.shinL.rotation.x) * smooth(6);
    r.shinR.rotation.x += (0 - r.shinR.rotation.x) * smooth(6);
    for (const g of [r.ankleL, r.ankleR]) { g.rotation.x += (0 - g.rotation.x) * smooth(6); g.rotation.z += (0 - g.rotation.z) * smooth(6); }
    for (const g of [r.thighL, r.thighR]) g.rotation.z += (0 - g.rotation.z) * smooth(6);
    for (const e of [r.elbowL, r.elbowR]) if (e) e.rotation.x += (-0.3 - e.rotation.x) * smooth(6);
    z._gaitW = 0;

    // -- KEPALA celingak-celinguk kiri-kanan (sapuan ke target acak + jeda).
    z.scanHold -= dt;
    if (z.scanHold <= 0) {
        z.scanTarget = (Math.random() * 2 - 1) * 0.85;
        z.scanHold = 0.5 + Math.random() * 1.3;
    }
    z.scanA += (z.scanTarget - z.scanA) * smooth(3.2);
    r.head.rotation.y = z.scanA;
    r.head.rotation.x += (0 - r.head.rotation.x) * smooth(6);
    r.head.rotation.z += (0 - r.head.rotation.z) * smooth(6);

    // -- GESTUR periodik (progres g: 0->1 sekali per gestur, lalu jeda acak).
    if (!z.gestActive) {
        z.gestT -= dt;
        if (z.gestT <= 0) { z.gestActive = true; z.gest = 0; z.gestSide = Math.random() < 0.5 ? 1 : -1; }
    } else {
        z.gest += dt / (z.kind === 'A' ? 0.95 : 1.15);   // durasi gestur
        if (z.gest >= 1) { z.gestActive = false; z.gest = 0; z.gestT = 2.0 + Math.random() * 3.5; }
    }
    const g = z.gestActive ? z.gest : 0;
    const env = Math.sin(g * Math.PI);   // amplop 0->1->0

    if (z.kind === 'A') {
        // KELAS A: dua senapan low-ready; sesekali JUGGLE senapan KANAN ke atas
        //   lalu menangkapnya. Grup senjata rig.gunR terbang (position.y busur)
        //   + berputar (rotation.x 2 putaran) lalu kembali tepat ke pose diam.
        r.armR.rotation.x = -0.24 - env * 0.35;   // lengan menyentak lalu menyambut
        r.armL.rotation.x = -0.24;
        r.armR.rotation.z = 0; r.armL.rotation.z = 0;
        if (r.gunR) {
            r.gunR.position.y = GUN_IDLE_Y + env * 8;             // busur naik-turun
            r.gunR.rotation.x = GUN_IDLE_RX + (z.gestActive ? g * Math.PI * 4 : 0);   // 2 putaran, balik pas
        }
    } else if (z.ranged) {
        // KELAS B: senapan kanan low-ready diam; tangan KIRI sesekali MENGGOSOK
        //   senapan (menjangkau ke depan lalu mengusap bolak-balik).
        r.armR.rotation.x = -0.24; r.armR.rotation.z = 0;
        const rub = Math.sin(g * Math.PI * 7) * 0.16 * env;      // usapan bolak-balik
        r.armL.rotation.x = -0.06 + (-0.95 - (-0.06)) * env + rub;   // menjangkau ke senapan
        r.armL.rotation.z = 0.45 * env;                          // menyilang ke tengah (ke senapan)
    } else {
        // KELAS C (& boss melee): sesekali MENAIK-TURUNKAN kedua tangan/cakar.
        const rest = -0.28;
        r.armL.rotation.x = rest - env * 1.75;   // terangkat lalu turun
        r.armR.rotation.x = rest - env * 1.75;
        r.armL.rotation.z = 0.12; r.armR.rotation.z = -0.12;
    }
}

// Buang material milik 1 robot (semua dibuat per-instance -> aman di-dispose;
// geometri RG dibagi antar robot -> JANGAN di-dispose). Tetap tangani material
// ARRAY (jaga-jaga bila ada bagian multi-material di masa depan).
export function disposeRobot(z) {
    exposeRig(z.mesh);
    releaseRigs(z.mesh);
    z.mesh.traverse(o => {
        if (!o.isMesh || !o.material || o.userData.rigBatch) return;
        if (Array.isArray(o.material)) o.material.forEach(m => m.dispose && m.dispose());
        else if (o.material.dispose) o.material.dispose();
    });
}

// ===== Damage ke PLAYER melalui ARMOR (2026-07-13) =====
// Armor (item shop Survival, CFG.armor.tiers) MEMOTONG persentase `reduce`
// dari damage yang masuk ke HP, sementara DURABILITY-nya menerima damage BASE
// penuh — tanpa pengurangan/penambahan apa pun (spesifikasi user). Durability
// habis -> armor HANCUR: pecahan pelat terlempar dari badan + bunyi + feed.
// Dipakai KETIGA titik damage player (cakar / peluru musuh / ledakan).
// godMode: tak tersentuh sama sekali (HP maupun armor).
export function damagePlayerHp(raw) {
    if (godMode) return;
    if (raw > 0 && player.hp > 0) recordAchievementHit();
    if (player.armorLvl > 0 && player.armor > 0) {
        const tier = (CFG.armor && CFG.armor.tiers[player.armorLvl - 1]) || {};
        player.hp -= raw * (1 - (tier.reduce || 0));
        player.armor -= raw;                 // durability menerima damage BASE penuh
        if (player.armor <= 0) breakPlayerArmor();
    } else player.hp -= raw;
}

// Zirah yang masih utuh berdentang; tanpa zirah Gibran mengerang. Dipanggil SEBELUM
// damage dihitung, selagi durability-nya masih menggambarkan pukulan ini.
export function hurtSound() { playSFX(player.armorLvl > 0 && player.armor > 0 ? sfxArmorHit : sfxHit); }

// Contact damage for heavy scenery/vehicle impacts. Unlike an explosion this
// lands on the collision frame, so the player cannot move out of its radius
// before receiving the authored raw damage.
export function damagePlayerImpact(raw, x, z) {
    if (player.hp <= 0) return false;
    hurtSound(); damagePlayerHp(raw); updateUI(); flashDamage();
    showHitDir(attackerAngle(x, z));
    if (player.hp <= 0) startPlayerDeath(camera.position.x - x, camera.position.z - z);
    return true;
}

// Electric contact keeps armor/dodge/death rules, without explosive blood or
// splash damage. The attack owner supplies its prebuilt electrical presentation.
export function damagePlayerElectric(raw, x, z) {
    if (godMode || dodgeInvuln || player.hp <= 0) return false;
    hurtSound(); playSFX(sfxZap, 0.6); damagePlayerHp(raw); updateUI();
    showHitDir(attackerAngle(x, z));
    if (player.hp <= 0) startPlayerDeath(camera.position.x - x, camera.position.z - z);
    return true;
}

// Armor pecah: pelat logam berhamburan dari badan (pool gib tetap) + kepulan
// debu + bunyi "krak" + feed merah. Overlay armor avatar lenyap sendiri frame
// berikutnya (playerAvatar membaca player.armorLvl per frame, cache armorKey).
function breakPlayerArmor() {
    player.armorLvl = 0; player.armor = 0; player.armorMax = 0;
    const fy = camera.position.y - CFG.player.eyeHeight;
    spawnGibs(camera.position.x, fy + 8, camera.position.z, 5, 1, 0.4, 1.3, 0x6a7178, fy + 0.3);
    spawnGibs(camera.position.x, fy + 7, camera.position.z, 4, -0.8, -0.6, 1.2, 0x373d44, fy + 0.3);
    spawnGroundPuff(camera.position.x, camera.position.z, 0xd8dee6, 6, fy + 6);
    playSFX(sfxArmorBreak);
    showPickup('ARMOR DESTROYED!', '#ff6b6b');
    updateUI();
}

// ===== SELEBRASI KEMENANGAN ROBOT (2026-07-12) =====
// Player tumbang -> tiap robot BERHENTI menyerang, menoleh ke jasadnya, lalu
// BERSORAK-SORAI: kedua lengan mengacung ke langit memompa ("HOREEE" — senapan
// kelas B/A ikut teracung seperti pawai kemenangan), melompat-lompat girang,
// kepala mendongak riang. Delay tersadar + tempo + tinggi lompatan + gaya
// (serempak vs melambai bergantian) DIACAK per robot sehingga sorakan MENJALAR
// di kerumunan seperti selebrasi nyata, bukan koreografi serempak. Semua pose
// ditulis lewat pendekatan eksponensial -> transisi mulus dari pose berjalan/
// membidik/mencakar apa pun, tanpa snap. Visual murni: tidak menyentuh logika.
const _wrapA = (a) => { a = (a + Math.PI) % (Math.PI * 2); if (a < 0) a += Math.PI * 2; return a - Math.PI; };
function celebrateRobot(z, dt) {
    const r = z.rig;
    if (!r) return;
    if (z.celebT == null) {   // frame selebrasi pertama robot ini: tancapkan variasi
        z.celebT = -(0.1 + Math.random() * 0.8);   // < 0 = jeda "tersadar" (sorak menjalar)
        z.celebRate = 5.5 + Math.random() * 3.5;   // tempo pompa lengan
        z.celebPhase = Math.random() * 6.283;
        z.celebHop = 1.4 + Math.random() * 1.8;    // tinggi lompatan girang
        z.celebAlt = Math.random() < 0.35;         // 35%: melambai bergantian, sisanya pompa serempak
        z.aiming = false; z.clawT = 0; z.windT = 0; z.recoilT = 0; z.moving = false;
    }
    z.celebT += dt;
    const damp = Math.min(1, dt * 6), snap = Math.min(1, dt * 10);

    // Menoleh HALUS ke arah jasad player (grup robot menghadap +Z, spt lookAt scene)
    const want = Math.atan2(camera.position.x - z.mesh.position.x,
        camera.position.z - z.mesh.position.z);
    const dy = _wrapA(want - z.mesh.rotation.y), mx = dt * 5;
    z.mesh.rotation.y = Math.abs(dy) <= mx ? want : z.mesh.rotation.y + Math.sign(dy) * mx;
    z.mesh.rotation.x = 0; z.mesh.rotation.z = 0;

    if (z.celebT < 0) {
        // Fase TERSADAR: berhenti sejenak, badan tegak, lengan turun — jeda
        // hening kecil sebelum meledak bersorak (per robot beda, efek menjalar).
        r.thighL.rotation.x += (0 - r.thighL.rotation.x) * damp;
        r.thighR.rotation.x += (0 - r.thighR.rotation.x) * damp;
        r.shinL.rotation.x += (0 - r.shinL.rotation.x) * damp;
        r.shinR.rotation.x += (0 - r.shinR.rotation.x) * damp;
        r.armL.rotation.x += (-0.2 - r.armL.rotation.x) * damp;
        r.armR.rotation.x += (-0.2 - r.armR.rotation.x) * damp;
        r.armL.rotation.z += (0 - r.armL.rotation.z) * damp;
        r.armR.rotation.z += (0 - r.armR.rotation.z) * damp;
        r.inner.position.y += (0 - r.inner.position.y) * damp;
        z.mesh.position.y += ((z.groundY || 0) - z.mesh.position.y) * damp;
        return;
    }

    const t = z.celebT * z.celebRate + z.celebPhase;
    // Lompatan girang: separuh siklus DI UDARA (parabola |sin|), separuh
    // MENAPAK (ketukan berdiri) -> ritme sorak yang alami, tidak melayang terus.
    const hopS = Math.sin(t * 0.38);
    const legK = Math.max(0, hopS);   // 0 = menapak, 1 = puncak lompatan
    z.mesh.position.y += (((z.groundY || 0) + Math.pow(legK, 0.7) * z.celebHop)
        - z.mesh.position.y) * snap;

    // Kedua lengan MENGACUNG KE LANGIT memompa; merentang huruf V kemenangan.
    const pumpL = Math.sin(t);
    const pumpR = z.celebAlt ? Math.sin(t + Math.PI) : pumpL;
    const UP = -2.75;   // hampir lurus ke atas (0 = menggantung, -1.52 = horizontal)
    r.armL.rotation.x += ((UP + pumpL * 0.32) - r.armL.rotation.x) * snap;
    r.armR.rotation.x += ((UP + pumpR * 0.32) - r.armR.rotation.x) * snap;
    r.armL.rotation.z += (0.38 - r.armL.rotation.z) * damp;
    r.armR.rotation.z += (-0.38 - r.armR.rotation.z) * damp;

    // Kaki: menekuk saat menapak (per siap melompat), terlipat kecil di udara.
    const thigh = -0.5 * legK - 0.12 * (1 - legK);
    const shin = 0.65 * legK + 0.2 * (1 - legK);
    r.thighL.rotation.x += (thigh - r.thighL.rotation.x) * snap;
    r.thighR.rotation.x += (thigh - r.thighR.rotation.x) * snap;
    r.shinL.rotation.x += (shin - r.shinL.rotation.x) * snap;
    r.shinR.rotation.x += (shin - r.shinR.rotation.x) * snap;

    // Badan membusung + KEPALA MENDONGAK bersorak, goyang riang kiri-kanan.
    r.inner.position.y += ((legK * 0.9) - r.inner.position.y) * snap;
    r.inner.rotation.x += (-0.1 - r.inner.rotation.x) * damp;
    r.head.rotation.x += ((-0.3 + Math.sin(t * 1.35) * 0.07) - r.head.rotation.x) * snap;
    r.head.rotation.z += ((Math.sin(t * 0.7) * 0.1) - r.head.rotation.z) * snap;
}

// Sengaja TIDAK ada umpan-balik warna luka pada robot: player tidak boleh
// tahu robot sudah tertembak / hampir mati — warna asli dipertahankan.

// Antrean ledakan. JANGAN memanggil explodeAt langsung dari killRobot / loop
// hit peluru: explodeAt mengiterasi & men-splice array robots yang sama —
// ledakan berantai di tengah iterasi = bug indeks. Antrean diproses SETELAH
// loop utama (processPendingBooms); ledakan berantai berjalan iteratif di sana.
// Dipakai peluru Grenade Launcher (bullets.js/robots.js, friendly = tak melukai
// player). Param hurtPlayer disediakan (dulu utk exploder, dihapus 2026-07-12).
// Entri: { pos, r, hurtPlayer, playerDmg, dmg }. dmg opsional = damage AoE ke
// robot (null -> default CFG.grenade.damage di explodeAt); peluru launcher
// meneruskan b.damage-nya (sudah termasuk bonus level upgrade shop).
const pendingBooms = [];
export function queueBoom(x, y, z, r, hurtPlayer = false, playerDmg = 0, dmg = null, sfx = null) {
    // `sfx` (2026-07-19, opsional): klip ledakan pengganti default grenade-explode
    // — roket Lv3 (rocket-explode) & proyektil tank (tank-explosive-attack).
    pendingBooms.push({ pos: new THREE.Vector3(x, y, z), r, hurtPlayer, playerDmg, dmg, sfx });
}
export function resetRobotsFx() { pendingBooms.length = 0; pendingSplash.length = 0; }   // dipanggil resetGame
// Antrean ledakan yang BELUM diproses (read-only, utk smoke). Dipakai menguji
// kontrak ledakan yang diantre sebuah senjata musuh — radius, hurtPlayer, dan
// damage ke player — tanpa harus menjalankan loop robot penuh.
export const pendingBoomsDebug = () => pendingBooms.map(b => ({
    x: b.pos.x, y: b.pos.y, z: b.pos.z, r: b.r,
    hurtPlayer: !!b.hurtPlayer, playerDmg: b.playerDmg, dmg: b.dmg,
}));

// ===== SPLASH PELURU BIASA (2026-08-16, permintaan user) =====
// Pistol/rifle/shotgun kini juga punya AREA OF DAMAGE: peluru yang MENGENAI
// robot ikut melukai robot LAIN dalam radius `weapons.splashRadiusMeters`
// (1 m -> CAMP_M unit). Ini BUKAN ledakan: tak ada mesh, cahaya, SFX, maupun
// umpan balik visual (invarian "robot tanpa damage feedback" tetap berlaku),
// jadi ia tak bisa memicu shader recompile dan tak menguras pool darah walau
// shotgun menembakkan 10 pelet sekaligus. Peluru Grenade Launcher TIDAK lewat
// sini — ia sudah meledak sendiri lewat queueBoom dengan radiusnya yang jauh
// lebih besar. Damage-nya RATA di dalam radius (model yang sama dgn explodeAt)
// dan besarnya = damage peluru itu sendiri (sudah termasuk level upgrade +
// player.dmgMul). Jarak diukur di bidang XZ, sama seperti hit test peluru.
// Radius efektif dalam unit dunia. 0/absen = fitur mati (peluru kembali
// menjadi hit tunggal) — dibaca run-time supaya retune JSON langsung terasa.
export function bulletSplashRadius() {
    const m = CFG.weapons.splashRadiusMeters;
    return (m != null ? m : 0) * CAMP_M;
}
// Sama seperti pendingBooms: dampaknya DIANTRE, karena mematikan robot di
// tengah loop utama updateRobots = splice indeks yang sedang diiterasi.
// `skip` = robot yang kena tumbukan langsung (sudah dapat damage penuhnya).
const pendingSplash = [];
function queueBulletSplash(x, y, z, dmg, skip) {
    if (bulletSplashRadius() > 0) pendingSplash.push({ x, y, z, dmg, skip });
}
export const pendingSplashDebug = () => pendingSplash.map(s => ({
    x: s.x, y: s.y, z: s.z, dmg: s.dmg,
}));
function processPendingSplash() {
    if (!pendingSplash.length) return;
    const R = bulletSplashRadius(), R2 = R * R;
    let killed = false;
    while (pendingSplash.length) {
        const s = pendingSplash.shift();
        for (let i = robots.length - 1; i >= 0; i--) {
            const z = robots[i];
            // skip = korban tumbukan langsung; invuln = belum boleh dilukai
            // (mis. robot gerbong kereta musuh yang ramp-nya belum terbuka).
            if (z === s.skip || z.invuln) continue;
            const p = z.mesh.position;
            const dx = p.x - s.x, dz = p.z - s.z;
            if (dx * dx + dz * dz >= R2) continue;
            // Daun pintu tertutup menahan splash, persis seperti AoE launcher.
            if (activeScene && activeScene.blastBlocked
                && activeScene.blastBlocked(s.x, s.z, p.x, p.z, s.y)) continue;
            z.hp -= Math.max(1, s.dmg - (z.armor || 0));
            if (z.state === 'idle') { z.state = 'chasing'; z.groundY = 0; }   // kena serpihan = terbangun
            if (z.hp > 0) continue;
            spawnDrop(p);
            killRobot(i, { dirx: p.x - s.x, dirz: p.z - s.z });
            killed = true;
        }
    }
    if (killed) updateUI();
}

// Skor per kematian: boss = `CFG.campaign.bosses.giant.score`; selain itu dari
// `CFG.robot.score` — special = kelas penembak A/B (150), normal = kelas C (100).
function robotScore(z) {
    if (z.kind === 'boss') return CFG.campaign.bosses.giant.score;
    const S = CFG.robot.score;
    return (z.kind === 'A' || z.kind === 'B') ? S.specialKill : S.normalKill;
}

// Kematian robot (GORE 2026-07-11; re-tema COOLANT 2026-07-12): TIDAK lenyap
// seketika — robot dikeluarkan dari daftar HIDUP lalu diserahkan ke sistem gore
// (mesh-nya di-reuse jadi BANGKAI yang terjatuh + memudar). Cairan COOLANT hijau
// MUNCRAT & anggota mesin TERLEPAS; ledakan (opts.cause==='explosion')
// MENGHANCURKAN rangka (dismember penuh). opts.dirx/dirz = arah damage
// (peluru/melee/keluar-ledakan) → arah semburan & lemparan gib.
export function killRobot(i, opts = {}) {
    const z = robots[i];
    if (!z) return;
    robots.splice(i, 1);          // keluar dari daftar HIDUP DULU (mayat jadi inert: tak ber-AI/pejal/kena tembak)
    stats.kills++;
    recordAchievementRobotKill();
    // GANJARAN KEMATIAN (2026-07-22): scene aktif menentukan. Survival = SKOR
    // langsung (robotScore, tak punya hook awardKill). Campaign = TAK ada skor
    // langsung — scene menjatuhkan LOOT/uang (awardKill -> campaignAwardKill) yang
    // harus dipungut player untuk jadi uang belanja shop (ala Alien Shooter).
    if (activeScene.awardKill) activeScene.awardKill(z);
    else addScore(robotScore(z));

    const p = z.mesh.position, scl = z.scl || 1;
    const dirx = opts.dirx != null ? opts.dirx : (Math.random() - 0.5);
    const dirz = opts.dirz != null ? opts.dirz : (Math.random() - 0.5);
    const restY = (z.groundY || 0) + 0.3;
    const bodyY = p.y + 7 * scl;   // sekitar dada
    playSFX(opts.cause === 'explosion' ? sfxRobotShatter : opts.cause === 'melee' ? sfxRobotSliced : sfxRobotDeath,
        0.7, p, 1.08 / Math.sqrt(scl));

    if (opts.cause === 'explosion') {
        // HANCUR TOTAL: cairan COOLANT hijau menyembur ke SEGALA arah + berlapis,
        // anggota mesin TERBANG, serpihan logam ekstra berhamburan, genangan
        // coolant TERCECER di sekitar.
        spawnBloodBurst(p.x, bodyY, p.z, dirx, dirz, 34, 2.0, 6.283);       // 360° deras
        spawnBloodBurst(p.x, p.y + 3 * scl, p.z, dirx, dirz, 18, 1.2, 6.283); // lapisan rendah menyebar
        gibRobot(z.rig, z.mesh, 'heavy', dirx, dirz, restY);              // anggota mesin lepas
        spawnGibs(p.x, bodyY, p.z, 10, dirx, dirz, 1.8, 0x3d444c, restY);  // + serpihan logam ekstra
        spawnCorpse(z.mesh, z.rig, { dirx, dirz, dur: 1.2, fast: true });
        // genangan coolant TERCECER di sekitar titik ledak (bukan cuma satu di tengah)
        spawnBloodDecal(p.x, p.z, 4 + Math.random() * 3, undefined, restY - 0.3);
        for (let d = 0; d < 8; d++) {
            const a = Math.random() * 6.283, r = (2 + Math.random() * 15) * scl;
            spawnBloodDecal(p.x + Math.cos(a) * r, p.z + Math.sin(a) * r,
                1.8 + Math.random() * 3, undefined, restY - 0.3);
        }
    } else if (opts.cause === 'melee') {
        // TEBASAN PEDANG (2026-07-13): robot TERBELAH DUA di pinggang — separuh
        // atas terlempar berputar searah sabetan (meneteskan coolant selama
        // melayang), separuh bawah BERDIRI sesaat (stump menyembur) lalu lemas
        // roboh. Kedua penampang diberi cakram tepi-potong menyala (bekas
        // sayatan panas). Tanpa gibRobot — kedua paruh mempertahankan semua
        // anggota tubuhnya; hanya serpihan kecil dari penampang.
        const cutY = p.y + 6.35 * scl;   // tinggi pinggang dunia (bidang potong)
        spawnBloodBurst(p.x, cutY, p.z, dirx, dirz, 14, 1.4, 2.6);     // semburan kipas searah tebasan
        spawnBloodBurst(p.x, cutY, p.z, dirx, dirz, 8, 0.8, 6.283);    // cincin rendah 360°
        spawnGibs(p.x, cutY, p.z, 2, dirx, dirz, 0.8, 0x3d444c, restY); // serpihan logam dari penampang
        bisectCorpse(z.mesh, z.rig, { dirx, dirz, restY });
        spawnBloodDecal(p.x, p.z, 3.5 + Math.random() * 2, undefined, restY - 0.3);
    } else {
        spawnBloodBurst(p.x, bodyY, p.z, dirx, dirz, 9, 1.0);          // muncratan coolant
        gibRobot(z.rig, z.mesh, 'light', dirx, dirz, restY);          // kadang satu anggota lepas
        spawnCorpse(z.mesh, z.rig, { dirx, dirz });
        spawnBloodDecal(p.x, p.z, 3 + Math.random() * 2, undefined, restY - 0.3);   // genangan di titik mati
    }
}

// Proses ledakan yang antre: visual+kill robot sekitar (explodeAt). Peluru
// Grenade Launcher friendly (hurtPlayer=false). killRobot di dalam explodeAt bisa
// menambah antrean lagi (ledakan berantai) — loop while menuntaskannya. (Cabang
// hurtPlayer kini tak terpakai — satu-satunya pemakainya, exploder, dihapus.)
function processPendingBooms() {
    while (pendingBooms.length) {
        const b = pendingBooms.shift();
        explodeAt(b.pos, b.r, b.dmg, b.sfx);
        if (b.hurtPlayer && !dodgeInvuln && player.hp > 0) {   // i-frame dodge / sudah tumbang: ledakan meleset
            const d = Math.hypot(b.pos.x - camera.position.x, b.pos.z - camera.position.z);
            if (d < b.r) {
                hurtSound();
                damagePlayerHp(b.playerDmg);   // lewat ARMOR (godMode ditangani di dalam)
                // DARAH MERAH player terlempar keluar dari pusat ledakan
                spawnBloodBurst(camera.position.x, camera.position.y - 3, camera.position.z,
                    camera.position.x - b.pos.x, camera.position.z - b.pos.z,
                    8, 1.0, 1.8, PLAYER_BLOOD_HEX);
                updateUI();
                flashDamage();
                showHitDir(attackerAngle(b.pos.x, b.pos.z));
                // sekuens kematian (roboh menjauhi ledakan); antrean boom tetap dituntaskan
                if (player.hp <= 0)
                    startPlayerDeath(camera.position.x - b.pos.x, camera.position.z - b.pos.z);
            }
        }
    }
}

// ===== Serangan JARAK JAUH (kelas B & A, 2026-07-12) =====
// Robot penembak melepas satu peluru ke arah player. Peluru = entitas TERPISAH
// (enemyBullets) yang MELUKAI player (bukan robot). Mesh pakai GEO.bullet bersama
// + MAT.enemyBullet (merah-oranye). Dipanggil dari updateRobots saat robot ranged
// dalam jangkauan + fire cooldown habis; peluru diblok dinding via bulletBlocked.
const _ebDir = new THREE.Vector3();
const _ebPos = new THREE.Vector3();
export const PLAYER_BLOOD_HEX = 0xb51a1a;   // darah MERAH player (percikan saat player kena)
// tx/ty/tz opsional = titik sasaran (default: player). monasDmg opsional =
// peluru DITUJUKAN ke Monas — saat terblokir dinding/Monas ia memanggil hook
// scene `enemyBulletHitMonas(dmg, pos)` (survival: damageMonas). Peluru spawn
// dari UJUNG LARAS senapan robot (rig.muzzle) bila ada — fallback dada.
export function fireRobotBullet(z, tx, ty, tz, monasDmg = 0) {
    // Kelas A menembak BERGANTIAN kiri/kanan (toggle z.fireSide; delay antar
    // tembakan tetap fireDelaySec — hanya larasnya yang berganti). B/lainnya
    // selalu laras kanan.
    let mz = z.rig && z.rig.muzzle;
    let side = 1;
    if (z.kind === 'A' && z.rig && z.rig.muzzleL) {
        z.fireSide = -(z.fireSide || 1);
        if (z.fireSide < 0) { mz = z.rig.muzzleL; side = -1; }
    }
    if (mz) mz.getWorldPosition(_ebPos);
    else _ebPos.set(z.mesh.position.x, z.mesh.position.y + 8 * (z.scl || 1), z.mesh.position.z);
    const gx = tx != null ? tx : camera.position.x;
    const gz = tz != null ? tz : camera.position.z;
    const dx = gx - _ebPos.x, dz = gz - _ebPos.z;
    const d = Math.hypot(dx, dz) || 1;
    // BOLT PLASMA (2026-08-28): dulu `scale.setScalar(1.05)` = bola ~1,7 unit
    // yang tak terlihat dari kamera oblique. Kini coretan panjang + selubung
    // pijar dari pabrik bersama makeEnemyBulletMesh (core/state.js), diputar
    // searah terbangnya. Murni visual — hit test tetap titik pusat vs player.radius.
    const m = makeEnemyBulletMesh(dx / d, dz / d);
    m.position.copy(_ebPos);
    const b = {
        mesh: m, dir: _ebDir.set(dx / d, 0, dz / d).clone(),
        speed: z.bulletSpeed, life: CFG.robot.rangedBulletLife, dmg: z.attack, monasDmg,
        px: _ebPos.x, py: _ebPos.y, pz: _ebPos.z
    };
    scene.add(m);
    // PELURU TIDAK BOLEH LAHIR DI BALIK PINTU TERTUTUP (2026-08-11):
    // bila robot menempel kusen, ujung laras dapat sudah melewati bidang daun
    // pada frame spawn. Pemeriksaan per-frame baru dimulai setelah peluru
    // bergerak, sehingga segmen pertama bisa luput. Uji titik laras dan ruas
    // badan->laras sekarang juga memakai hook scene yang sama; ini mencakup
    // pintu stasiun Stage 5 serta kedua set pintu Stage 6.
    const muzzleBlocked = activeScene.bulletBlocked(b);
    const bodyToMuzzleBlocked = z.mesh?.position && activeScene.bulletBlocked({
        ...b, px: z.mesh.position.x, pz: z.mesh.position.z,
    });
    if (muzzleBlocked || bodyToMuzzleBlocked) scene.remove(m);
    else enemyBullets.push(b);
    // Kelas B = baut plasma ringan, kelas A = laras ganda berat.
    playSFX(z.kind === 'A' ? sfxRobotShotHeavy : sfxRobotShot, 0.6, _ebPos);
    // RECOIL: hentakan laras NAIK sesaat pada lengan yang menembak
    // (animateRobotRig) — BUKAN lagi overlay cakar (dulu tampak "mencakar ke bawah").
    z.recoilT = RECOIL_T;
    z.recoilSide = side;
    // KILAT MONCONG (2026-07-27): dulu tak ada sama sekali — bola plasma muncul
    // dari udara. Pool tetap di effects.js (TANPA PointLight: jumlah lampu wajib
    // konstan), ditaruh di titik dunia moncong yang meletus & diputar ke arah
    // tembak. Kelas A (dua laras besar) berkilat lebih besar dari B.
    // Kilat DIBESARKAN 2026-08-28 (5,2/4,0 -> 7,6/6,0) bersama pembesaran bolt:
    // "tembakan"-nya sendiri harus terbaca sebagai letusan dari jarak kamera.
    spawnMuzzleFlash(_ebPos.x, _ebPos.y, _ebPos.z, Math.atan2(dx / d, dz / d),
        (z.kind === 'A' ? 7.6 : 6.0) * (z.scl || 1));
}

// Gerak & hit peluru MUSUH -> player. Sweep segmen (anti-tunnel peluru cepat);
// i-frame dodge & god-mode = peluru MELESET (lenyap tanpa damage). Diblok
// dinding/Monas via activeScene.bulletBlocked (robot tak bisa nembak tembus tembok).
// PELURU MUSUH TANPA ROBOT (2026-08-09): dipakai senjata kendaraan/boss yang
// BUKAN anggota array `robots` — MG lokomotif mini-boss Stage 5. Memakai
// geometri + material peluru robot yang SAMA (sudah dipanaskan preload), jadi
// tidak ada shader baru yang lahir di tengah permainan. Arah diambil dari titik
// sasaran EKSPLISIT, bukan dari posisi player saat ini: MG lokomotif memang
// menembak lurus ke titik yang sudah dikunci.
export function spawnTurretBullet(x, y, z, tx, tz, speed, dmg) {
    const dx = tx - x, dz = tz - z, d = Math.hypot(dx, dz) || 1;
    const m = makeEnemyBulletMesh(dx / d, dz / d);
    m.position.set(x, y, z);
    scene.add(m);
    enemyBullets.push({
        mesh: m, dir: new THREE.Vector3(dx / d, 0, dz / d),
        speed, life: CFG.robot.rangedBulletLife, dmg, monasDmg: 0,
        px: x, py: y, pz: z,
    });
    playSFX(sfxTurretShot, 0.6, m.position);
    spawnMuzzleFlash(x, y, z, Math.atan2(dx / d, dz / d), 6.9);
    return m;
}

export function updateEnemyBullets(dt, step) {
    const hitR2 = player.radius * player.radius;
    for (let i = enemyBullets.length - 1; i >= 0; i--) {
        const b = enemyBullets[i];
        b.px = b.mesh.position.x; b.pz = b.mesh.position.z;
        b.mesh.position.addScaledVector(b.dir, b.speed * step);
        b.life -= step;
        // Kena player? (segmen prev->kini diproyeksikan ke xz, sama spt peluru player)
        if (segPointDist2(b.px, 0, b.pz, b.mesh.position.x, 0, b.mesh.position.z,
            camera.position.x, 0, camera.position.z) < hitR2) {
            // i-frame dodge / player sudah tumbang: peluru MELESET (lenyap tanpa efek).
            if (dodgeInvuln || player.hp <= 0) {
                scene.remove(b.mesh); enemyBullets.splice(i, 1);
                continue;
            }
            // KENA: darah + flash SELALU tampil — konsisten dgn cakar/ledakan;
            // god-mode hanya membatalkan pengurangan HP-nya, BUKAN efek visualnya
            // (dulu seluruh blok di dalam !godMode -> kena peluru tak berdarah).
            hurtSound();
            damagePlayerHp(Math.max(1, b.dmg));   // lewat ARMOR (godMode ditangani di dalam)
            // DARAH MERAH player muncrat searah peluru (beda dari coolant hijau robot)
            spawnBloodBurst(camera.position.x, camera.position.y - 3, camera.position.z,
                b.dir.x, b.dir.z, 10, 1.15, 1.7, PLAYER_BLOOD_HEX);
            updateUI();
            flashDamage();
            showHitDir(attackerAngle(b.px, b.pz));
            scene.remove(b.mesh); enemyBullets.splice(i, 1);
            // HP habis -> sekuens kematian (roboh searah peluru + jeda) — GAME OVER menyusul.
            if (player.hp <= 0) startPlayerDeath(b.dir.x, b.dir.z);
            continue;
        }
        if (b.life <= 0 || activeScene.bulletBlocked(b)) {
            // Peluru bertarget MONAS yang menabrak siluet Monas/dinding -> serahkan
            // damage ke scene (survival: damageMonas + percikan). Habis-umur di
            // udara kosong tidak merusak apa pun.
            // `monasDmg` = muatan damage untuk SEBUAH STRUKTUR (Monas survival,
            // pompa/pesawat Stage 9): dibayarkan hanya bila peluru benar-benar
            // TERBLOKIR — habis umur di udara kosong tidak merusak apa pun.
            if (b.monasDmg && b.life > 0) {
                const hitStructure = activeScene.enemyBulletHitMonas
                    || activeScene.enemyBulletHitStructure;
                if (hitStructure) hitStructure.call(activeScene, b.monasDmg, b.mesh.position);
            }
            scene.remove(b.mesh); enemyBullets.splice(i, 1);
        }
    }
}

// --- Loop robot bersama: AI gerak per scene -> serang (cakar/tembak) -> rig -> hit peluru ---
export function updateRobots(dt, step) {
    for (let i = robots.length - 1; i >= 0; i--) {
        const z = robots[i];

        // ===== SELEBRASI KEMENANGAN (2026-07-12): selama sekuens kematian
        // player ATAU saat Monas runtuh (hook scene `robotsCelebrate`, survival
        // 2026-07-13), SEMUA robot berhenti menyerang & bersorak (celebrateRobot)
        // — AI scene, serangan, dan rig normal dilewati. Robot campaign yang
        // masih 'idle' (dorman) tetap diam. Peluru player yang masih melayang
        // tetap diuji di bawah (adil sampai detik terakhir). =====
        if (isPlayerDying() || (activeScene.robotsCelebrate && activeScene.robotsCelebrate())) {
            if (z.state !== 'idle') celebrateRobot(z, dt);
        } else {
            // Gerak/aktivasi milik scene aktif. Kontrak hasil:
            //   skip      = jauh & diam (campaign) -> lewati animasi & hit test
            //   chaseDist = jarak 2D ke player BILA cabang kejar berjalan frame ini
            const res = activeScene.robotAI(z, dt, step) || {};
            // melihat player untuk pertama kali: sinyal pendek
            if (z.state === 'chasing' && z.heard === 'idle') playSFX(sfxRobotAlert, 0.7, z.mesh.position, 1.12 / Math.sqrt(z.scl || 1));
            z.heard = z.state;
            if (res.skip) continue;

            // ===== Ticker ANCANG-ANCANG cakar (2026-07-13): jeda clawWindupSec
            // antara MULAI menyerang dan DAMAGE. Ditick di sini — bukan di cabang
            // serangan — supaya tetap jalan walau target robot berpindah di tengah
            // ancang-ancang (player keluar/masuk radius aggro). Habis -> SABETAN
            // (clawT utk animateRobotRig) + resolusi damage: jangkauan player
            // dicek ULANG dgn grace lunge (mundur/dodge selama ancang-ancang =
            // serangan LUPUT); gigitan Monas diserahkan ke hook scene
            // (monasGnawHit -> damageMonas). Swoosh berbunyi saat sabetan, bukan
            // saat ancang-ancang. =====
            if (z.windT > 0) {
                z.windT -= dt;
                if (z.windT <= 0) {
                    z.windT = 0;
                    z.clawT = CLAW_TIME;
                    playSFX(sfxRobotBite, 0.7, z.mesh.position, 1 / Math.sqrt(z.scl || 1));
                    if (z.windTarget === 'monas') {
                        if (activeScene.monasGnawHit) activeScene.monasGnawHit(z);
                    } else if (z.windTarget === 'structure') {
                        // Sabetan yang DITUJUKAN ke sebuah bangunan/kendaraan
                        // milik scene (Monas punya hook lamanya sendiri; ini
                        // bentuk umumnya — dipakai penyabot pompa/pesawat
                        // Stage 9). Damage-nya urusan scene, bukan player.
                        if (activeScene.robotStructureClaw) activeScene.robotStructureClaw(z);
                    } else if (!dodgeInvuln && player.hp > 0) {
                        // (god-mode: kebal tapi tetap flash spt semula — damagePlayerHp
                        // menangani godMode di dalam.)
                        const wdx = camera.position.x - z.mesh.position.x;
                        const wdz = camera.position.z - z.mesh.position.z;
                        const reach = player.radius + (CFG.robot.clawRange + (CFG.robot.clawStrikeGrace || 0))
                            * (z.reachMul || 1);
                        if (Math.hypot(wdx, wdz) < reach) {
                            hurtSound();
                            damagePlayerHp(z.clawDmg != null ? z.clawDmg : z.attack);   // lewat ARMOR
                            // DARAH MERAH player muncrat menjauhi si pencakar
                            spawnBloodBurst(camera.position.x, camera.position.y - 3, camera.position.z,
                                wdx, wdz, 7, 0.9, 1.6, PLAYER_BLOOD_HEX);
                            // ===== BENTURAN CAKAR TERASA (2026-07-27): sama seperti
                            // sabetan pedang player — HIT-STOP singkat + guncangan +
                            // percik logam di titik sentuh, supaya cakar yang mendarat
                            // punya BOBOT (dulu hanya kilat merah HUD). Hit-stop di sini
                            // lebih pendek dari milik player: robot memukul jauh lebih
                            // sering, jeda panjang akan terasa tersendat. =====
                            addHitStop(0.05, 0.12);
                            addCamShake(2.6);
                            const cx = camera.position.x - wdx * 0.35, cz = camera.position.z - wdz * 0.35;
                            const cy = camera.position.y - 3;
                            spawnGroundPuff(cx, cz, 0xffc27a, 2.8, cy);
                            spawnGibs(cx, cy, cz, 3, -wdx, -wdz, 0.7, 0x9aa1a8, cy - 8, 0x14171a);
                            updateUI();
                            flashDamage();
                            showHitDir(attackerAngle(z.mesh.position.x, z.mesh.position.z));
                            // HP habis -> sekuens kematian: roboh menjauhi pencakar
                            if (player.hp <= 0) {
                                startPlayerDeath(wdx, wdz);
                                return;
                            }
                        }
                    }
                }
            }

            // Serangan saat mengejar player. KELAS PENEMBAK (z.ranged, B/A): BERDIRI
            // di radius `z.range` (di-stop scene AI) lalu lepas peluru tiap
            // fireDelaySec — hanya bila garis pandang bebas (z.losOK dari scene AI;
            // peluru melukai player di updateEnemyBullets & diblok dinding).
            // KELAS MELEE (C/boss): sabetan cakar (damage z.clawDmg, jangkauan z.reachMul).
            if (res.chaseDist !== undefined && res.chaseDist !== null) {
                if (z.ranged) {
                    if (z.fireCd > 0) z.fireCd -= dt;
                    if (z.losOK !== false && res.chaseDist < (z.range || 70) && z.fireCd <= 0) {
                        z.fireCd = z.fireDelaySec;
                        fireRobotBullet(z);
                    }
                } else {
                    if (z.attackCd > 0) z.attackCd -= dt;
                    if (!(z.windT > 0) && res.chaseDist < player.radius + CFG.robot.clawRange * (z.reachMul || 1)
                        && z.attackCd <= 0) {
                        // MULAI ANCANG-ANCANG (2026-07-13): damage TIDAK langsung —
                        // jatuh clawWindupSec kemudian di ticker windup di atas.
                        // Cooldown dihitung dari SINI supaya irama serangan
                        // (1x/clawCooldownSec) tidak berubah, hanya tergeser.
                        z.attackCd = CFG.robot.clawCooldownSec;
                        z.windT = z.windDur = CFG.robot.clawWindupSec || 0.5;
                        z.windTarget = 'player';
                        playSFX(sfxRobotWindup, 0.7, z.mesh.position, 1 / Math.sqrt(z.scl || 1));
                        z.clawSide = -z.clawSide;      // lengan bergantian kiri/kanan
                    }
                }
            }

            animateRobotRig(z, dt);   // jalan/lompat prosedural
        }

        // Tabrakan peluru (berlaku saat melompat, idle, maupun mengejar): sweep
        // SEGMEN posisi-lalu -> posisi-kini (anti tembus point-blank / fps rendah).
        // TOP-DOWN: hit test HORIZONTAL (bidang xz, y diabaikan) — bidik hanya
        // menyamping & semua entitas menapak tanah; kalau y dipakai, hitbox pendek
        // (robot ber-skala kecil, pusat rendah) lolos DI BAWAH lintasan peluru
        // setinggi laras dan mustahil ditembak dari depan. Damage per peluru dibawa
        // b.damage (rifle/pistol/shotgun beda). Radius diskalakan z.scl (kelas B/A/boss).
        // `z.invuln` (2026-08-09): robot yang ADA di dunia tapi belum boleh
        // dilukai — dipakai robot gerbong kereta musuh yang sudah berdiri siap
        // di dalam peti bajanya sementara ramp-nya belum terbuka penuh. Dijaga
        // di SEMUA jalur damage (peluru di sini, ledakan di effects.explodeAt,
        // melee di weapons.doMeleeHit); `skip` saja tidak cukup karena ledakan
        // mengiterasi `robots` sendiri di luar loop ini.
        const scl = z.scl || 1;
        const hitR = (z.isModel ? CFG.robot.bodyHitRadius : 4.5) * scl;
        const hitY = z.mesh.position.y + (z.isModel ? 6 : 0) * scl;   // tinggi percikan darah (visual)
        for (let j = bullets.length - 1; !z.invuln && j >= 0; j--) {
            const b = bullets[j];
            const bx = b.mesh.position.x, bz = b.mesh.position.z;
            if (segPointDist2(b.px, 0, b.pz, bx, 0, bz,
                z.mesh.position.x, 0, z.mesh.position.z) < hitR * hitR) {
                // MUSIK BATTLE (2026-07-19, permintaan user): menyala saat player
                // BERHASIL MENEMBAK robot pertama kali di stage (idempoten, guard murah).
                startBattleMusic();
                // Peluru Grenade Launcher: MELEDAK saat kena robot (AoE, bukan hit
                // tunggal). Antre boom (explodeAt di sini = splice reentrant robots)
                // -> diproses processPendingBooms setelah loop. friendly (tak lukai player).
                if (b.explosive) {
                    queueBoom(b.mesh.position.x, b.mesh.position.y, b.mesh.position.z, b.explodeR, false, 0, b.damage, b.boomSfx);
                    scene.remove(b.mesh); bullets.splice(j, 1);
                    continue;
                }
                const base = (b.damage != null ? b.damage : CFG.weapons.bulletDamage) * (player.dmgMul || 1);
                stats.hits++;
                z.hp -= Math.max(1, base - (z.armor || 0));   // armor = pengurang damage rata (0 utk semua kelas saat ini)
                // Semburan darah di titik tumbuk = titik terdekat lintasan peluru
                // (xz) ke pusat robot, pada ketinggian badan hitY — muncrat searah peluru.
                const abx = bx - b.px, abz = bz - b.pz;
                const al2 = abx * abx + abz * abz;
                const at = al2 > 0 ? clamp(((z.mesh.position.x - b.px) * abx
                    + (z.mesh.position.z - b.pz) * abz) / al2, 0, 1) : 0;
                spawnBloodBurst(b.px + abx * at, hitY, b.pz + abz * at, b.dir.x, b.dir.z, 3, 0.6);
                playSFX(sfxHitMetal, 0.7, z.mesh.position);
                // AREA OF DAMAGE peluru biasa (2026-08-16): robot LAIN dalam
                // radius splash ikut terluka dari TITIK TUMBUK yang sama.
                // Diantre (lihat pendingSplash) — mematikan robot di sini =
                // splice indeks yang sedang diiterasi loop luar.
                queueBulletSplash(b.px + abx * at, hitY, b.pz + abz * at, base, z);
                scene.remove(b.mesh);
                bullets.splice(j, 1);
                crosshair.classList.add('hit');
                setTimeout(() => crosshair.classList.remove('hit'), 80);
                if (z.state === 'idle') { z.state = 'chasing'; z.groundY = 0; }   // tertembak = terbangun

                if (z.hp <= 0) { spawnDrop(z.mesh.position); killRobot(i); updateUI(); break; }
            }
        }
    }

    // Ledakan yang antre (peluru Grenade Launcher yang kena robot frame ini) —
    // diproses DI LUAR loop utama; lihat komentar pendingBooms.
    processPendingBooms();
    // Splash peluru biasa (radius 1 m) — alasan antre yang sama dgn boom.
    processPendingSplash();

    // Pemisahan robot-robot: cegah menumpuk di satu titik (setelah semua gerak).
    separateRobots();
}

// ===== Pemisahan robot-robot (2026-07-16, permintaan user) =====
// Cegah robot menumpuk di satu titik. Tiap pasang robot yang badannya tumpang-
// tindih (jarak pusat < jumlah radius separasi = separationRadius×skala) didorong
// saling menjauh sepanjang garis penghubung, sebesar `separationRelax` × overlap
// (relaksasi < 1 = konvergen halus beberapa frame, tak jitter). Robot 'idle'
// (dorman campaign) = JANGKAR: tak digeser (jaga penempatan) tapi tetap mendorong
// yang lain; dua idle dilewati. Robot 'jumping' (lompat pagar) dilewati.
// EFEK ALAMI: saat player dikepung kelas C, robot yang tak kebagian tempat
// terdorong keluar cincin terdepan & MENUNGGU di belakang (tak sampai jangkauan
// cakar). O(n²) tapi n ≤ ~44 -> murah. Hanya menggeser mesh.position (root);
// rig relatif tak terpengaruh. Tanpa jepit dinding (sama seperti gerak robot yang
// mengandalkan pathfinding) — dorongan kecil, frame berikut ditarik balik AI.
export function separateRobots() {
    const n = robots.length;
    if (n < 2) return;
    const base = CFG.robot.separationRadius || 5.5;
    const relax = CFG.robot.separationRelax != null ? CFG.robot.separationRelax : 0.5;
    // Simpan posisi valid PRA-separasi (scene AI sudah men-clamp robot ke area
    // sah frame ini) → dipakai clampRobot sbg titik jatuh-balik supaya dorongan
    // separasi tak menyangkutkan robot ke dalam dinding (bug 2026-07-16).
    for (let i = 0; i < n; i++) {
        const z = robots[i];
        z._sepOX = z.mesh.position.x; z._sepOZ = z.mesh.position.z;
    }
    for (let i = 0; i < n; i++) {
        const a = robots[i];
        if (a.state === 'jumping' || a.mounted) continue;
        const ap = a.mesh.position, ra = base * (a.scl || 1), aFixed = a.state === 'idle';
        for (let j = i + 1; j < n; j++) {
            const b = robots[j];
            if (b.state === 'jumping' || b.mounted) continue;
            const bFixed = b.state === 'idle';
            if (aFixed && bFixed) continue;   // dua idle: jangan usik penempatan campaign
            const bp = b.mesh.position;
            let dx = bp.x - ap.x, dz = bp.z - ap.z;
            const minD = ra + base * (b.scl || 1);
            let d2 = dx * dx + dz * dz;
            if (d2 >= minD * minD) continue;
            let d = Math.sqrt(d2);
            if (d < 1e-4) {                   // tepat menumpuk -> arah dorong acak
                const ang = Math.random() * Math.PI * 2;
                dx = Math.cos(ang); dz = Math.sin(ang); d = 1;
            }
            const push = (minD - d) * relax, nx = dx / d, nz = dz / d;
            if (aFixed) { bp.x += nx * push; bp.z += nz * push; }          // a jangkar
            else if (bFixed) { ap.x -= nx * push; ap.z -= nz * push; }     // b jangkar
            else {                                                          // dua-duanya geser separuh
                const h = push * 0.5;
                ap.x -= nx * h; ap.z -= nz * h;
                bp.x += nx * h; bp.z += nz * h;
            }
        }
    }
    // Jepit setiap robot yang bergeser kembali ke area boleh-jalan (hug-slide dari
    // posisi valid pra-separasi) supaya tak nyangkut/tembus dinding. Hook scene:
    // survival = pagar+Monas+pohon; campaign = furnitur+grid boleh-jalan.
    if (activeScene.clampRobot) {
        for (let i = 0; i < n; i++) {
            const z = robots[i];
            if (z.state === 'jumping' || z.state === 'idle' || z.mounted) continue;   // mounted mengikuti anchor kendaraan
            if (z.mesh.position.x !== z._sepOX || z.mesh.position.z !== z._sepOZ)
                activeScene.clampRobot(z, z._sepOX, z._sepOZ);
        }
    }
}
