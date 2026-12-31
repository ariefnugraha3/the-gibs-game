// SFX: katalog bunyi + volume + musik. SELALU putar lewat playSFX()/hum().
// Semua SFX DISINTESIS (src/audio/), tanpa satu pun berkas audio; yang tetap berupa
// mp3 hanyalah empat lagu latar.
import { activeScene } from '../core/sceneManager.js';
import { play, playLoop, primeSounds, silentVoice, hum as humLoop } from '../audio/engine.js';

// reach = jarak (unit) saat kerasnya tinggal separuh; gap = jeda minimum bunyi
// yang sama; jit = acak nada; send = porsi gema ruangan.
const synth = (id, o = {}) => ({ id, src: 'synth:' + id, ...o });
const gun = (id, o) => synth('gun.' + id, { reach: 210, ...o });
const boom = (id, o) => synth('boom.' + id, { reach: 400, gap: 0.045, ...o });
const bot = (id, o) => synth('robot.' + id, { reach: 120, ...o });
const ui = (id, o) => synth('ui.' + id, { send: 0, jit: 0, ...o });
const body = (id, o) => synth('ui.' + id, { reach: 120, ...o });
const motor = (id, o) => synth('engine.' + id, { reach: 150, ...o });

// ----- senjata pemain: tiap senjata dan bentuk Charlie-nya punya letusan sendiri -----
export const sfxPistol = gun('pistol'), sfxPistolHeavy = gun('pistol3');
export const sfxShoot = gun('rifle', { gap: 0.02 }), sfxGatling = gun('rifle3', { gap: 0.02 });
export const sfxShotgun = gun('shotgun'), sfxShotgunHeavy = gun('shotgun3');
export const sfxLauncherShot = gun('launcher'), sfxRocketShot = gun('rocket');
export const sfxEmpty = gun('dry', { send: 0.4 });
export const sfxShell = gun('shell', { gap: 0.05, jit: 0.08 }), sfxShellBig = gun('shellBig', { gap: 0.08, jit: 0.08 });
export const sfxMeleeSwing = gun('slash'), sfxMeleeHit = gun('slashHit');
export const SHOT_SFX = { pistol: [sfxPistol, sfxPistolHeavy], rifle: [sfxShoot, sfxGatling], shotgun: [sfxShotgun, sfxShotgunHeavy], launcher: [sfxLauncherShot, sfxRocketShot] };
export const DRAW_SFX = { pistol: gun('drawPistol'), rifle: gun('drawRifle'), shotgun: gun('drawShotgun'), launcher: gun('drawLauncher') };
// ----- senjata musuh -----
export const sfxRobotShot = gun('boltB', { reach: 170 }), sfxRobotShotHeavy = gun('boltA', { reach: 210 });
export const sfxTurretShot = gun('turret'), sfxTankMG = gun('heavyMG'), sfxChainMG = gun('chainMG', { gap: 0.09 });
export const sfxTankCannon = gun('cannon', { reach: 420 }), sfxGunshipCannon = gun('gunshipCannon', { reach: 380 }), sfxEnergyCannon = gun('energyCannon', { reach: 400 });
export const sfxTankMortar = gun('mortar', { reach: 360 }), sfxTankIncoming = gun('incoming', { reach: 330 });
export const sfxMissile = gun('missile', { reach: 300 }), sfxRail = gun('rail', { reach: 300 }), sfxEnergySlash = gun('energySlash', { reach: 260 });
export const sfxJetGun = gun('jetGun', { send: 0 }), sfxOrb = gun('orb', { gap: 0.05, send: 0 });
// ----- ledakan & benturan -----
export const sfxExplode = boom('grenade'), sfxRocketExplode = boom('rocketBlast'), sfxBarrelExplode = boom('barrel');
export const sfxTankBlast = boom('shell'), sfxVehicleExplode = boom('vehicle'), sfxTankExplode = boom('mega', { reach: 700, gap: 0.12 });
export const sfxAirPop = boom('air', { send: 0 }), sfxBomb = boom('bomb', { send: 0 });
export const sfxCollapse = boom('collapse'), sfxSlam = boom('slam');
export const sfxCrateBreak = boom('crate', { reach: 160 });
export const sfxHitConcrete = boom('hitConcrete', { reach: 110, gap: 0.05, jit: 0.1 }), sfxHitMetal = boom('hitMetal', { reach: 150, gap: 0.04, jit: 0.08 });
// ----- robot -----
export const ROBOT_STEP_SFX = { C: bot('stepC', { jit: 0.08 }), B: bot('stepB', { jit: 0.08 }), A: bot('stepA', { jit: 0.07, reach: 150 }) };
export const sfxStomp = bot('stompHeavy', { reach: 320, jit: 0.06 }), sfxLanding = bot('landing', { reach: 420 });
export const sfxRobotAlert = bot('alert', { gap: 0.35, jit: 0.1 }), sfxRobotWindup = bot('windup'), sfxRobotBite = bot('claw');
export const sfxRobotDeath = bot('death', { gap: 0.06, jit: 0.1, reach: 170 }), sfxRobotShatter = bot('shatter', { gap: 0.09, jit: 0.1, reach: 170 }), sfxRobotSliced = bot('sliced');
export const sfxRobotSpawn = bot('spawn', { gap: 0.12, reach: 190 }), sfxClamp = bot('clamp', { reach: 230 }), sfxPowerUp = bot('powerUp', { reach: 230 });
export const sfxRoar = bot('roar', { reach: 500 }), sfxZap = bot('zap', { reach: 190, gap: 0.08 });
// ----- tubuh pemain -----
export const STEP_SFX = Object.fromEntries(['Concrete', 'Asphalt', 'Grass', 'Dirt', 'Metal'].map(k => [k.toLowerCase(), body('step' + k, { jit: 0.07 })]));
export const sfxFootstep = STEP_SFX.concrete;
export const sfxRoll = body('roll'), sfxLand = body('land'), sfxHit = body('hurt', { gap: 0.3, jit: 0.05 }), sfxArmorHit = body('armorHit', { gap: 0.06 }), sfxArmorBreak = body('armorBreak');
export const sfxDeathHit = body('deathHit', { jit: 0 }), sfxDeathVoice = body('deathVoice'), sfxBodyFall = body('bodyFall');
export const sfxHeal = ui('heal'), sfxPickup = ui('coin', { gap: 0.05 }), sfxAmmo = ui('ammo'), sfxMedkit = ui('medkit'), sfxBombPickup = ui('bombPickup');
// ----- antarmuka & puzzle -----
export const sfxPurchase = ui('purchase'), sfxHover = ui('uiHover', { gap: 0.05 }), sfxClick = ui('uiClick'), sfxBack = ui('uiBack');
export const sfxSwitch = ui('tile', { jit: 0.02 }), sfxLink = ui('link'), sfxReject = ui('reject'), sfxSuccess = ui('success'), sfxAlarm = ui('alarm'), sfxRadio = ui('radioOn', { gap: 0.4 });
// ----- layar akhir: jantung, papan baja, lampu, angka laporan -----
export const sfxHeart = ui('heart'), sfxFlatline = ui('flatline'), sfxSignDrop = ui('signDrop'), sfxSignOn = ui('signOn'), sfxSignDead = ui('signDead'), sfxLampOn = ui('lampOn'), sfxTally = ui('tally', { gap: 0.05, jit: 0.05 });
// ----- mesin sekali putar -----
export const sfxGenStart = body('genStart', { reach: 200, jit: 0 }), sfxTurbineStart = body('turbineStart', { reach: 260, jit: 0 });
export const sfxAirBrake = body('airBrake', { reach: 200 }), sfxRamp = body('ramp', { reach: 240 }), sfxHorn = body('horn', { reach: 600, jit: 0 });
// SATU pasang bunyi pintu dipakai SELURUH pintu di stage mana pun. Pemicunya
// terpusat di `campaign/utility/doors.js` -> playDoorSFX.
export const sfxDoorOpen = body('doorOpen', { reach: 160 }), sfxDoorClose = body('doorClose', { reach: 160 });

