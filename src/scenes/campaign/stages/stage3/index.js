// SCENE: Campaign STAGE 3 — "Gedung Terbengkalai" indoor, LANTAI PABRIK ROBOT.
// DIROMBAK TOTAL 2026-07-21 mengikuti PLAN RESMI user (stage3-v2.csv, 40x40).
// Legenda plan: '#'=dinding, '-'=pintu geser, '+'=PINTU BLAST yang DIBUKA setelah
// terminal di-hack (2026-07-28 — DULU dihancurkan dgn menembak; tuning pintu
// lama sudah dihapus), 'T'=TANGGA rusak (sumber spawn
// robot), 'L'=LIFT (titik MASUK/spawn player), 'W'=ruang SUPPLY (6 ammo + 3
// medkit), 'R'=toilet, 'S'=MESIN PEMBUAT ROBOT (2 buah 2x2 sejak 2026-08-13, 1
// kiri 1 kanan, HP campaign.spawnMachine.hp bersama semua stage — dihancurkan
// dgn menembak dan menyisakan bangkai gosong), 'X'=ruang PABRIK (arena akhir),
// 'o'=PINTU KELUAR gedung (finish → transisi stage 4). Grid sel 2 m (dinding/
// collision/LOS/hit-peluru dari grid yang sama; pola stage1/2). BFS-verified.
//
// ALUR (state machine `s3Phase`, `s3Debug()`):
//   1. 'door'     : spawn dari LIFT. **DIROMBAK 2026-07-28 (permintaan user):** PINTU
//                   BLAST TIDAK BISA DIHANCURKAN lagi. Ia terbuka setelah player
//                   MENG-HACK `CFG.campaign.stage3.hackRequired` (3 sejak
//                   2026-08-13, permintaan user) dari LIMA komputer yang tersebar
//                   di lima ruangan (S3_TERMINALS: ruang C, ruang D, ruang
//                   kiri-lift, ruang kanan-chamber, ruang SUPPLY W). MANA yang
//                   diminta + urutannya DIACAK tiap masuk stage; dua sisanya
//                   tetap merah/mati sepanjang run itu ("this computer is not
//                   working"). Terminal harus di-hack BERURUTAN. Layar terminal
//                   = rambu status: MERAH belum giliran/mati, HIJAU giliran
//                   sekarang, KUNING sudah selesai. Pintu blast punya lampu
//                   sendiri: MERAH terkunci, HIJAU terbuka.
//                   MENEMPEL terminal HIJAU membuka MINIGAME "ICE BREACH"
//                   (utility/hackMinigame.js — 2026-07-28, menggantikan bar
//                   progress hack timer lama): puzzle sirkuit 5x5 di scene modal, game
//                   di-PAUSE selama dimainkan. Batal/kehabisan ICE TRACE = terminal tetap belum
//                   ter-hack; player harus MENJAUH dulu sebelum mencoba lagi.
//                   Tiap hack SELESAI melepas GELOMBANG robot (6 dari TANGGA + 6
//                   dari LIFT, gateWaveCount, kelas ACAK C50/B25/A25, LANGSUNG
//                   mengejar ke mana pun player berada). Gelombang itu TIDAK
//                   di-respawn — tak ada robot baru sampai hack BERIKUTNYA selesai.
//                   Hack TERAKHIR selesai → pintu LANGSUNG membuka (dua daun
//                   bergeser kiri/kanan) DAN sekuens pengerahan mesin dimulai → 'toX'.
//   2. 'toX'      : robot sisa tetap mengejar; masuk ruang X (lewati bekas pintu).
//   3. 'machines' : 2 MESIN aktif. JANGAN langsung spawn — mesin harus SELESAI
//                   terpasang dulu (lihat SEKUENS di bawah), lalu TUNDA
//                   machineFirstWaveSec (3 dtk), lalu GELOMBANG machineWaveCount
//                   (4) robot PER MESIN hidup; sisa < reinforceThreshold →
//                   respawn respawnSec (8 dtk). Hancurkan kedua mesin dgn
//                   menembak. Drop ammo/medkit di X DIGANDAKAN.
//   4. 'done'     : SEMUA mesin hancur + SEMUA robot habis → PINTU KELUAR 'o'
//                   AKTIF (hijau). Capai 'o' → beginStageTransition(stage4).
//
// SEKUENS PENGERAHAN MESIN (2026-08-13, permintaan user) — `machineDeploy.js`:
// mesin TIDAK ADA di ruang pabrik sampai pintu blast terbuka. Ia ditenggelamkan
// `MACHINE_SINK` di bawah lantai (bidang lantai buram = mesin benar-benar tak
// tergambar, TANPA `visible=false` sehingga tak ada rekompilasi shader) dan
// blocker-nya di-splice. Begitu pintu terbuka, dua BAY di lantai pabrik
// menjalankan lima babak: `warn` (alarm + strobo hazard) → `hatch` (empat daun
// membuka seperti baling-baling) → `rise` (mesin naik dari silo sambil berputar,
// blocker dipasang lagi di sini — "yang terlihat itulah yang menghalangi") →
// `lock` (mendarat + empat klem mengunci) → `online` (rambu jadi teal, mesin
// mulai berproduksi). Mesin kedua tertinggal `staggerSec` supaya tidak simetris.

import { CFG, CAMP_M } from '../../../../core/config.js';
import { dialogueMap } from '../../../../core/dialogue.js';
import { player, robots, _v3, bullets, stats, addScore, setCinematicActive } from '../../../../core/state.js';
import { scene, camera, addCamShake } from '../../../../core/renderer.js';
import { makeTexture, speckle } from '../../../../utils/textures.js';
import { rand, segPointDist2 } from '../../../../utils/math.js';
import { slideWalk, resolveBlockers, blockersGroundHeight } from '../../../../utils/collision.js';
import { makeNavGrid } from '../../../../utils/pathfind.js';
import { addMergedStatic } from '../../../../utils/meshBatch.js';
import { registerCampaignWorldRoot } from '../../utility/campaignWorldRegistry.js';
import { applyLightPreset, registerStageLight } from '../../../../world/lighting.js';
import {
    buildSpawnMachineMesh, resetSpawnMachine, updateSpawnMachine,
    wreckSpawnMachine, spawnMachineHp, spawnMachineWreckFx,
} from '../../../../entities/spawnMachine.js';
import { beginMachineExit, stepMachineExit, EXIT_SEC } from '../../../../entities/machineBirth.js';
import { PAL } from '../../../../world/palette.js';
import {
    showStageMsg, showPickup, showStageRadioDialogue, hideStageRadioDialogue,
} from '../../../../core/dom.js';
import { beginHackMinigame } from '../../utility/hackMinigame.js';
import { saveCampaignStage } from '../../../../core/saveGame.js';
import { updateUI } from '../../../../core/hud.js';
import { NADE_R } from '../../../../entities/grenades.js';
import { disposeRobot, queueBoom } from '../../../../entities/robots.js';
import { spawnBloodBurst, spawnGroundPuff } from '../../../../entities/effects.js';
import { spawnAmmoDrop, spawnMedkitDrop } from '../../../../entities/drops.js';
import { buildFuturisticDeskMesh } from '../../../../entities/futuristicDesk.js';
import { buildFuturisticChairMesh } from '../../../../entities/futuristicChair.js';
import { buildFuturisticCupboardMesh } from '../../../../entities/futuristicCupboard.js';
import { buildFuturisticCrateMesh } from '../../../../entities/futuristicCrate.js';
import { buildFuturisticMeetingTableMesh } from '../../../../entities/futuristicMeetingTable.js';
import { buildFuturisticStallMesh } from '../../../../entities/futuristicStall.js';
import { buildFuturisticSinkMesh } from '../../../../entities/futuristicSink.js';
import { buildFuturisticBenchMesh } from '../../../../entities/futuristicBench.js';
import { buildFuturisticPlanterMesh } from '../../../../entities/futuristicPlanter.js';
import { buildFuturisticSofaMesh } from '../../../../entities/futuristicSofa.js';
import { buildFuturisticConsoleMesh } from '../../../../entities/futuristicConsole.js';
import { buildFuturisticRubbleMesh } from '../../../../entities/futuristicRubble.js';
import {
    spawnCampaignRobot, campaignRobotAI, campaignClampRobot, countStageRobots, campaignAwardKill,
    spawnAlarmHorde, propClearance, scaleRobotCount,
} from '../../utility/common.js';
import { spawnBarrel, resolveBarrelBlock, resetBarrels } from '../../../../entities/barrels.js';
import { spawnCrate, resolveCrateBlock, resetCrates } from '../../../../entities/crates.js';
import { buildInteriorFloorMat, buildInteriorWallMat } from '../../utility/interior.js';
import {
    buildStageDoors, updateStageDoors, resolveDoors, doorsWalkable,
    doorBlocksShot, doorClampShot,
    buildSplitDoor, sealDoor, setSplitDoorOpen, splitDoorDebug, playDoorSFX,
} from '../../utility/doors.js';
import {
    buildMachineBay, resetMachineBay, poseMachineBay, deploySpin, killMachineBay,
    deployPhaseAt, deployActSecs, deployTotalSec, machineBayDebug, MACHINE_SINK,
} from './machineDeploy.js';
import { playSFX, hum, engHydraulic, sfxClamp, sfxRamp, sfxSlam, sfxAlarm, sfxPowerUp } from '../../../../utils/sfx.js';
import { buildStairwellUp, stairwellUpFootprint } from '../../utility/stairwell.js';
import { buildLiftBank, placeLiftBank } from '../../utility/lift.js';
import { buildCampaignCityscape, enterCityEnv } from '../../utility/cityscape.js';
import {
    registerOccluder, updateStageOccluders, resetStageOccluders, clearStageOccluders,
    occlusionDebug,
} from '../../utility/occlusion.js';
import { buildFadeableWalls } from '../../utility/wallFade.js';
import { beginStageTransition, campaignJumpToStage } from '../../utility/transition.js';
import { stage1Scene } from '../stage1/index.js';
import { stage4Scene } from '../stage4/index.js';

// Grid 40x40 (sel 2 m). Gedung ~90 km dari origin.
export const S3 = {
    G: 40, ROWS: 40, CELL: 2 * CAMP_M, H: 22,
    x0: 90000 - 20 * 2 * CAMP_M,
    z0: -20 * 2 * CAMP_M
};
export let s3grid = null;
export const s3Cell = (c, r) => ({ x: S3.x0 + (c + 0.5) * S3.CELL, z: S3.z0 + (r + 0.5) * S3.CELL });
export const S3_START = { c: 10, r: 16 };        // spawn di LIFT (titik masuk)
const S3_STAIRS_SPAWN = { c: 4, r: 6 };          // sumber spawn robot: tangga rusak (kiri-atas)
const S3_LIFT_SPAWN = { c: 10, r: 19 };          // sumber spawn robot: lift (selatan nook)
export const S3_END = { c: 19, r: 38 };          // PINTU KELUAR 'o' (finish, selatan-tengah)
const S3_EXIT = { c0: 18, r0: 37, c1: 21, r1: 39 };  // rect trigger keluar gedung
// PINTU BLAST '+': bukaan c18-21 di dinding baris 29. **TIDAK LAGI DIHANCURKAN
// dgn tembak (2026-07-28)** — dibuka oleh 5 terminal hack di bawah.
const S3_PLUS = { c0: 18, c1: 21, r: 29 };
// Naskah dialog milik user; isi dan tanda bacanya dipatok persis oleh smoke.
export const S3_DIALOGUE = dialogueMap('campaign.stage3.lines');
// ===== 5 TERMINAL HACK (2026-07-28, permintaan user) =====
// Tiap terminal 2x1 SEL, menempel dinding di UJUNG ruangannya, satu per ruangan:
//   `c`,`r` = sel KIRI dari pasangan 2 sel (pasangannya c+1); `face` = arah layar
//   menghadap (+1 = ke selatan/+z, -1 = ke utara/-z); `stand` = sel tempat player
//   berdiri (dipakai jarak pemicu hack, `CFG.campaign.stage3.hackRange`).
// Dua di antaranya sengaja ditaruh di DUA RUANGAN YANG SELAMA INI KOSONG (kiri
// lift & kanan chamber) — sebelumnya keduanya tanpa perabot & tanpa alasan
// dikunjungi. Titik-titiknya dipilih bebas dari perabot, peti, barel & supply.
const S3_TERMINALS = [
    { room: 'Ruang C', c: 24, r: 1, face: 1, sc: 24.5, sr: 2 },
    { room: 'Ruang D', c: 34, r: 1, face: 1, sc: 34.5, sr: 2 },
    { room: 'West Wing', c: 3, r: 12, face: 1, sc: 3.5, sr: 13 },
    { room: 'East Wing', c: 35, r: 12, face: 1, sc: 35.5, sr: 13 },
    { room: 'Supply Room', c: 2, r: 28, face: -1, sc: 2.5, sr: 27 },
];
// Warna layar terminal = rambu gameplay (bukan dekor): MERAH belum giliran,
// HIJAU giliran sekarang, KUNING sudah di-hack. Hijau/merah senada rambu EXIT.
const HACK_LOCKED = 0xff3b2e, HACK_READY = 0x2eff6a, HACK_DONE = 0xffd23b;
// Berapa terminal yang HARUS di-hack (2026-08-13, permintaan user: 5 -> 3).
// Config-driven, dijepit ke jumlah terminal fisik yang ada.
const s3HackRequired = () => {
    const n = CFG.campaign.stage3.hackRequired;
    return Math.max(1, Math.min(S3_TERMINALS.length, n != null ? n | 0 : 3));
};
// 2 MESIN PEMBUAT ROBOT (2x2, DIKURANGI dari 4 pada 2026-08-13 atas permintaan
// user): 1 kiri (c2-3) + 1 kanan (c36-37), berhadapan di dua ujung ruang PABRIK.
// cc/cr = sel pojok kiri-atas 2x2; sc/sr = sel tempat robot MUNCUL (aisle terdekat).
const S3_MACHINES_DEF = [
    { cc: 2, cr: 32, sc: 6, sr: 32, face: 1 },    // kiri — hatch menghadap TIMUR (pusat X)
    { cc: 36, cr: 32, sc: 33, sr: 32, face: -1 }, // kanan — hatch menghadap BARAT
];