// ----- mesin menyala (dipanggil tiap frame lewat hum) -----
export const engGenerator = motor('generator', { reach: 90 }), engTankIdle = motor('tankIdle', { reach: 260 }), engTankMove = motor('tankMove', { reach: 320 }), engTurret = motor('turret'), engGatling = motor('gatlingSpin');
export const engLtv = motor('ltv'), engPickup = motor('pickup', { reach: 170 }), engTruck = motor('truck', { reach: 200 }), engChassis = motor('chassis', { reach: 320 });
export const engTrain = motor('train'), engLoco = motor('loco', { reach: 260 }), engHeli = motor('heli', { reach: 260 }), engGunship = motor('gunship', { reach: 300 });
export const engFanIdle = motor('fanIdle', { reach: 170 }), engFanThrust = motor('fanThrust', { reach: 420 }), engJet = motor('jet'), engBomber = motor('bomber', { reach: 600 }), engGaruda = motor('garuda', { reach: 280 }), engDrone = motor('drone', { reach: 260 });
export const engPump = motor('pump', { reach: 110 }), engFabricator = motor('fabricator', { reach: 100 }), engLift = motor('elevator', { reach: 90 }), engHydraulic = motor('hydraulic', { reach: 170 });
export const engWarden = motor('warden', { reach: 220 }), engWhirl = motor('whirl', { reach: 260 }), engReactor = motor('reactor', { reach: 260 }), engElectric = motor('electric', { reach: 150 }), engFire = motor('fire', { reach: 110 });
export const AIR = Object.fromEntries(['Interior', 'Server', 'City', 'Wind', 'Forest', 'Port', 'Rain'].map(k => [k.toLowerCase(), motor('air' + k)]));