// DENAH RESMI (stage3-v2.csv). 40x40. JANGAN ubah tanpa update S3_DOORS/S3_PLUS/
// S3_MACHINES/S3_EXIT + tes ulang.
const S3_MAP = [
    '########################################',   // 0
    '#......#...........#..........#........#',   // 1
    '#......#...........#..........#........#',   // 2
    '#......#...........#..........#........#',   // 3
    '#......#...........#..........#........#',   // 4
    '#......#...........#..........#........#',   // 5
    '#......#...........#..........#........#',   // 6
    '#......#...........#..........#........#',   // 7
    '#......#...........#####..#######......#',   // 8
    '#......................................#',   // 9
    '#......................................#',   // 10
    '#########.....#..............#..########',   // 11
    '#.............#..............#..#......#',   // 12
    '#.............#..............#..#......#',   // 13
    '#.......#.....#..............#..#......#',   // 14
    '#.......#..............................#',   // 15
    '#.......#..............................#',   // 16
    '#.......#.....#..............#..#......#',   // 17
    '#.......#.....#..............#..#......#',   // 18
    '#.......#.....#..............#..#......#',   // 19
    '############..#..............#..########',   // 20
    '#......................................#',   // 21
    '#......................................#',   // 22
    '#..........#....................#......#',   // 23
    '#..........#....................#......#',   // 24
    '#..........#....................#......#',   // 25
    '#..........#....................#......#',   // 26
    '#..........#....................#......#',   // 27
    '#..........#....................#......#',   // 28
    '##################....##################',   // 29
    '#......................................#',   // 30
    '#......................................#',   // 31
    '#......................................#',   // 32
    '#......................................#',   // 33
    '#......................................#',   // 34
    '#......................................#',   // 35
    '#......................................#',   // 36
    '#......................................#',   // 37
    '#......................................#',   // 38
    '##################....##################',   // 39
];

// PINTU geser otomatis di bukaan '-' plan (6 pintu).
const S3_DOORS = [
    { c0: 24, r0: 8, c1: 25, r1: 8, dir: 'ns' },     // ruang tengah-atas <-> koridor
    { c0: 32, r0: 9, c1: 32, r1: 10, dir: 'ew' },    // koridor: split kiri/kanan
    { c0: 8, r0: 12, c1: 8, r1: 13, dir: 'ew' },     // kiri-tengah <-> lift area
    { c0: 32, r0: 15, c1: 32, r1: 16, dir: 'ew' },   // tengah <-> kanan-tengah
    { c0: 11, r0: 21, c1: 11, r1: 22, dir: 'ew' },   // SUPPLY (W) <-> tengah-bawah
    { c0: 32, r0: 21, c1: 32, r1: 22, dir: 'ew' },   // tengah-bawah <-> toilet (R)
];
// PERABOT TAMBAHAN per-ruangan (2026-07-26): [kind, c, r, sx, sy, sz]. Ditempel
// dinding/sudut supaya ruangan terasa dipakai TANPA menyumbat jalur — mulut
// pintu, bukaan PINTU BLAST (c18-21), pintu keluar 'o', titik spawn robot dan
// area kerja 4 mesin dibiarkan bersih. Ruang PABRIK X sengaja tetap lapang
// (arena akhir) — hanya pinggirnya yang diisi.
const S3_FURNITURE = [
    // ruang TANGGA (kiri-atas)
    ['cupboard', 6, 3, 6, 15, 20], ['desk', 2, 7, 14, 7, 10],
    // ruang B
    ['cupboard', 8, 1, 6, 15, 20], ['planter', 18, 2, 8, 11, 8], ['box', 12, 7, 12, 9, 12],
    // ruang C
    ['cupboard', 29, 2, 6, 15, 24], ['planter', 20, 7, 8, 11, 8], ['box', 27, 3, 12, 9, 12],
    // ruang D
    ['cupboard', 31, 2, 6, 15, 24], ['box', 37, 2, 12, 9, 12], ['desk', 33, 7, 18, 7, 10],
    // area LIFT
    ['cupboard', 12, 15, 6, 15, 16],
    // chamber tengah
    ['cupboard', 28, 12, 6, 15, 24], ['desk', 20, 13, 20, 7, 12],
    ['box', 16, 19, 12, 9, 12], ['planter', 22, 19, 8, 11, 8],
    // tengah-bawah (jalur ke pintu blast)
    ['cupboard', 31, 24, 6, 15, 26], ['desk', 17, 27, 20, 7, 12],
    ['box', 24, 22, 12, 9, 12], ['bench', 13, 25, 16, 6, 7],
    // ruang SUPPLY (W)
    ['cupboard', 10, 26, 6, 15, 20], ['box', 5, 22, 12, 9, 12],
    // toilet (R)
    ['stall', 37, 22, 2, 15, 10], ['sink', 33, 27, 10, 8, 4],
    // PABRIK X — hanya pinggir (arena akhir tetap lapang)
    ['cupboard', 1, 31, 6, 15, 20], ['box', 10, 38, 14, 9, 14], ['planter', 17, 31, 8, 11, 8],
    ['cupboard', 38, 31, 6, 15, 20], ['box', 29, 38, 14, 9, 14], ['planter', 22, 31, 8, 11, 8],

    // === PEMADATAN LANJUTAN (2026-07-26 pass 2, permintaan user: ruangan masih
    // terasa kosong). Menempel dinding/sudut; bukaan PINTU BLAST, pintu keluar,
    // hatch mesin, titik spawn & jalur supply tetap bersih. ===
    ['cupboard', 5, 1, 20, 15, 6], ['rubble', 2, 10, 12, 9, 12],                   // ruang tangga
    ['desk', 10, 1, 22, 7, 12], ['cupboard', 16, 1, 20, 15, 6], ['box', 13, 1, 14, 9, 14],     // ruang B
    ['planter', 9, 8, 8, 11, 8], ['sofa', 17, 4, 18, 6, 14],
    ['cupboard', 28, 1, 20, 15, 6], ['box', 20, 6, 14, 9, 14], ['planter', 23, 1, 8, 11, 8],   // ruang C
    ['cupboard', 38, 8, 6, 15, 20], ['box', 37, 1, 14, 9, 14], ['bench', 32, 1, 18, 6, 7],     // ruang D
    ['box', 12, 11, 14, 9, 14], ['console', 12, 18, 16, 7, 8],                     // area LIFT
    ['desk', 14, 15, 22, 7, 12], ['cupboard', 15, 19, 6, 15, 20], ['box', 27, 11, 14, 9, 14],  // chamber tengah
    ['console', 27, 20, 16, 7, 8], ['planter', 28, 15, 8, 11, 8], ['sofa', 16, 11, 18, 6, 14],
    ['desk', 29, 21, 22, 7, 12], ['cupboard', 14, 28, 20, 15, 6], ['box', 30, 25, 14, 9, 14],  // tengah-bawah
    ['bench', 16, 21, 18, 6, 7], ['planter', 26, 27, 8, 11, 8], ['sofa', 25, 21, 18, 6, 14],
    ['cupboard', 1, 22, 6, 15, 20], ['box', 1, 25, 14, 9, 14],                     // ruang SUPPLY (W)
    ['stall', 38, 21, 10, 15, 2], ['sink', 38, 28, 10, 8, 4],                      // toilet (R)
    ['box', 1, 37, 14, 9, 14], ['cupboard', 1, 33, 6, 15, 20], ['rubble', 16, 30, 12, 9, 12],  // PABRIK X barat (pinggir)
    ['box', 12, 30, 14, 9, 14], ['planter', 8, 38, 8, 11, 8],
    ['box', 37, 30, 14, 9, 14], ['cupboard', 37, 38, 20, 15, 6], ['rubble', 23, 38, 12, 9, 12],// PABRIK X timur (pinggir)
    ['box', 26, 30, 14, 9, 14], ['planter', 32, 30, 8, 11, 8],

    // --- pass 3: chamber tengah, jalur bawah & pinggiran pabrik yang masih melompong ---
    ['bench', 8, 8, 7, 6, 18], ['box', 8, 3, 14, 9, 14],                           // ruang B
    ['box', 11, 11, 14, 9, 14],                                                    // area LIFT
    ['box', 15, 13, 14, 9, 14], ['cupboard', 15, 17, 6, 15, 20], ['bench', 28, 16, 18, 6, 7], // chamber tengah
    ['planter', 27, 12, 8, 11, 8], ['desk', 24, 20, 22, 7, 12],
    ['box', 12, 27, 14, 9, 14], ['cupboard', 31, 27, 6, 15, 20], ['console', 16, 28, 16, 7, 8],// tengah-bawah
    ['planter', 27, 28, 8, 11, 8], ['desk', 29, 22, 22, 7, 12],
    ['box', 5, 21, 14, 9, 14], ['bench', 6, 28, 18, 6, 7], ['planter', 3, 24, 8, 11, 8],       // ruang SUPPLY (W)
    ['box', 36, 21, 14, 9, 14],                                                    // toilet (R)
    ['box', 1, 35, 14, 9, 14], ['cupboard', 2, 30, 20, 15, 6], ['planter', 15, 30, 8, 11, 8],  // PABRIK X barat
    ['rubble', 5, 38, 12, 9, 12],
    ['box', 36, 30, 14, 9, 14], ['cupboard', 35, 38, 20, 15, 6], ['planter', 24, 38, 8, 11, 8],// PABRIK X timur
    ['rubble', 27, 30, 12, 9, 12],
];

export const s3FurnitureDbg = () => S3_FURNITURE;   // smoke test (kepadatan & tumpang tindih)
let s3StaticBatch = [];                              // mesh perabot hasil penggabungan
export const s3StaticBatchDbg = () => s3StaticBatch; // smoke test (jumlah draw call perabot)

let s3doors = null;

// Lampu per-ruangan — SELALU MENYALA (mekanisme "mati lampu" dihapus 2026-08-11).
// Rect ruangannya masih dipakai smoke test (sebaran peti per ruangan).
let s3Lamps = [];
export const s3LampsDbg = () => s3Lamps;   // smoke test (rect ruangan)
let s3HintT = 0;