// ----- MUSIK LATAR (DIROMBAK 2026-07-19, permintaan user): 3 KONTEKS -----
// 1. MENU  (bg-music-main-menu): menyala di main menu. Untuk Campaign BARU,
//    musik diteruskan sepanjang loading + prolog dan baru berhenti pada frame
//    live pertama intro heli. Continue/Survival berhenti saat mode dipilih.
// 2. BATTLE (bg-music-in-game / -2, dipilih ACAK tiap mulai): TIDAK menyala
//    saat stage dimulai — baru menyala saat player BERHASIL MENEMBAK robot
//    pertama kali (trigger di robots.js, idempoten); BERHENTI saat stage
//    berakhir: masuk shop antar-stage campaign (beginStageTransition), game
//    over / restart (gameOver/resetGame), lompat stage (campaignJumpToStage).
//    Survival: terus menyala lintas wave + shop lapangan, berhenti hanya saat
//    game over / kembali ke menu (reload = audio mati sendiri).
// 3. BOSS  (bg-music-boss-fight): menyala saat DUEL tank dimulai (akhir
//    cutscene tankBossIntro), berhenti saat boss tumbang (stage4.onBossDown).
// Menu jeda in-game & shop survival DIBIARKAN menyala (overlay gameplay).
// ----- VOLUME (revisi 2026-07-19, permintaan user — slider Settings 0..1
// ABSOLUT): `musicVol` = volume nyata semua track musik (DEFAULT 0.8);
// `sfxVol` = volume nyata SFX standar (DEFAULT 1.0) — panggilan
// playSFX/playLoopSFX dgn vol khusus (heli 0.55, falloff, dst.) diskalakan
// relatif `SFX_BASE` 0.7 (mix bawaan antar-klip) agar keseimbangannya
// terjaga, di-clamp <= 1. Slider penuh = volume 1.0 utk keduanya. Disimpan
// localStorage ('gibsMusicVol' / 'gibsSfxVol') dan diterapkan LIVE ke musik. -----
const SFX_BASE = 0.7;
let musicVol = 0.8, sfxVol = 1;
try {
    const mv = parseFloat(localStorage.getItem('gibsMusicVol'));
    if (!isNaN(mv)) musicVol = Math.max(0, Math.min(1, mv));
    const sv = parseFloat(localStorage.getItem('gibsSfxVol'));
    if (!isNaN(sv)) sfxVol = Math.max(0, Math.min(1, sv));
} catch (e) { /* localStorage tak tersedia: pakai default */ }
export const getMusicVolume = () => musicVol;
export const getSFXVolume = () => sfxVol;
export const getSFXScale = () => sfxVol / SFX_BASE;   // utk penulisan volume manual (fade heli intro)
export function setMusicVolume(v) {
    musicVol = Math.max(0, Math.min(1, v));
    try { localStorage.setItem('gibsMusicVol', String(musicVol)); } catch (e) { }
    for (const m of [bgMusic, bgMusicAlt, bgMusicMenu, bgMusicBoss]) m.volume = musicVol;
}
export function setSFXVolume(v) {
    sfxVol = Math.max(0, Math.min(1, v));
    try { localStorage.setItem('gibsSfxVol', String(sfxVol)); } catch (e) { }
}

export const bgMusic = new Audio('assets/sounds/bg-music-in-game.mp3');       // battle track 1
export const bgMusicAlt = new Audio('assets/sounds/bg-music-in-game-2.mp3');  // battle track 2
export const bgMusicMenu = new Audio('assets/sounds/bg-music-main-menu.mp3');
export const bgMusicBoss = new Audio('assets/sounds/bg-music-boss-fight.mp3');
for (const m of [bgMusic, bgMusicAlt, bgMusicMenu, bgMusicBoss]) { m.loop = true; m.volume = musicVol; }