// ===== DESTRUCTIBLE: PINTU BLAST '+' + 4 MESIN + PINTU KELUAR =====
let s3Phase = 'door';   // door | toX | machines | done
let s3SpawnT = 0;        // timer GELOMBANG (respawn 8 dtk setelah gelombang bersih; HANYA fase machines)
let s3Door = null, s3DoorBlocker = null;   // mesh + blocker pintu blast
let s3DoorCX = 0, s3DoorCZ = 0;
// PINTU BLAST kini DIBUKA, bukan dihancurkan (2026-07-28); sejak 2026-08-08
// kedua daun 50:50 bergeser kiri/kanan sepanjang dinding.
let s3DoorOpen = false, s3DoorK = 0;
let s3DoorSign = null, s3DoorLight = null;   // rambu status pintu: MERAH terkunci / HIJAU terbuka
// ===== TERMINAL HACK (2026-07-28) =====
// `s3Terms` = [{def, group, cx, cz, sx, sz, screens[], blocker}]; `s3HackOrder` =
// urutan ACAK indeks terminal (diacak tiap enter); `s3HackIdx` = berapa yang sudah
// selesai (= indeks giliran berikutnya); `s3Hacking` = MINIGAME hack sedang
// terbuka; `s3HackArmed` = pemicu siap (terisi ulang saat player menjauh).
let s3Terms = [];
let s3HackOrder = [], s3HackIdx = 0, s3Hacking = false, s3HackArmed = true;
let s3HackCd = 0;   // COOLDOWN alarm (dtk): terminal terkunci setelah hack GAGAL
let s3InactiveDialogueArmed = true;
let s3DialogueCurrent = null, s3DialogueQueue = [], s3DialogueSeen = new Set();
let s3DialogueT = 0, s3DialogueChars = 0;
let s3Machines = [];    // [{group, cx, cz, spawn, hp, alive, spawnT, hitT, eyeMat, blocker, bay, ...}]
// SEKUENS PENGERAHAN MESIN (2026-08-13): jam bersama; tiap mesin membaca jam ini
// dikurangi offset `staggerSec * index`, jadi mesin kedua selalu tertinggal.
let s3DeployT = -1;     // < 0 = belum dimulai (mesin masih tenggelam di silo)
let s3DeployFxT = 0;    // pengatur cadence debu/percikan selama babak `rise`
let s3ExitSign = null, s3ExitLight = null, s3ExitDoor = null, s3ExitOpen = false, s3ExitK = 0;
// ===== ANTREAN SPAWN + ANIMASI MUNCUL (2026-07-26, permintaan user) =====
// Robot TIDAK lagi muncul serentak: satu gelombang di-ANTRE lalu dilepas satu
// per satu tiap `spawnGapSec` (0.3 dtk) dari tangga / lift / hatch mesin. Tiap
// robot juga MUNCUL BERANIMASI — mesh-nya tumbuh dari nyaris nol ke skala penuh
// selama `spawnRiseSec` sambil memancarkan kilat teal + debu di titik keluarnya,
// jadi tidak "tiba-tiba ada". MURNI VISUAL: hit-test tetap memakai z.scl penuh
// (robot yang sedang muncul tetap adil ditembak) dan AI-nya jalan seperti biasa.
let s3Queue = [];    // [{cell, cls}] menunggu giliran spawn
let s3QueueT = 0;    // hitung mundur ke pelepasan berikutnya
let s3Rising = [];   // [{z, t, base}] robot yang sedang animasi tumbuh
export const s3SpawnDbg = () => ({ queued: s3Queue.length, rising: s3Rising.length + s3Exits.length });
export const s3OcclusionDebug = () => occlusionDebug(S3_OCC);
export const s3Debug = () => ({
    occluders: occlusionDebug(S3_OCC),
    phase: s3Phase, machinesAlive: s3MachinesAlive(), machines: s3Machines.length,
    robots: countStageRobots(3), spawnT: s3SpawnT,
    hacked: s3HackIdx, hackTotal: s3HackOrder.length, hackTerminals: S3_TERMINALS.length,
    hackRequired: s3HackRequired(),
    hacking: s3Hacking, armed: s3HackArmed, hackCd: s3HackCd,
    deploy: s3DeployDbg(),
});
// Uji sekuens pengerahan: jam bersama, babak tiap mesin, kedalaman & blocker.
export const s3DeployDbg = () => ({
    t: s3DeployT, started: s3DeployT >= 0, ready: s3DeployReady(),
    totalSec: deployTotalSec(CFG.campaign.stage3, s3Machines.length),
    machines: s3Machines.map(m => ({
        phase: m.deployPhase, deployed: !!m.deployed,
        y: m.group ? +m.group.position.y.toFixed(3) : null,
        yaw: m.group ? +m.group.rotation.y.toFixed(3) : null,
        solid: blockers.indexOf(m.blocker) !== -1,
        bay: machineBayDebug(m.bay),
    })),
});
export const s3DoorDbg = () => ({
    open: s3DoorOpen, k: s3DoorK, visible: s3Door ? s3Door.visible : null,
    blocked: blockers.indexOf(s3DoorBlocker) !== -1,
    signHex: s3DoorSign ? s3DoorSign.material.color.getHex() : null,
    split: splitDoorDebug(s3Door?.userData?.doorRig),
    exitSplit: splitDoorDebug(s3ExitDoor?.userData?.doorRig),
});
// Debug/uji terminal hack: posisi, ruangan, urutan acak & warna layar tiap unit.
export const s3HackDbg = () => ({
    order: [...s3HackOrder], idx: s3HackIdx, hacking: s3Hacking,
    terms: s3Terms.map((t, i) => ({
        room: t.def.room, c: t.def.c, r: t.def.r, cx: t.cx, cz: t.cz,
        sx: t.sx, sz: t.sz, state: t.state,
        hex: t.screens.length ? t.screens[0].material.color.getHex() : null,
        blocked: blockers.indexOf(t.blocker) !== -1, i,
    })),
});
export const s3MachinesDbg = () => s3Machines;
export const s3DialogueDebug = () => ({
    key: s3DialogueCurrent ? s3DialogueCurrent.key : null,
    speaker: s3DialogueCurrent ? s3DialogueCurrent.speaker : '',
    text: s3DialogueCurrent ? s3DialogueCurrent.text : '',
    chars: s3DialogueChars,
    shown: s3DialogueCurrent ? s3DialogueCurrent.text.slice(0, s3DialogueChars) : '',
    typing: !!s3DialogueCurrent && s3DialogueChars < s3DialogueCurrent.text.length,
    queued: s3DialogueQueue.map(line => line.key),
    seen: [...s3DialogueSeen],
    inactiveArmed: s3InactiveDialogueArmed,
});

const blockers = [];
let built = false;

function renderS3Dialogue() {
    if (!s3DialogueCurrent) { hideStageRadioDialogue(); return; }
    const line = s3DialogueCurrent;
    s3DialogueChars = Math.max(0, Math.min(line.text.length, s3DialogueChars | 0));
    showStageRadioDialogue(
        line.speaker,
        line.text.slice(0, s3DialogueChars),
        s3DialogueChars < line.text.length,
    );
}

function beginNextS3Dialogue() {
    s3DialogueCurrent = s3DialogueQueue.shift() || null;
    s3DialogueT = 0;
    s3DialogueChars = 0;
    renderS3Dialogue();
}

function queueS3Dialogue(key, repeatable = false) {
    const line = S3_DIALOGUE[key];
    if (!line) return false;
    if (!repeatable && s3DialogueSeen.has(key)) return false;
    if (repeatable && (s3DialogueCurrent?.key === key || s3DialogueQueue.some(q => q.key === key))) return false;
    if (!repeatable) s3DialogueSeen.add(key);
    s3DialogueQueue.push({ key, speaker: line.speaker, text: line.text });
    if (!s3DialogueCurrent) beginNextS3Dialogue();
    return true;
}

function resetS3Dialogue() {
    s3DialogueCurrent = null;
    s3DialogueQueue = [];
    s3DialogueSeen = new Set();
    s3DialogueT = 0;
    s3DialogueChars = 0;
    s3InactiveDialogueArmed = true;
    hideStageRadioDialogue();
}

function updateS3Dialogue(dt) {
    if (!s3DialogueCurrent) return;
    const dialogue = CFG.campaign.dialogue;
    const cps = Math.max(1, dialogue.cps);
    const holdSec = Math.max(0, dialogue.holdSec);
    s3DialogueT += dt;
    while (s3DialogueCurrent) {
        const lineSec = s3DialogueCurrent.text.length / cps + holdSec;
        if (s3DialogueT < lineSec) {
            s3DialogueChars = Math.floor(s3DialogueT * cps);
            renderS3Dialogue();
            return;
        }
        s3DialogueChars = s3DialogueCurrent.text.length;
        renderS3Dialogue();
        s3DialogueT -= lineSec;
        beginNextS3Dialogue();
    }
}

export function ensureWorld() { if (!built) { built = true; buildWorld(); } }
export const worldBuilt = () => built;

function buildS3Grid() {
    s3grid = S3_MAP.map(row => [...row].map(ch => (ch === '#' ? 1 : 0)));
}

export function s3Wall(c, r) {
    return c < 0 || r < 0 || c >= S3.G || r >= S3.ROWS || s3grid[r][c] === 1;
}

export function stage3Walk(x, z, r) {
    if (!s3grid) return false;
    const c0 = Math.floor((x - r - S3.x0) / S3.CELL), c1 = Math.floor((x + r - S3.x0) / S3.CELL);
    const r0 = Math.floor((z - r - S3.z0) / S3.CELL), r1 = Math.floor((z + r - S3.z0) / S3.CELL);
    for (let rr = r0; rr <= r1; rr++)
        for (let cc = c0; cc <= c1; cc++)
            if (s3Wall(cc, rr)) return false;
    return true;
}

export function s3LOS(x1, z1, x2, z2) {
    if (!s3grid) return true;
    const dx = x2 - x1, dz = z2 - z1;
    const dist = Math.hypot(dx, dz);
    const steps = Math.max(1, Math.ceil(dist / (S3.CELL * 0.5)));
    for (let i = 1; i < steps; i++) {
        const t = i / steps;
        const c = Math.floor((x1 + dx * t - S3.x0) / S3.CELL);
        const r = Math.floor((z1 + dz * t - S3.z0) / S3.CELL);
        if (s3Wall(c, r)) return false;
    }
    return true;
}

export function s3SegHitsWall(x1, z1, x2, z2) {
    const dist = Math.hypot(x2 - x1, z2 - z1);
    const steps = Math.max(1, Math.ceil(dist / 7));
    for (let i = 1; i <= steps; i++) {
        const t = i / steps;
        const c = Math.floor((x1 + (x2 - x1) * t - S3.x0) / S3.CELL);
        const r = Math.floor((z1 + (z2 - z1) * t - S3.z0) / S3.CELL);
        if (s3Wall(c, r)) return true;
    }
    return false;
}

// Uji ruas 2D vs kotak AABB (sampel) — dipakai hit-peluru PINTU BLAST lebar.
function segHitsRect(x0, z0, x1, z1, cx, cz, hx, hz) {
    const dist = Math.hypot(x1 - x0, z1 - z0);
    const steps = Math.max(1, Math.ceil(dist / 6));
    for (let i = 0; i <= steps; i++) {
        const t = i / steps;
        if (Math.abs(x0 + (x1 - x0) * t - cx) <= hx && Math.abs(z0 + (z1 - z0) * t - cz) <= hz) return true;
    }
    return false;
}

export function resolve(pos, radius, feetY) {
    return resolveBlockers(pos, radius, feetY, blockers);
}

export let s3Nav = null;
const s3MachinesAlive = () => s3Machines.reduce((a, m) => a + (m.alive ? 1 : 0), 0);

// ===== MESIN PEMBUAT ROBOT (futuristik, footprint 2x2 ~28 u, tinggi ~17) =====
// Ruang fabrikasi inti teal + gantry + hatch emitter (muka DEPAN +z) tempat robot
// keluar + SENSOR MERAH (faksi robot). GIBS-2045 (gunmetal/steel/panel/ink + teal
// + hazard). Lambert/Basic (warm, tanpa recompile). Menghadap PUSAT ruang X.
// PINTU BLAST '+' (dihancurkan dgn tembak): slab tebal + rusuk baja + strip
// hazard + panel kunci teal. w = lebar bukaan (4 sel).
function buildBlastDoor(w) {
    const g = new THREE.Group();
    const H = S3.H, D = 4.5;
    const gun = new THREE.MeshLambertMaterial({ color: PAL.gunmetal });
    const steel = new THREE.MeshLambertMaterial({ color: PAL.steel });
    const ink = new THREE.MeshLambertMaterial({ color: PAL.ink });
    const teal = new THREE.MeshBasicMaterial({ color: PAL.tech, toneMapped: false });
    const hazard = new THREE.MeshBasicMaterial({ color: PAL.hazard, toneMapped: false });
    const white = new THREE.MeshBasicMaterial({ color: PAL.white, toneMapped: false });
    const box = (parent, mat, sx, sy, sz, x, y, z) => {
        const m = new THREE.Mesh(new THREE.BoxGeometry(sx, sy, sz), mat);
        m.position.set(x, y, z); m.castShadow = true; parent.add(m); return m;
    };
    const rig = buildSplitDoor(g, gun, 0, (H - 1) / 2, 0, w, H - 1, D, { later: true });
    const leafW = w / 2;
    for (let i = 0; i < rig.leaves.length; i++) {
        const leaf = rig.leaves[i], sign = i ? 1 : -1;
        for (const x of [-leafW * 0.27, leafW * 0.27])
            box(leaf, steel, 2.4, H - 3, D + 0.6, x, 0, 0);
        for (const yy of [-H * 0.2, H * 0.18])
            box(leaf, steel, leafW - 2, 2.2, D + 0.4, 0, yy, 0);
        for (const face of [-1, 1]) for (let n = -1; n <= 1; n++)
            box(leaf, n % 2 ? hazard : white, Math.max(3, leafW / 3.4), 2.4, 0.5,
                n * leafW / 3.2, 0, face * (D / 2 + 0.2));
        const innerX = -sign * (leafW / 2 - 2.5);
        box(leaf, ink, 5, 8, 0.9, innerX, 0, D / 2 + 0.3);
        box(leaf, teal, 3, 4, 0.8, innerX, 0, D / 2 + 0.6);
    }
    sealDoor(rig.panel);
    g.userData.doorRig = rig;
    return g;
}

// ===== TERMINAL HACK 2x1 sel (2026-07-28) =====
// Meja konsol menempel dinding + LAYAR MIRING besar yang menghadap ke dalam
// ruangan. Layar + strip status memakai MeshBasicMaterial SENDIRI per unit
// (toneMapped off) — warnanya diganti runtime (merah/hijau/kuning) hanya lewat
// `color.setHex`, jadi TANPA recompile shader. Dibangun sekali bersama dunia.
// `face` = +1 layar menghadap +z (selatan), -1 menghadap -z.
function buildHackTerminal(face) {
    const g = new THREE.Group();
    const W = S3.CELL * 2 - 3;          // 2 sel (dikurangi sedikit agar tak menempel dinding samping)
    const D = S3.CELL - 4;
    const gun = new THREE.MeshLambertMaterial({ color: PAL.gunmetal });
    const steel = new THREE.MeshLambertMaterial({ color: PAL.steel });
    const ink = new THREE.MeshLambertMaterial({ color: PAL.ink });
    // Material RAMBU (per-unit — warnanya berbeda antar terminal)
    const sig = new THREE.MeshBasicMaterial({ color: HACK_LOCKED, toneMapped: false });
    const box = (mat, sx, sy, sz, x, y, z, rx) => {
        const m = new THREE.Mesh(new THREE.BoxGeometry(sx, sy, sz), mat);
        m.position.set(x, y, z);
        if (rx) m.rotation.x = rx;
        m.castShadow = true; m.receiveShadow = true;
        g.add(m);
        return m;
    };
    const f = face >= 0 ? 1 : -1;
    box(gun, W, 9, D, 0, 4.5, 0);                                  // badan konsol
    box(steel, W + 1.5, 1.2, D + 1.5, 0, 9.4, 0, 0);               // bibir meja
    box(ink, W - 4, 0.8, D - 5, 0, 10.1, f * 1.5, 0);              // papan ketik gelap
    box(gun, 3, 11, 3, 0, 15, -f * (D / 2 - 1.5));                 // tiang penyangga layar
    const screen = box(ink, W - 6, 10, 1.2, 0, 17, -f * (D / 2 - 3), f * 0.32);   // bezel layar (miring)
    const glow = box(sig, W - 9, 7.4, 0.6, 0, 17.2, -f * (D / 2 - 3.9), f * 0.32); // LAYAR = rambu status
    const strip = box(sig, W - 4, 1.1, 0.6, 0, 10.9, f * (D / 2 + 0.1));           // strip status di bibir meja
    void screen;
    return { group: g, screens: [glow, strip] };
}

// ROOT DUNIA STAGE 3 (2026-08-13, optimasi) — sama seperti stage 1 & 2: geometri
// di bawah satu Group ter-registry, PointLight tetap di `scene`.
export const S3_OCC = 'campaign-3';   // kunci set occluder (utility/occlusion.js)
let s3Walls = null;                   // dinding yang bisa memudar (wallFade.js)
export const s3WallsDbg = () => (s3Walls ? s3Walls.debug() : null);
let s3WorldRoot = null;
export const s3WorldRootDbg = () => s3WorldRoot;