let curTrack = null;     // elemen Audio yang sedang menyala
let curName = null;      // 'menu' | 'battle' | 'boss' | null
let retryArmed = false;
function tryPlayMusic() {
    if (!curTrack) return;
    const p = curTrack.play();
    if (p && p.catch) p.catch(() => armMusicRetry());   // autoplay ditolak → tunggu gesture
}
function armMusicRetry() {
    if (retryArmed || typeof window === 'undefined') return;
    retryArmed = true;
    const retry = () => {
        window.removeEventListener('pointerdown', retry);
        window.removeEventListener('keydown', retry);
        retryArmed = false;
        if (curTrack) tryPlayMusic();
    };
    window.addEventListener('pointerdown', retry);
    window.addEventListener('keydown', retry);
}
// Ganti track: hentikan yang lama (rewind), mulai yang baru dari awal.
function playTrack(name, el) {
    if (curTrack === el) { curName = name; return; }
    if (curTrack) { try { curTrack.pause(); curTrack.currentTime = 0; curTrack.volume = musicVol; } catch (e) { } }
    curTrack = el; curName = name;
    // volume dipulihkan ke musicVol: track bisa saja tertinggal ter-DUCK oleh
    // sekuens kematian sebelumnya (duckMusic menulis .volume per elemen).
    try { curTrack.currentTime = 0; curTrack.volume = musicVol; } catch (e) { }
    tryPlayMusic();
}
// MENU: idempoten — dipanggil initMainMenu (autoplay mungkin ditolak sebelum
// gesture pertama → retry otomatis pada pointerdown/keydown pertama).
export function startMenuMusic() {
    if (curName === 'menu') return;
    playTrack('menu', bgMusicMenu);
}
// BATTLE: idempoten per nyala — dipanggil TIAP KALI peluru player mengenai
// robot (robots.js), jadi guard harus murah. Track dipilih ACAK di antara dua
// lagu in-game tiap kali mulai dari mati. TIDAK menimpa musik boss.
export function startBattleMusic() {
    if (activeScene?.allowBattleMusic === false) return;
    if (curName === 'battle' || curName === 'boss') return;
    playTrack('battle', Math.random() < 0.5 ? bgMusic : bgMusicAlt);
}
// BOSS: duel tank dimulai (akhir cutscene tankBossIntro).
export function startBossMusic() {
    if (curName === 'boss') return;
    playTrack('boss', bgMusicBoss);
}
// Hentikan musik apa pun yang menyala (stage berakhir / masuk shop campaign /
// game over / cutscene boss dimulai). startBattleMusic berikutnya menyala lagi.
export function stopMusic() {
    if (curTrack) { try { curTrack.pause(); curTrack.currentTime = 0; curTrack.volume = musicVol; } catch (e) { } }
    curTrack = null; curName = null;
}
// REDAM musik SEMENTARA tanpa menyentuh slider Settings (k = 1 normal, 0 senyap)
// — dipakai sekuens kematian player (core/deathCine.js) supaya lagu battle
// SURUT perlahan alih-alih terpotong mendadak. Volume elemen dipulihkan oleh
// playTrack/stopMusic, jadi tak ada sisa duck di run berikutnya.
export function duckMusic(k) {
    if (!curTrack) return;
    try { curTrack.volume = Math.max(0, Math.min(1, k)) * musicVol; } catch (e) { }
}
// Debug/uji: nama konteks musik yang sedang menyala (null = mati).
export const musicDebug = () => curName;
// Debug/uji: volume nyata track yang sedang menyala (-1 = tak ada musik).
export const musicVolNow = () => curTrack ? curTrack.volume : -1;

// ----- PEMUTARAN SFX -----
// at = posisi dunia {x, z} (keras, kiri/kanan, dan redupnya dihitung dari titik yang
// dilihat kamera); tanpa `at` bunyinya tepat di tengah. rate = kecepatan/nada.
const level = vol => Math.min(1, vol * (sfxVol / SFX_BASE));   // relatif SFX_BASE, ikut slider Settings
export function playSFX(sfx, vol = 0.7, at = null, rate = 1) { return play(sfx, level(vol), at, rate); }
// Mesin & suasana: panggil TIAP FRAME selama sumbernya hidup. Begitu tidak dipanggil
// lagi (jeda, mati, ganti stage) ia padam sendiri, jadi tak ada loop yang tertinggal.
export function hum(key, sfx, at, vol = 0.7, rate = 1) { humLoop(key, sfx, at, level(vol), rate); }
// Loop yang dipegang pemanggil (jarang perlu; utamakan hum).
export function playLoopSFX(sfx, vol = 0.5) { return sfx ? playLoop(sfx, level(vol)) : silentVoice('', 0, true); }
export function stopLoopSFX(n) { if (n) n.pause(0.12); }

// Dipanggil saat menu tampil dan sekali lagi oleh layar loading (idempoten):
// sintesis berjalan di worker, jadi bunyinya siap sebelum gameplay pertama.
export function preloadAllSFX() {
    primeSounds();
    // Musik latar (4 track): fetch dini. Jangan panggil load() pada track yang
    // SEDANG bermain: browser akan menginterupsi playback-nya. Ini penting saat
    // musik menu dipertahankan sepanjang loading Campaign baru menuju prolog.
    for (const m of [bgMusic, bgMusicAlt, bgMusicMenu, bgMusicBoss]) {
        if (m === curTrack) continue;
        try { m.load(); } catch (e) { }
    }
}