export function buildWorld() {
    clearStageOccluders(S3_OCC);   // membangun ulang dunia tak boleh menumpuk
    buildS3Grid();
    const sizeX = S3.G * S3.CELL, sizeZ = S3.ROWS * S3.CELL;
    const cx = S3.x0 + sizeX / 2, cz = S3.z0 + sizeZ / 2;
    s3WorldRoot = new THREE.Group();
    s3WorldRoot.name = 'campaign-stage3-factory';
    scene.add(s3WorldRoot);

    // --- Lantai (panel fasilitas terang) ---
    const floor = new THREE.Mesh(new THREE.PlaneGeometry(sizeX, sizeZ), buildInteriorFloorMat(S3.G, S3.ROWS));
    floor.rotation.x = -Math.PI / 2;
    floor.position.set(cx, 0.01, cz);
    floor.receiveShadow = true;
    s3WorldRoot.add(floor);
    buildCampaignCityscape(cx, cz, sizeX / 2, sizeZ / 2, { parent: s3WorldRoot });

    // --- Plafon (disembunyikan; top-down) ---
    const ceilTex = makeTexture(128, 128, (g, w, h) => {
        g.fillStyle = '#26231e'; g.fillRect(0, 0, w, h);
        speckle(g, w, h, ['#201d18', '#2d2923', '#1a1813'], 120, 1, 4);
    }, S3.G, S3.ROWS);
    const ceil = new THREE.Mesh(new THREE.PlaneGeometry(sizeX, sizeZ), new THREE.MeshLambertMaterial({ map: ceilTex }));
    ceil.rotation.x = Math.PI / 2;
    ceil.position.set(cx, S3.H, cz);
    ceil.visible = false;
    s3WorldRoot.add(ceil);

    // --- Dinding (InstancedMesh) ---
    const wallCells = [];
    for (let r = 0; r < S3.ROWS; r++) for (let c = 0; c < S3.G; c++) {
        if (s3grid[r][c] !== 1) continue;
        let nearFloor = false;
        for (let dr = -1; dr <= 1 && !nearFloor; dr++)
            for (let dc = -1; dc <= 1 && !nearFloor; dc++)
                if (!s3Wall(c + dc, r + dr)) nearFloor = true;
        if (nearFloor) wallCells.push([c, r]);
    }
    // Dinding bisa memudar — lihat catatan yang sama di stage 1 (wallFade.js).
    {
        const _c = new THREE.Color();
        s3Walls = buildFadeableWalls({
            key: S3_OCC, parent: s3WorldRoot,
            cells: wallCells.map(([c, r]) => ({ c, r, ...s3Cell(c, r) })),
            cell: S3.CELL, wallH: S3.H, bodyMat: buildInteriorWallMat(),
            colorAt: () => _c.setHex(0xffffff).offsetHSL(0, 0, rand(-0.06, 0.04)),
        });
    }

    // --- Pintu geser otomatis ---
    s3doors = buildStageDoors(S3_DOORS, s3Cell, S3.CELL, S3.H, s3WorldRoot);

    // --- Furnitur KANTOR (dikumpulkan lalu DIGABUNG, lihat utils/meshBatch.js) ---
    const staticProps = [];
    const putModel = (mesh, x, z, sx, sy, sz, standable = true) => {
        blockers.push({ x, z, hx: sx / 2, hz: sz / 2, axx: 1, axz: 0, azx: 0, azz: 1, rad: Math.hypot(sx / 2, sz / 2), top: sy, standable });
        mesh.position.set(x, 0, z); staticProps.push(mesh);
    };
    const deskModel = (c, r, sx, sy, sz, dx = 0, dz = 0) => {
        const p = s3Cell(c, r), x = p.x + dx, z = p.z + dz;
        putModel(buildFuturisticDeskMesh(sx, sy, sz), x, z, sx, sy, sz, true);
        const chair = buildFuturisticChairMesh(Math.min(5, sz * 0.35));
        chair.position.set(x, 0, z + sz * 0.5 + 2); chair.rotation.y = Math.PI; staticProps.push(chair);
    };
    const meetingModel = (c, r, sx, sy, sz) => { const p = s3Cell(c, r); putModel(buildFuturisticMeetingTableMesh(sx, sy, sz), p.x, p.z, sx, sy, sz, true); };
    const cupboardModel = (c, r, sx, sy, sz, dx = 0, dz = 0) => {
        const p = s3Cell(c, r), x = p.x + dx, z = p.z + dz;
        blockers.push({ x, z, hx: sx / 2, hz: sz / 2, axx: 1, axz: 0, azx: 0, azz: 1, rad: Math.hypot(sx / 2, sz / 2), top: sy, standable: true });
        const along = sx >= sz, longLen = along ? sx : sz, shortLen = along ? sz : sx;
        const n = Math.max(1, Math.min(4, Math.round(longLen / shortLen))), unit = longLen / n;
        for (let i = 0; i < n; i++) {
            const off = -longLen / 2 + unit * (i + 0.5);
            const cab = buildFuturisticCupboardMesh(along ? unit : shortLen, sy, along ? shortLen : unit);
            cab.position.set(along ? x + off : x, 0, along ? z : z + off); staticProps.push(cab);
        }
    };
    const propModel = (build, c, r, sx, sy, sz, dx = 0, dz = 0) => { const p = s3Cell(c, r); putModel(build(sx, sy, sz), p.x + dx, p.z + dz, sx, sy, sz, true); };
    // Ruang atas B/C/D (kantor)
    meetingModel(13, 5, 30, 7, 16); cupboardModel(16, 2, 8, 15, 18);
    deskModel(23, 3, 24, 7, 12); propModel(buildFuturisticCrateMesh, 26, 6, 14, 8, 12);
    deskModel(34, 3, 24, 7, 12); cupboardModel(37, 6, 8, 15, 18);
    deskModel(4, 7, 12, 7, 8);   // ruang tangga (kecil)
    // SUPPLY (W, c1-10 r21-28): rak (persediaan diletakkan placeSupplies)
    cupboardModel(2, 24, 8, 15, 22); cupboardModel(9, 22, 8, 15, 10);
    // Toilet (R, c33-38 r21-28): bilik + wastafel
    propModel(buildFuturisticStallMesh, 35, 23, 2, 15, 10); propModel(buildFuturisticStallMesh, 35, 27, 2, 15, 10);
    propModel(buildFuturisticSinkMesh, 37, 25, 10, 8, 4);
    // Tengah-bawah (jalur ke pintu blast): krat pinggir (jauh dari bukaan c18-21)
    propModel(buildFuturisticCrateMesh, 15, 24, 14, 9, 14); propModel(buildFuturisticCrateMesh, 28, 26, 14, 9, 14);

    // Perabot TAMBAHAN (2026-07-26) — masuk `blockers` + ikut bake nav (pejal
    // untuk player DAN robot).
    const FURN = {
        desk: deskModel, meeting: meetingModel, cupboard: cupboardModel,
        box: (c, r, sx, sy, sz) => propModel(buildFuturisticCrateMesh, c, r, sx, sy, sz),
        bench: (c, r, sx, sy, sz) => propModel(buildFuturisticBenchMesh, c, r, sx, sy, sz),
        planter: (c, r, sx, sy, sz) => propModel(buildFuturisticPlanterMesh, c, r, sx, sy, sz),
        stall: (c, r, sx, sy, sz) => propModel(buildFuturisticStallMesh, c, r, sx, sy, sz),
        sink: (c, r, sx, sy, sz) => propModel(buildFuturisticSinkMesh, c, r, sx, sy, sz),
        sofa: (c, r, sx, sy, sz) => propModel(buildFuturisticSofaMesh, c, r, sx, sy, sz),
        console: (c, r, sx, sy, sz) => propModel(buildFuturisticConsoleMesh, c, r, sx, sy, sz),
        rubble: (c, r, sx, sy, sz) => propModel(buildFuturisticRubbleMesh, c, r, sx, sy, sz),
    };
    for (const [kind, c, r, sx, sy, sz] of S3_FURNITURE) FURN[kind](c, r, sx, sy, sz);

    // --- TANGGA RUSAK (sumber spawn robot, kiri-atas) + puing ---
    const upF = stairwellUpFootprint(S3.x0 + S3.CELL, S3.z0 + S3.CELL);
    buildStairwellUp(S3.x0 + S3.CELL, S3.z0 + S3.CELL, S3.H, { destroyed: true });
    blockers.push({ x: upF.x, z: upF.z, hx: upF.hx, hz: upF.hz, axx: 1, axz: 0, azx: 0, azz: 1, rad: Math.hypot(upF.hx, upF.hz), top: S3.H, standable: false });
    propModel(buildFuturisticCrateMesh, 5, 4, 10, 9, 10);   // puing kaki tangga

    // --- LIFT (titik masuk) di nook c9-10 r15-19 — SEPASANG lift (kiri-kanan)
    // MENGHADAP TIMUR, MENEMPEL tembok BARAT (col8). Terbuka; player spawn di
    // depannya (c10) seolah baru keluar lift. Walkable (tanpa blocker). ---
    const liftWallX3 = S3.x0 + 9 * S3.CELL;          // muka timur tembok barat (col8)
    const liftZ3 = S3.z0 + 16.5 * S3.CELL;           // pusat pasangan (dekat spawn r16)
    const lift = buildLiftBank({ facing: 'east', H: S3.H, open: true, gap: 30 });
    placeLiftBank(S3_OCC, s3WorldRoot, lift, liftWallX3, liftZ3, S3.H);

    // === 2 MESIN PEMBUAT ROBOT (blocker DI-BAKE nav, robot memutar) + BAY-nya ===
    // Blocker-nya SENGAJA dimasukkan di sini (sebelum bake nav) walau saat main
    // ia baru dipasang di babak `rise`: sel 2x2-nya harus tetap non-navigable
    // sepanjang stage, persis seperti aturan Stage 6 HQ ("nav tak pernah di-bake
    // ulang"). `enter()` yang kemudian men-splice-nya sampai mesin muncul.
    s3Machines = [];
    for (const d of S3_MACHINES_DEF) {
        const p = s3Cell(d.cc + 0.5, d.cr + 0.5);    // pusat 2x2
        const mach = buildSpawnMachineMesh();             // hatch di muka +z lokal
        const baseYaw = d.face * Math.PI / 2;        // putar hatch ke PUSAT ruang (timur/barat)
        mach.group.position.set(p.x, 0, p.z);
        mach.group.rotation.y = baseYaw;
        s3WorldRoot.add(mach.group);
        // Mesin pabrik setinggi ~30 unit berdiri di tengah ruang produksi: ia
        // ikut memudar saat menutupi player/robot. Sementara masih TENGGELAM
        // (`MACHINE_SINK`) posisinya di bawah lantai buram, jadi tak ada efek.
        registerOccluder(S3_OCC, mach.group, { x: p.x, z: p.z, radius: 16, top: 30 });
        const bay = buildMachineBay(s3WorldRoot, p.x, p.z, 15);
        scene.add(bay.light);
        registerStageLight('campaign-3', bay.light);
        const blocker = { x: p.x, z: p.z, hx: 14, hz: 14, axx: 1, axz: 0, azx: 0, azz: 1, rad: Math.hypot(14, 14), top: 17, standable: false };
        blockers.push(blocker);
        s3Machines.push({
            group: mach.group, rig: mach, bay, cx: p.x, cz: p.z, baseYaw,
            spawn: { c: d.sc, r: d.sr }, hp: 0, alive: true, hitT: 0,
            eyeMat: mach.eyeMat, blocker, deployPhase: 'idle', deployed: false,
        });
    }

    // --- PINTU KELUAR 'o' (finish) di dinding selatan baris 39 (c18-21) ---
    const exW = (S3_PLUS.c1 - S3_PLUS.c0 + 1) * S3.CELL;
    const exP = s3Cell((S3_EXIT.c0 + S3_EXIT.c1) / 2, S3_EXIT.r1);   // pusat bukaan @ baris 39
    const lintel = new THREE.Mesh(new THREE.BoxGeometry(exW + 8, 5, 6), new THREE.MeshLambertMaterial({ color: PAL.gunmetal }));
    lintel.position.set(exP.x, S3.H - 2.5, exP.z); s3WorldRoot.add(lintel);
    const glassMat = new THREE.MeshPhongMaterial({ color: 0x1a2b28, shininess: 60, specular: 0x4a6a64, transparent: true, opacity: 0.55 });
    const exitRig = buildSplitDoor(scene, glassMat, exP.x, (S3.H - 6) / 2, exP.z - 1.5,
        exW - 2, S3.H - 6, 1.2);
    s3ExitDoor = exitRig.panel;
    s3ExitDoor.userData.doorRig = exitRig;
    s3ExitSign = new THREE.Mesh(new THREE.BoxGeometry(20, 5, 1.2), new THREE.MeshBasicMaterial({ color: 0xff4a3c, toneMapped: false }));
    s3ExitSign.position.set(exP.x, S3.H - 6, exP.z + 3); s3WorldRoot.add(s3ExitSign);
    s3ExitLight = new THREE.PointLight(0xff5040, 0.9, 240, 2);
    s3ExitLight.position.set(exP.x, S3.H - 8, exP.z + 6); scene.add(s3ExitLight);
    registerStageLight('campaign-3', s3ExitLight);

    // --- Lampu per-ruangan: SELALU MENYALA (mekanisme "mati lampu" + selubung
    // hitam dihapus 2026-08-11, permintaan user) ---
    s3Lamps = [];
    const addLamp = (c, r, color, inten, dist, c0, r0, c1, r1) => {
        const p = s3Cell(c, r);
        const L = new THREE.PointLight(color, inten, dist, 2);
        L.position.set(p.x, S3.H - 3, p.z); scene.add(L);
        registerStageLight('campaign-3', L);
        const lm = { L, base: inten, x0: S3.x0 + c0 * S3.CELL, x1: S3.x0 + (c1 + 1) * S3.CELL, z0: S3.z0 + r0 * S3.CELL, z1: S3.z0 + (r1 + 1) * S3.CELL };
        s3Lamps.push(lm); return lm;
    };
    addLamp(3, 4, 0xffd9a0, 0.9, 220, 1, 1, 6, 10);         // 0 tangga (kiri-atas)
    addLamp(13, 4, 0xffe2b8, 0.9, 320, 8, 1, 18, 8);        // 1 ruang B
    addLamp(24, 4, 0xffd9a0, 0.85, 300, 19, 1, 29, 8);      // 2 ruang C
    addLamp(34, 4, 0xffe2b8, 0.9, 320, 30, 1, 38, 8);       // 3 ruang D
    addLamp(10, 17, 0xbfe4ff, 0.85, 320, 9, 11, 12, 20);    // 4 lift area
    addLamp(21, 15, 0xffe2b8, 0.85, 460, 14, 11, 28, 20);   // 5 chamber tengah
    addLamp(20, 24, 0xffe2b8, 0.85, 460, 12, 21, 31, 28);   // 6 tengah-bawah (jalur pintu blast)
    addLamp(5, 24, 0xffc890, 0.85, 320, 1, 21, 10, 28);     // 7 SUPPLY (W)
    addLamp(35, 24, 0xbfe4ff, 0.85, 320, 33, 21, 38, 28);   // 8 toilet (R)
    addLamp(11, 34, 0xff9a5a, 0.95, 640, 1, 30, 19, 38);    // 9 PABRIK X (barat)
    addLamp(29, 34, 0xff9a5a, 0.95, 640, 20, 30, 38, 38);   // 10 PABRIK X (timur)

    // === 5 TERMINAL HACK (2026-07-28) — SEBELUM bake nav supaya robot memutari
    // konsolnya (perabot pejal WAJIB ikut ter-bake, aturan CLAUDE.md). SENGAJA di
    // luar `staticProps`: warnanya berubah runtime, jadi tak boleh ikut dilas
    // addMergedStatic. ===
    s3Terms = S3_TERMINALS.map(def => {
        const p = s3Cell(def.c + 0.5, def.r);          // pusat pasangan 2 sel
        const t = buildHackTerminal(def.face);
        t.group.position.set(p.x, 0, p.z);
        s3WorldRoot.add(t.group);
        const sp = s3Cell(def.sc, def.sr);             // titik BERDIRI (pemicu hack)
        const blocker = {
            x: p.x, z: p.z, hx: S3.CELL, hz: S3.CELL / 2,
            axx: 1, axz: 0, azx: 0, azz: 1, rad: Math.hypot(S3.CELL, S3.CELL / 2),
            top: 11, standable: false,
        };
        blockers.push(blocker);
        return { def, group: t.group, screens: t.screens, cx: p.x, cz: p.z, sx: sp.x, sz: sp.z, blocker, state: 'locked' };
    });

    // === RAMBU PINTU BLAST (2026-07-28, permintaan user "beri lampu di pintu utama
    // itu seperti di pintu lain"): papan + PointLight, MERAH selama terkunci dan
    // HIJAU begitu terbuka. Sengaja BUKAN anak grup pintu agar rambunya tetap
    // di ambang ketika kedua daun bergeser masuk ke sisi dinding. ===
    const sgP = s3Cell((S3_PLUS.c0 + S3_PLUS.c1) / 2, S3_PLUS.r);
    s3DoorSign = new THREE.Mesh(new THREE.BoxGeometry(16, 4, 1.2),
        new THREE.MeshBasicMaterial({ color: HACK_LOCKED, toneMapped: false }));
    s3DoorSign.position.set(sgP.x, S3.H - 6, sgP.z - (S3.CELL / 2 + 2));
    s3WorldRoot.add(s3DoorSign);
    s3DoorLight = new THREE.PointLight(HACK_LOCKED, 0.9, 220, 2);
    s3DoorLight.position.set(sgP.x, S3.H - 8, sgP.z - (S3.CELL / 2 + 5));
    scene.add(s3DoorLight);
    registerStageLight('campaign-3', s3DoorLight);

    // GABUNG perabot statis jadi belasan mesh (blockers/nav tak tersentuh).
    s3StaticBatch = addMergedStatic(s3WorldRoot, staticProps);

    // Bake nav-grid (blocker mesin sudah masuk → robot memutar; pintu blast BELUM)
    const half = S3.CELL / 2;
    s3Nav = makeNavGrid(S3.x0, S3.z0, half, S3.G * 2, S3.ROWS * 2, (x, z) => {
        if (!stage3Walk(x, z, 3)) return false;
        _v3.set(x, 0, z); resolve(_v3, 3, 0);
        return Math.abs(_v3.x - x) + Math.abs(_v3.z - z) < 0.01;
    });

    // === PINTU BLAST '+' (SETELAH bake nav → sel bukaan tetap walkable di nav;
    // blocker per-frame memblok sampai hancur, lalu di-splice) ===
    const dp = s3Cell((S3_PLUS.c0 + S3_PLUS.c1) / 2, S3_PLUS.r);
    s3DoorCX = dp.x; s3DoorCZ = dp.z;
    const dw = (S3_PLUS.c1 - S3_PLUS.c0 + 1) * S3.CELL;
    s3Door = buildBlastDoor(dw);
    s3Door.position.set(dp.x, 0, dp.z);
    s3WorldRoot.add(s3Door);
    s3DoorBlocker = { x: dp.x, z: dp.z, hx: dw / 2, hz: S3.CELL / 2, axx: 1, axz: 0, azx: 0, azz: 1, rad: Math.hypot(dw / 2, S3.CELL / 2), top: S3.H, standable: false };
    blockers.push(s3DoorBlocker);

    registerCampaignWorldRoot({
        key: 'campaign-3', root: s3WorldRoot, lightsKey: 'campaign-3',
        bounds: { x0: S3.x0 - sizeX, x1: S3.x0 + sizeX * 2, z0: S3.z0 - sizeZ, z1: S3.z0 + sizeZ * 2 },
        warmupViews: [{ x: cx, y: 0, z: cz }, s3Cell(S3_START.c, S3_START.r)],
    });
}

// ===== ROBOT SPAWN (langsung mengejar) + kelas ACAK BERBOBOT =====
// Campuran kelas = CFG.campaign.stage3.classMix (2026-07-30, permintaan user:
// C 70% / B 20% / A 10% — sebelumnya hardcode C50/B25/A25). Bobotnya
// dinormalkan, jadi user boleh menaruh angka apa pun di config (tak harus
// berjumlah 1) dan urutan undiannya tetap C -> B -> A.
function randClass3() {
    const M = (CFG.campaign.stage3 && CFG.campaign.stage3.classMix) || {};
    const wC = M.C != null ? M.C : 0.7, wB = M.B != null ? M.B : 0.2, wA = M.A != null ? M.A : 0.1;
    const total = wC + wB + wA;
    if (!(total > 0)) return 'C';
    const r = Math.random() * total;
    return r < wC ? 'C' : r < wC + wB ? 'B' : 'A';
}
function s3SpawnChaser(cell, cls) {
    const m = s3Machines.find(q => q.spawn === cell);
    if (m) return s3SpawnFromMachine(m, cls);
    const p = s3Cell(cell.c, cell.r);
    _v3.set(p.x + rand(-5, 5), 0, p.z + rand(-5, 5));
    resolve(_v3, 4, 0);
    if (!stage3Walk(_v3.x, _v3.z, 4)) _v3.set(p.x, 0, p.z);
    spawnCampaignRobot(_v3.x, _v3.z, 3, cls);
    const z = robots[robots.length - 1];
    z.state = 'chasing'; z.groundY = 0;   // langsung kejar (bukan idle)
    // Animasi MUNCUL: mulai dari mesh nyaris nol lalu tumbuh (s3TickSpawns) +
    // kilat teal & debu di titik keluar. Skala logika (z.scl) tak diubah.
    const base = z.scl || 1;
    z.mesh.scale.setScalar(base * RISE_MIN);
    s3Rising.push({ z, t: 0, base });
    spawnGroundPuff(_v3.x, _v3.z, PAL.tech, 7, 0.6);
    spawnBloodBurst(_v3.x, 7, _v3.z, 0, 0, 5, 0.7, 6.283, PAL.tech);
}

// Robot pabrik lari keluar lewat pintu mesinnya, lalu langsung mengejar.
let s3Exits = [];
function s3SpawnFromMachine(m, cls) {
    const side = rand(-6, 6), fx = Math.sin(m.baseYaw), fz = Math.cos(m.baseYaw);
    _v3.set(m.cx + fx * 27 + fz * side, 0, m.cz + fz * 27 - fx * side);
    spawnCampaignRobot(m.cx, m.cz, 3, cls);
    s3Exits.push(beginMachineExit(robots[robots.length - 1], m.rig,
        { x: m.cx, z: m.cz, y: 0, yaw: m.baseYaw }, { x: _v3.x, z: _v3.z }, EXIT_SEC));
}

const RISE_MIN = 0.12;   // skala awal saat robot mulai "tercetak"

// Lepas antrean spawn (satu robot tiap spawnGapSec) + majukan animasi tumbuh.
// Dipanggil tiap frame dari updateMode.
function s3TickSpawns(dt) {
    const S = CFG.campaign.stage3;
    if (s3Queue.length) {
        s3QueueT -= dt;
        while (s3QueueT < 0 && s3Queue.length) {
            const e = s3Queue.shift();
            s3SpawnChaser(e.cell, e.cls);
            s3QueueT += S.spawnGapSec;
        }
    }
    for (let i = s3Exits.length - 1; i >= 0; i--)
        if (stepMachineExit(s3Exits[i], dt) !== 'run') s3Exits.splice(i, 1);
    for (let i = s3Rising.length - 1; i >= 0; i--) {
        const r = s3Rising[i];
        // Robot keburu mati saat masih tumbuh: kembalikan skala penuh supaya
        // mayat/gib-nya tidak kerdil, lalu keluarkan dari daftar.
        if (r.z.hp <= 0 || robots.indexOf(r.z) < 0) {
            r.z.mesh.scale.setScalar(r.base);
            s3Rising.splice(i, 1);
            continue;
        }
        r.t += dt;
        const k = Math.min(1, r.t / S.spawnRiseSec);
        const e = 1 - (1 - k) * (1 - k);   // easeOut — cepat di awal, melunak di akhir
        r.z.mesh.scale.setScalar(r.base * (RISE_MIN + (1 - RISE_MIN) * e));
        if (k >= 1) { r.z.mesh.scale.setScalar(r.base); s3Rising.splice(i, 1); }
    }
}

// Antre satu robot (bukan spawn langsung) — dipakai kedua gelombang.
function queueSpawn(cell, cls) { s3Queue.push({ cell, cls }); }

// ===== HIT-PELURU DESTRUCTIBLE (pola tankBulletHits): peluru PLAYER (array
// `bullets`) merusak target lalu dihapus; explosive = damage langsung + boom. =====
function s3ApplyBulletDamage(b, bx, bz, apply) {
    if (b.explosive) {
        queueBoom(b.mesh.position.x, b.mesh.position.y, b.mesh.position.z, b.explodeR, false, 0, b.damage, b.boomSfx);
        apply(b.damage != null ? b.damage : CFG.grenade.damage);
    } else {
        const dmg = (b.damage != null ? b.damage : CFG.weapons.bulletDamage) * (player.dmgMul || 1);
        stats.hits++;
        apply(dmg);
        spawnBloodBurst(bx, 12 + Math.random() * 6, bz, b.dir.x, b.dir.z, 2, 0.5, 1.4, 0xffb24a);
    }
}
// PINTU BLAST menghalangi peluru selagi TERTUTUP (2026-07-28). Dulu bukaan '+'
// bukan dinding di grid — peluru menembusnya begitu saja dan itu tak apa karena
// pintunya memang sedang DITEMBAK. Sekarang pintunya tak bisa dirusak, jadi ia
// harus berlaku seperti dinding pejal sampai terbuka.
function s3DoorBlocksSeg(x0, z0, x1, z1) {
    return !s3DoorOpen && segHitsRect(x0, z0, x1, z1, s3DoorCX, s3DoorCZ, 30, 9);
}
function s3PathWalkable(x, z, radius = 0) {
    if (!doorsWalkable(s3doors, x, z, radius)) return false;
    return s3DoorOpen || Math.abs(x - s3DoorCX) >= 30 + radius
        || Math.abs(z - s3DoorCZ) >= 9 + radius;
}
// GELOMBANG robot fase door: 6 dari TANGGA + 6 dari LIFT. DIANTRE (bukan
// serentak) — dilepas satu per satu oleh s3TickSpawns.
function spawnDoorWave() {
    // Seluruh populasi stage 3 datang dari gelombang, jadi `robotCountMul`
    // (2026-08-16, permintaan user: 30% lebih banyak) bekerja di sini.
    const n = scaleRobotCount(CFG.campaign.stage3.gateWaveCount, 3);
    for (let k = 0; k < n; k++) { queueSpawn(S3_STAIRS_SPAWN, randClass3()); queueSpawn(S3_LIFT_SPAWN, randClass3()); }
}
// GELOMBANG robot fase machines: machineWaveCount robot PER MESIN yang masih
// hidup, keluar berurutan dari hatch tiap mesin (diantre juga).
function spawnMachineWave() {
    const n = scaleRobotCount(CFG.campaign.stage3.machineWaveCount, 3);
    for (let k = 0; k < n; k++) for (const m of s3Machines) if (m.alive && m.deployed) queueSpawn(m.spawn, randClass3());
}
function s3MachineBulletHits() {
    const R2 = CFG.campaign.stage3.machineHitRadius ** 2;
    for (let j = bullets.length - 1; j >= 0; j--) {
        const b = bullets[j], bx = b.mesh.position.x, bz = b.mesh.position.z;
        let hit = null;
        for (const m of s3Machines) {
            // Mesin yang masih di dalam silo tak tergambar → tak bisa ditembak.
            if (!m.alive || !m.deployed) continue;
            if (segPointDist2(b.px, 0, b.pz, bx, 0, bz, m.cx, 0, m.cz) < R2) { hit = m; break; }
        }
        if (hit) {
            s3ApplyBulletDamage(b, bx, bz, (dmg) => { hit.hp -= dmg; hit.hitT = 1; });
            scene.remove(b.mesh); bullets.splice(j, 1);
        }
    }
}
// ===== TERMINAL HACK: rambu, pemicu, penyelesaian (2026-07-28) =====
// Warnai layar tiap terminal menurut urutan acak: KUNING sudah, HIJAU giliran
// sekarang, MERAH belum. Hanya `color.setHex` material Basic → tanpa recompile.
function s3PaintTerminals() {
    s3Terms.forEach(t => { t.state = 'locked'; });
    for (let k = 0; k < s3HackOrder.length; k++) {
        const t = s3Terms[s3HackOrder[k]];
        if (!t) continue;
        t.state = k < s3HackIdx ? 'done' : (k === s3HackIdx ? 'ready' : 'locked');
    }
    for (const t of s3Terms) {
        const hex = t.state === 'done' ? HACK_DONE : t.state === 'ready' ? HACK_READY : HACK_LOCKED;
        for (const m of t.screens) m.material.color.setHex(hex);
    }
}
// Terminal yang SEDANG jadi giliran (null bila kelimanya sudah selesai).
function s3ActiveTerm() {
    if (s3HackIdx >= s3HackOrder.length) return null;
    return s3Terms[s3HackOrder[s3HackIdx]] || null;
}
// Hack SELESAI: layar jadi kuning, lepas SATU gelombang robot (aturan lama:
// gateWaveCount dari tangga + gateWaveCount dari lift, langsung mengejar), lalu
// giliran pindah ke terminal berikutnya. TIDAK ada respawn otomatis — gelombang
// berikutnya baru ada setelah hack berikutnya SELESAI (permintaan user).
function s3FinishHack() {
    s3Hacking = false;
    s3HackArmed = true;   // giliran pindah ke terminal LAIN = pemicu baru (tak perlu menjauh)
    s3HackIdx++;
    s3PaintTerminals();
    spawnDoorWave();
    const need = s3HackOrder.length;
    if (s3HackIdx === 1) queueS3Dialogue('firstHack');
    if (s3HackIdx === need) queueS3Dialogue('allHacked');
    const left = need - s3HackIdx;
    if (left > 0) {
        showStageMsg(`TERMINAL BREACHED (${s3HackIdx}/${need}) — hostiles inbound! Find the next terminal.`, 4200);
    }
    updateUI();
}
// ===== ALARM HACK GAGAL (2026-07-28, permintaan user) =====
// ICE TRACE minigame habis → alarm lantai pabrik menyala: `alarmHordeCount`
// robot kelas C muncul DI LUAR PANDANGAN KAMERA lalu langsung memburu player,
// dan terminalnya TERKUNCI `alarmCooldownSec` detik — player harus membereskan
// mereka dulu. Sel TANGGA & LIFT jadi cadangan bila titik luar-layar kurang.
function s3AlarmHorde() {
    const H = CFG.campaign.hack;
    s3HackCd = H.alarmCooldownSec || 0;
    s3HackArmed = false;
    spawnAlarmHorde(3, {
        count: H.alarmHordeCount || 0, walkable: stage3Walk, resolve, scratch: _v3,
        cls: randClass3,   // skuad alarm ikut classMix stage 3 (dulu seragam kelas C)
        minUnits: H.alarmSpawnMinUnits, maxUnits: H.alarmSpawnMaxUnits,
        cellFn: s3Cell,
        fallbackSpots: [[S3_STAIRS_SPAWN.c, S3_STAIRS_SPAWN.r], [S3_LIFT_SPAWN.c, S3_LIFT_SPAWN.r]],
    });
    showStageMsg('ALARM TRIGGERED — the terminal locked you out and a hunter squad is inbound! '
        + `Clear them out; it reboots in ${Math.round(s3HackCd)}s.`, 5000);
}

// Terminal terakhir beres → PINTU BLAST TERBUKA kiri/kanan, rambu jadi HIJAU.
function s3OpenDoor() {
    s3DoorOpen = true;
    playDoorSFX(true, s3DoorCX, s3DoorCZ);   // pintu blast memakai klip pintu yang sama
    const i = blockers.indexOf(s3DoorBlocker);
    if (i !== -1) blockers.splice(i, 1);
    if (s3DoorSign) s3DoorSign.material.color.setHex(HACK_READY);
    if (s3DoorLight) s3DoorLight.color.setHex(HACK_READY);
    spawnGroundPuff(s3DoorCX, s3DoorCZ, PAL.tech, 12, 2);
    addCamShake(4);
}

// ===== SEKUENS PENGERAHAN MESIN (2026-08-13, permintaan user) ===============
// Dipicu pada frame PINTU BLAST terbuka, bukan saat player masuk ruang pabrik:
// yang diminta user adalah "setelah pintu utama terbuka". Karena player saat itu
// masih di ruangan lain melawan gelombang hack terakhir, kamera TIDAK diambil
// alih — dramanya lewat guncangan/suara berskala jarak + strobo bay + geometri.

// Skala jarak: penuh di dekat bay, tak pernah nol (gedungnya bergetar semua),
// jadi player di ujung utara tetap tahu ada sesuatu yang bangkit di bawah.
function s3DeployFalloff(cx, cz) {
    const d = Math.hypot(camera.position.x - cx, camera.position.z - cz);
    return 0.28 + 0.72 / (1 + Math.max(0, d - 140) / 260);
}
function s3DeployShake(m, amp) { addCamShake(amp * s3DeployFalloff(m.cx, m.cz)); }
function s3DeploySFX(m, sfx, vol) { playSFX(sfx, vol * s3DeployFalloff(m.cx, m.cz)); }
// Cincin debu di bibir bay (dipakai beberapa babak; radius 15 = `half` bay).
function s3BayPuffs(m, color, scale, n = 4) {
    for (let i = 0; i < n; i++) {
        const a = (i + 0.5) / n * Math.PI * 2 + s3DeployT;
        spawnGroundPuff(m.cx + Math.cos(a) * 15, m.cz + Math.sin(a) * 15, color, scale, 0.8);
    }
}

function s3BeginDeploy() {
    if (s3DeployT >= 0) return;
    s3DeployT = 0; s3DeployFxT = 0;
    for (const m of s3Machines) { m.deployPhase = 'idle'; m.deployed = false; }
}
// Semua mesin (yang masih hidup) sudah selesai terpasang? Gerbang untuk gelombang
// mesin + hit-peluru: mesin yang masih di dalam silo tak boleh ditembak/berproduksi.
function s3DeployReady() {
    if (!s3Machines.length) return false;
    return s3Machines.every(m => m.deployed || !m.alive);
}
function s3MachineSolid(m, on) {
    const i = blockers.indexOf(m.blocker);
    if (on && i === -1) blockers.push(m.blocker);
    else if (!on && i !== -1) blockers.splice(i, 1);
}

// Beat satu kali tiap pergantian babak — inilah "sutradara"-nya. `lead` = mesin
// pertama; hanya dia yang berhak menulis ke HUD supaya pesannya tak dobel.
function s3DeployBeat(m, phase, lead) {
    if (phase === 'warn') {
        s3DeploySFX(m, sfxAlarm, 0.55);
        s3DeployShake(m, 2.4);
        s3BayPuffs(m, PAL.amberDim, 5, 4);
        // Player biasanya masih di ruangan lain melawan gelombang hack terakhir:
        // tanpa baris ini, guncangan + alarm dari lantai pabrik tak punya sebab.
        if (lead) showStageMsg('WARNING — FABRICATION BAYS UNSEALING UNDER THE FACTORY FLOOR', 4200);
    } else if (phase === 'hatch') {
        s3DeploySFX(m, sfxRamp, 0.7);
        s3DeployShake(m, 5.5);
        s3BayPuffs(m, PAL.concrete, 9, 6);
        spawnBloodBurst(m.cx, 3, m.cz, 0, 0, 8, 0.7, 6.283, PAL.amberDim);
    } else if (phase === 'rise') {
        // Mesin mulai menembus lantai → ia TERLIHAT, jadi ia MENGHALANGI lagi.
        s3MachineSolid(m, true);
        s3DeploySFX(m, sfxSlam, 0.6);
        s3DeployShake(m, 7.5);
        spawnGroundPuff(m.cx, m.cz, PAL.tech, 17, 1);
        spawnBloodBurst(m.cx, 5, m.cz, 0, 0, 12, 1.05, 6.283, PAL.tech);
        if (lead) showStageMsg('ASSEMBLY RIGS RISING — clear the bay platforms!', 4000);
    } else if (phase === 'lock') {
        s3DeploySFX(m, sfxClamp, 0.8);
        s3DeployShake(m, 11);
        s3BayPuffs(m, PAL.concrete, 12, 8);
        spawnBloodBurst(m.cx, 4, m.cz, 0, 0, 14, 1.2, 6.283, PAL.hazard);
    } else if (phase === 'online') {
        m.deployed = true;
        s3DeploySFX(m, sfxPowerUp, 0.8);
        s3DeployShake(m, 4);
        spawnGroundPuff(m.cx, m.cz, PAL.tech, 22, 1.2);
        spawnBloodBurst(m.cx, 9, m.cz, 0, 0, 16, 1.1, 6.283, PAL.tech);
    }
}

// Jalankan jam sekuens + pose tiap bay/mesin. Dipanggil tiap frame dari updateMode
// begitu pintu terbuka; berhenti sendiri setelah babak terakhir.
function s3TickDeploy(dt) {
    if (s3DeployT < 0 || !s3Machines.length) return;
    const cfg = CFG.campaign.stage3, S = deployActSecs(cfg);
    const wasReady = s3DeployReady();
    s3DeployT += dt;
    s3DeployFxT += dt;
    let anyRising = false;
    for (let i = 0; i < s3Machines.length; i++) {
        const m = s3Machines[i];
        // Bangkai membeku di tempat: tak ada beat, tak ada pose ulang.
        if (!m.alive) continue;
        const st = deployPhaseAt(cfg, s3DeployT - i * S.stagger);
        if (st.phase !== m.deployPhase) {
            m.deployPhase = st.phase;
            if (st.phase === 'done') m.deployed = true;
            else s3DeployBeat(m, st.phase, i === 0);
        }
        const y = poseMachineBay(m.bay, st.phase, st.k, s3DeployT);
        m.group.position.y = y;
        m.group.rotation.y = m.baseYaw + deploySpin(st.phase, st.k);
        if (st.phase === 'rise') {
            anyRising = true;
            s3DeployShake(m, 2.6);
        }
    }
    // Debu berkelanjutan selagi badan mesin merangkak keluar dari silo.
    if (anyRising && s3DeployFxT >= 0.28) {
        s3DeployFxT = 0;
        for (const m of s3Machines) if (m.alive && m.deployPhase === 'rise') s3BayPuffs(m, PAL.concrete, 7, 3);
    }
    if (!wasReady && s3DeployReady())
        showStageMsg(`ROBOT FACTORIES ONLINE — destroy all ${s3Machines.length} machines!`, 4600);
}
function s3DestroyMachine(m) {
    m.alive = false;
    m.deployed = true;   // bangkai tak lagi menahan gerbang gelombang/hit-peluru
    // BANGKAI TETAP DI LAYAR (2026-08-09, permintaan user): rangkanya menjadi
    // hitam gosong dengan part terlepas, jadi collider-nya juga TETAP terpasang
    // — aturan "yang terlihat itulah yang menghalangi".
    wreckSpawnMachine(m.rig);
    killMachineBay(m.bay);   // dudukannya ikut mati (rambu gelap, lampu padam)
    // Mesin hancur = berhenti memproduksi: batalkan robot yang masih ANTRE keluar
    // dari hatch-nya (identitas cell = objek m.spawn yang sama saat di-queue).
    s3Queue = s3Queue.filter(e => e.cell !== m.spawn);
    addScore(CFG.robot.score.specialKill);
    spawnMachineWreckFx(m.cx, m.cz);
    updateUI();
}

// SUPPLY: ruang W (6 ammo + 3 medkit) + ruang PABRIK X (DIGANDAKAN: 8 ammo + 4 medkit).
function placeSupplies() {
    const put = (w, c, r) => { const p = s3Cell(c, r); spawnAmmoDrop(p.x, p.z, w, 1e9); };
    const med = (c, r) => { const p = s3Cell(c, r); spawnMedkitDrop(p.x, p.z, 1e9); };
    // W supply (c1-10 r21-28): 6 paket amunisi (campur 4 jenis) + 3 medkit
    put('rifle', 3, 22); put('shotgun', 6, 23); put('pistol', 3, 26);
    put('launcher', 8, 27); put('rifle', 5, 25); put('shotgun', 7, 22);
    med(4, 28); med(9, 24); med(2, 27);
    // PABRIK X (rows 30-38) DIGANDAKAN: 8 paket amunisi + 4 medkit tersebar
    put('rifle', 10, 31); put('shotgun', 30, 31); put('rifle', 14, 37); put('pistol', 26, 37);
    put('launcher', 8, 34); put('rifle', 32, 34); put('shotgun', 6, 31); put('launcher', 34, 31);
    med(12, 33); med(28, 33); med(16, 36); med(24, 36);
}

// ===== BAREL PELEDAK (SECOND-IMPROVEMENT point 2): tong eksplosif di ruang pabrik
// X + ruang tengah sebelum pintu blast. Ditembak -> ledakan AoE + rambat antar
// barel. Pejal ke player saja (resolveBarrelBlock); di sel lantai terbuka. =====
const S3_BARRELS = [[12, 34], [27, 34], [19, 32], [19, 36], [19, 24]];
export function placeBarrels() {
    for (const [c, r] of S3_BARRELS) { const p = s3Cell(c, r); spawnBarrel(p.x, p.z, 0); }
}

// ===== PETI PERSEDIAAN (2026-07-26): ditembak/ditebas -> pecah, berpeluang
// berisi amunisi / uang / medkit. SETIAP RUANGAN kebagian minimal satu supaya
// player punya alasan masuk ke tiap ruangan. Pejal ke player saja (bukan nav). =====
// JUMLAH DIPERBANYAK 2026-07-26 (pass 2, permintaan user: "jangan cuma 1 per
// ruangan") — tiap ruangan 2-4 peti; ruang PABRIK X tetap di pinggir arena.
const S3_CRATES = [
    [5, 9], [3, 10],            // ruang tangga
    [10, 3], [17, 7], [18, 3],  // ruang B
    [21, 2], [28, 7], [29, 4],  // ruang C
    [38, 4], [34, 7], [38, 2],  // ruang D
    [12, 13], [12, 17],         // area lift
    [17, 13], [26, 18], [28, 19], [15, 12],     // chamber tengah
    [14, 22], [29, 27], [12, 26], [25, 28],     // tengah-bawah
    [7, 26], [5, 27],           // ruang SUPPLY (W)
    [34, 22], [34, 28],         // toilet (R)
    [8, 31], [15, 37], [2, 38], [4, 30],        // PABRIK X barat
    [24, 31], [31, 37], [38, 37], [28, 30],     // PABRIK X timur
];
export const s3CrateCount = S3_CRATES.length;   // smoke test
export function placeCrates() {
    for (const [c, r] of S3_CRATES) { const p = s3Cell(c, r); spawnCrate(p.x, p.z, 0); }
}

export const stage3Scene = {
    id: 'campaign-3',
    lightsKey: 'campaign-3',

    // Kamera KHUSUS stage 3 (2026-07-21, permintaan user): memandang dari BARAT
    // LAUT (NW) ke TENGGARA (SE) — z dibalik dari default barat daya. Tinggi &
    // jarak horizontal sama (pitch/zoom tetap), hanya azimuth berputar. renderer
    // `applySceneCamOffset` menerapkannya + memutakhirkan basis layar (WASD/radar).
    camOffset: { x: -70.7, y: 116, z: -70.7 },

    enter() {
        saveCampaignStage(3);
        ensureWorld();
        resetStageOccluders(S3_OCC);
        // Buang robot stage 2 yang tersisa + sisa robot stage 3 dari run sebelumnya
        for (let i = robots.length - 1; i >= 0; i--) {
            if (robots[i].stage === 2 || robots[i].stage === 3) { disposeRobot(robots[i]); scene.remove(robots[i].mesh); robots.splice(i, 1); }
        }
        placeSupplies();
        resetBarrels(); placeBarrels();   // barel peledak (bersihkan barel stage lain dulu)
        resetCrates(); placeCrates();     // peti persediaan (isi loot) di tiap ruangan
        applyLightPreset(scene, 'indoor');
        enterCityEnv();
        // RESET destructibles
        s3Phase = 'door';
        s3SpawnT = 0;
        s3Queue = []; s3QueueT = 0; s3Rising = []; s3Exits = [];   // antrean & animasi spawn bersih
        // PINTU BLAST: tertutup lagi, rambu MERAH (tak lagi punya HP — dibuka
        // oleh 5 terminal hack, bukan ditembak).
        s3DoorOpen = false; s3DoorK = 0;
        if (s3Door) { s3Door.visible = true; setSplitDoorOpen(s3Door.userData.doorRig, 0); }
        if (s3DoorSign) s3DoorSign.material.color.setHex(HACK_LOCKED);
        if (s3DoorLight) s3DoorLight.color.setHex(HACK_LOCKED);
        if (blockers.indexOf(s3DoorBlocker) === -1) blockers.push(s3DoorBlocker);
        // TERMINAL HACK: proses dibatalkan, MANA + urutannya DIACAK ULANG
        // (Fisher-Yates atas kelima terminal, lalu ambil `hackRequired` pertama —
        // 2026-08-13: cukup 3 dari 5, jadi dua sisanya mati sepanjang run ini),
        // semua layar dicat ulang menurut urutan baru.
        s3Hacking = false; s3HackArmed = true; s3HackCd = 0; s3HackIdx = 0;
        setCinematicActive(false);
        resetS3Dialogue();
        s3HackOrder = s3Terms.map((_, i) => i);
        for (let i = s3HackOrder.length - 1; i > 0; i--) {
            const j = (Math.random() * (i + 1)) | 0;
            [s3HackOrder[i], s3HackOrder[j]] = [s3HackOrder[j], s3HackOrder[i]];
        }
        s3HackOrder = s3HackOrder.slice(0, s3HackRequired());
        s3PaintTerminals();
        // MESIN: kembali TENGGELAM di silo (bukan `visible=false` — lihat catatan
        // machineDeploy.js), blocker DI-SPLICE selama tak terlihat, bay tersegel.
        s3DeployT = -1; s3DeployFxT = 0;
        for (const m of s3Machines) {
            m.hp = spawnMachineHp(); m.alive = true; m.hitT = 0;
            m.deployPhase = 'idle'; m.deployed = false;
            if (m.group) {
                m.group.visible = true;
                m.group.position.y = -MACHINE_SINK;
                m.group.rotation.y = m.baseYaw + deploySpin('idle', 0);
            }
            resetSpawnMachine(m.rig, false);
            resetMachineBay(m.bay);
            s3MachineSolid(m, false);
        }
        s3ExitOpen = false; s3ExitK = 0;
        if (s3ExitDoor) setSplitDoorOpen(s3ExitDoor.userData.doorRig, 0);
        if (s3ExitSign) { s3ExitSign.material.color.setHex(0xff4a3c); s3ExitLight.color.setHex(0xff5040); }
        s3HintT = 0;
        const sp = s3Cell(S3_START.c, S3_START.r);
        camera.position.set(sp.x, CFG.player.eyeHeight, sp.z);
        camera.quaternion.set(0, 1, 0, 0);
        player.vy = 0; player.onGround = true;
        showStageMsg(`Arrived by lift. The blast door is LOCKED — hack ${s3HackOrder.length} terminals to open it. Follow the GREEN screens.`, 5600);
        queueS3Dialogue('stageStart');
        updateUI();
    },

    // Saat modal hack mengambil alih, sembunyikan panel tanpa mereset progres
    // ketik/antrean; resumeScene akan melanjutkannya pada frame Stage 3 berikut.
    exit() { hideStageRadioDialogue(); },

    restartScene: () => stage1Scene,
    cheatSkipToStage: (n) => campaignJumpToStage(n),

    // Ganjaran kill campaign: LOOT/uang (bukan skor langsung). Lihat common.js.
    awardKill: campaignAwardKill,

    updateMode(dt) {
        updateStageOccluders(S3_OCC, dt);
        updateStageDoors(s3doors, dt);
        updateS3Dialogue(dt);
        const s3 = CFG.campaign.stage3;
        const pz = camera.position.z;
        s3TickSpawns(dt);   // lepas antrean spawn (0.3 dtk/robot) + animasi tumbuh
        s3TickDeploy(dt);   // sekuens munculnya mesin (jalan lintas fase, sejak pintu terbuka)

        if (s3Phase === 'door') {
            // === HACK TERMINAL, BERURUTAN & URUTAN ACAK (2026-07-28) ===
            // TIDAK ADA gelombang otomatis di fase ini: robot HANYA muncul saat
            // sebuah hack SELESAI, dan tak ada yang menyusul sampai hack
            // berikutnya beres (permintaan user — menggantikan respawn anti-camp
            // yang dulu berjalan selama player menembaki pintu).
            // MINIGAME HACK (2026-07-28): menempel terminal HIJAU membuka scene
            // modal puzzle sirkuit (utility/hackMinigame.js) — game DI-PAUSE
            // selama puzzle, jadi tak ada yang perlu di-tick di sini. Pemicu
            // "terisi" ulang hanya setelah player MENJAUH sekali, supaya batal/
            // gagal tidak langsung membuka puzzle lagi di tempat.
            if (!s3Hacking) {
                if (s3HackCd > 0) s3HackCd = Math.max(0, s3HackCd - dt);   // cooldown alarm berjalan
                const act = s3ActiveTerm();
                const hackRange = s3.hackRange || 13;
                const near = act && Math.hypot(camera.position.x - act.sx, pz - act.sz) < hackRange;
                const lockedNear = s3Terms.find(t => t.state === 'locked'
                    && Math.hypot(camera.position.x - t.sx, pz - t.sz) < hackRange);
                if (!lockedNear) s3InactiveDialogueArmed = true;
                else if (s3InactiveDialogueArmed) {
                    s3InactiveDialogueArmed = false;
                    queueS3Dialogue('inactiveTerminal', true);
                }
                if (!near) s3HackArmed = true;
                else if (s3HackArmed && s3HackCd <= 0) {
                    s3HackArmed = false;
                    s3Hacking = true;
                    beginHackMinigame({
                        head: `TERMINAL ${s3HackIdx + 1} / ${s3HackOrder.length} — ${act.def.room}`,
                        sub: 'Reroute the door bus: rotate the chips until the ingress port '
                            + 'links to the data core. Every breach unlocks part of the blast door.',
                        onSuccess: s3FinishHack,
                        onFail: (why) => {
                            s3Hacking = false;
                            if (why === 'abort') showStageMsg('Breach aborted — step away from the terminal and try again.', 3600);
                            else s3AlarmHorde();   // ICE TRACE habis → alarm + horde + cooldown
                        },
                    });
                }
            }
            if (s3HackIdx >= s3HackOrder.length && !s3DoorOpen) {
                // Hack terakhir = pintu LANGSUNG terbuka, dan pada frame yang sama
                // sekuens pengerahan mesin dimulai di ruang pabrik (permintaan user
                // 2026-08-13: "jika komputer ke-3 sudah dihack maka langsung buka
                // pintu ... maka buat animasi munculnya mesin spawn robot itu").
                s3OpenDoor();
                s3BeginDeploy();
                s3Phase = 'toX';
                showStageMsg('ALL TERMINALS BREACHED — blast door open. Something is coming up through the factory floor!', 4600);
            }
        } else if (s3Phase === 'toX') {
            if (pz > S3.z0 + 30 * S3.CELL) {   // masuk ruang X (lewati baris pintu 29)
                s3Phase = 'machines';
                s3SpawnT = s3.machineFirstWaveSec;   // JANGAN langsung spawn — tunda 3 dtk dulu
                // Pesan "FACTORIES ONLINE" dimiliki sekuens pengerahan (s3TickDeploy);
                // kalau player tiba sebelum sekuens usai, ia belum boleh muncul.
                if (s3DeployReady()) showStageMsg(`ROBOT FACTORIES ONLINE — destroy all ${s3Machines.length} machines!`, 4600);
                queueS3Dialogue('enterLobby');
            }
        } else if (s3Phase === 'machines') {
            s3MachineBulletHits();
            for (const m of s3Machines) if (m.alive && m.hp <= 0) s3DestroyMachine(m);
            // GELOMBANG mesin: tunda `machineFirstWaveSec` (3 dtk) sebelum yang PERTAMA,
            // lalu 4 robot PER MESIN hidup. ANTI-CAMP (2026-07-22): gelombang berikut
            // menyala saat sisa robot TURUN DI BAWAH `reinforceThreshold` (bukan 0) —
            // menyisakan 1 robot tak lagi membekukan spawn saat menghancurkan mesin.
            // Mesin yang masih naik dari silo belum berproduksi (`s3DeployReady`).
            if (s3DeployReady() && s3MachinesAlive() > 0 && !s3Queue.length && countStageRobots(3) < s3.reinforceThreshold) {
                s3SpawnT -= dt;
                if (s3SpawnT <= 0) { spawnMachineWave(); s3SpawnT = s3.respawnSec; }
            }
            if (s3MachinesAlive() === 0 && !s3Queue.length && countStageRobots(3) === 0) {
                s3Phase = 'done';
                s3ExitOpen = true;
                playDoorSFX(true, s3ExitDoor.position.x, s3ExitDoor.position.z);
                if (s3ExitSign) { s3ExitSign.material.color.setHex(0x2eff6a); s3ExitLight.color.setHex(0x39ff7a); }
                showStageMsg('ALL FACTORIES DESTROYED — the EXIT is open. Get out!', 4800);
            }
        }
        // PINTU BLAST MEMBUKA: dua daun 50:50 bergeser kiri/kanan.
        if (s3DoorOpen && s3DoorK < 1) {
            s3DoorK = Math.min(1, s3DoorK + dt / 1.3);
            const e = s3DoorK * s3DoorK * (3 - 2 * s3DoorK);   // smoothstep
            if (s3Door) setSplitDoorOpen(s3Door.userData.doorRig, e);
        }
        if (s3ExitOpen && s3ExitK < 1) {
            s3ExitK = Math.min(1, s3ExitK + dt / 0.7);
            const e = s3ExitK * s3ExitK * (3 - 2 * s3ExitK);
            if (s3ExitDoor) setSplitDoorOpen(s3ExitDoor.userData.doorRig, e);
        }
        // Kilat sensor mesin tertembak (merah → putih, memudar). Rig-nya MENYALA
        // sejak babak `rise` — mesin yang baru saja naik dengan dramatis tak boleh
        // langsung kembali diam hanya karena player belum menginjak ruang pabrik.
        for (const m of s3Machines) if (m.alive) {
            if (m.hitT > 0) m.hitT = Math.max(0, m.hitT - dt * 6);
            const live = m.deployPhase === 'rise' || m.deployPhase === 'lock'
                || m.deployPhase === 'online' || m.deployed;
            if (m.deployPhase === 'rise') hum(m.rig, engHydraulic, { x: m.cx, z: m.cz }, 0.8, 0.9);
            updateSpawnMachine(m.rig, dt, live, m.hitT);
        }
    },

    playerCollide(pos, oldX, oldZ, feetY) {
        slideWalk(stage3Walk, pos, oldX, oldZ, player.radius);
        resolve(pos, propClearance(), feetY);      // perabot: radius lebih ramping (lihat propClearance)
        resolveBarrelBlock(pos, player.radius);   // barel peledak pejal ke player
        resolveCrateBlock(pos, player.radius);    // peti persediaan pejal ke player
        slideWalk(stage3Walk, pos, oldX, oldZ, player.radius);
        if (pos.x >= S3.x0 + S3_EXIT.c0 * S3.CELL && pos.x <= S3.x0 + (S3_EXIT.c1 + 1) * S3.CELL
            && pos.z >= S3.z0 + S3_EXIT.r0 * S3.CELL && pos.z <= S3.z0 + (S3_EXIT.r1 + 1) * S3.CELL) {
            if (s3Phase === 'done') beginStageTransition(stage4Scene);
            else if (Date.now() - s3HintT > 2500) { s3HintT = Date.now(); showStageMsg('THE EXIT IS SEALED — destroy the robot factories first!', 2200); }
        }
    },

    groundHeight(x, z, feetY) { return blockersGroundHeight(x, z, feetY, blockers); },

    bulletBlocked(b) {
        return (b.mesh.position.y < S3.H && s3SegHitsWall(b.px, b.pz, b.mesh.position.x, b.mesh.position.z))
            || s3DoorBlocksSeg(b.px, b.pz, b.mesh.position.x, b.mesh.position.z)
            || doorClampShot(s3doors, b);
    },

    blastBlocked(x0, z0, x1, z1, y) {
        return doorBlocksShot(s3doors, x0, z0, x1, z1, y) || s3DoorBlocksSeg(x0, z0, x1, z1);
    },

    grenadeCollide(g, oldGX, oldGZ) {
        if (!stage3Walk(g.mesh.position.x, g.mesh.position.z, NADE_R)) {
            g.mesh.position.x = oldGX; g.mesh.position.z = oldGZ;
            g.vx = -g.vx * 0.45; g.vz = -g.vz * 0.45;
        }
        resolve(g.mesh.position, NADE_R, g.mesh.position.y - NADE_R);
        if (g.mesh.position.y > S3.H - NADE_R) { g.mesh.position.y = S3.H - NADE_R; if (g.vy > 0) g.vy = -g.vy * 0.3; }
    },

    robotAI(z, dt, step) {
        if (z.machineBirth) { z.state = 'idle'; z.moving = false; z.aiming = false; return {}; }
        return campaignRobotAI(z, dt, step, {
            walkable: stage3Walk, resolve, nav: s3Nav,
            los: (x1, z1, x2, z2) => s3LOS(x1, z1, x2, z2)
                && !s3DoorBlocksSeg(x1, z1, x2, z2)
                && !doorBlocksShot(s3doors, x1, z1, x2, z2, 8),
            pathWalkable: s3PathWalkable,
            doorBlock: (pos, r) => resolveDoors(s3doors, pos, r)
        });
    },

    clampRobot(z, oldX, oldZ) {
        campaignClampRobot(z, oldX, oldZ, { walkable: stage3Walk, resolve, doorBlock: (pos, r) => resolveDoors(s3doors, pos, r) });
    },

    clampDropPos(x, z) { return [x, z]; },

    hudStatus() {
        switch (s3Phase) {
            case 'door': {
                if (s3Hacking) return 'Breach the terminal';
                if (s3HackCd > 0) return 'Survive the alarm while the terminal reboots';
                return 'Find and hack the active terminal';
            }
            case 'toX': return s3DeployReady()
                ? 'Push into the factory hall'
                : 'Wait for the fabrication bays to unseal';
            case 'machines': return s3DeployReady()
                ? 'Destroy the robot factories'
                : 'Hold while the factories rise';
            default: return 'Find the open exit and escape';
        }
    },

    radarLandmarks(plot) {
        let tx, tz, col;
        if (s3Phase === 'done') { const e = s3Cell((S3_EXIT.c0 + S3_EXIT.c1) / 2, S3_EXIT.r1); tx = e.x; tz = e.z; col = '#2eff6a'; }
        else if (s3Phase === 'machines') {
            let best = null, bd = 1e9;
            for (const m of s3Machines) if (m.alive) { const d = Math.hypot(m.cx - camera.position.x, m.cz - camera.position.z); if (d < bd) { bd = d; best = m; } }
            if (best) { tx = best.cx; tz = best.cz; col = '#ff5040'; }
        } else {
            // Fase door: tunjuk TERMINAL yang sedang jadi giliran (hijau) — kalau
            // kelimanya sudah beres, tunjuk pintu blast yang kini terbuka.
            const act = s3ActiveTerm();
            if (act) { tx = act.cx; tz = act.cz; col = '#2eff6a'; }
            else { tx = s3DoorCX; tz = s3DoorCZ; col = '#2eff6a'; }
        }
        if (tx != null) plot(tx - camera.position.x, tz - camera.position.z, col, 5, true);
    },
};
