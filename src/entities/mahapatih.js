// M-0 MAHAPATIH — final Campaign boss. Entitas ini sengaja mandiri: tidak
// pernah masuk `robots`, tidak meminjam state Monas Survival, dan memiliki
// seluruh hit-volume, projectile, telegraph, hardline, serta wreck-nya sendiri.
// Semua pool dibuat saat createMahapatih(), bukan pada serangan pertama.

import { CFG } from '../core/config.js';
import { recordBossAchievement } from '../core/achievements.js';
import { scene, camera, addCamShake } from '../core/renderer.js';
import { stats, player, addScore } from '../core/state.js';
import { queueBoom, damagePlayerElectric } from './robots.js';
import { setAvatarElectricHit } from './playerAvatar.js';
import { buildMahapatihCombatFx, updateMahapatihElectric, poseMahapatihBlade } from './mahapatihCombatFx.js';
import { explodeAt, spawnGroundPuff } from './effects.js';
import { mortarShell } from './tank.js';
import {
    buildMahapatihDeath, resetMahapatihDeath, warmMahapatihDeath,
    beginMahapatihDeath, updateMahapatihDeath, mahapatihDeathDebug,
} from './mahapatihDeath.js';
import { segPointDist2, clamp } from '../utils/math.js';
import { PAL, EMISSIVE_MAX, dress } from '../world/palette.js';
import { mergeObjectInPlace } from '../utils/meshBatch.js';
import {
    playSFX, hum, stopLoopSFX, sfxEnergySlash, sfxMeleeHit, sfxTankIncoming, sfxTankMG, sfxTankMortar, sfxTankBlast,
    sfxTankExplode, sfxEnergyCannon, sfxVehicleExplode, sfxSlam, sfxZap, sfxRoar, sfxPowerUp, sfxStomp, sfxHorn,
    engChassis, engReactor, engElectric,
} from '../utils/sfx.js';
import { batchRig } from '../utils/rigBatch.js';

const UP = new THREE.Vector3(0, 1, 0);
const tmp = new THREE.Vector3();
const muz = new THREE.Vector3();   // titik moncong; terpisah dari `tmp`

const bossCfg = () => CFG.campaign.bosses.mahapatih;

// Bukaan cangkang siege. Nilai visual murni, jadi tetap di kode seperti amplitudo
// animasi lain — tidak ada gameplay yang membacanya.
const SHELL_OPEN_X = 30;    // seberapa jauh tiap paruh menggeser ke luar
const SHELL_ROLL = 0.66;    // rebah ke luar
const SHELL_DROP = 5;       // ambruk ke tanah

// ===== CHASSIS FASE 1 = PANSER 6x6 (2026-09-04, permintaan user) ===========
// Dulu fase siege berjalan dengan EMPAT KAKI; user meminta bentuknya diganti
// menjadi kendaraan beroda 6x6 seperti Pindad Anoa. Angka-angka di bawah adalah
// ukuran lambung yang DIGAMBAR — volume tembak/tabrak diturunkan darinya
// (`form.siegeBody`), jadi badan panjang ini tidak bisa lagi diwakili lingkaran.
const HULL_HW = 23;          // setengah lebar lambung (46)
const HULL_HL = 42;          // setengah panjang lambung (84)
const WHEEL_R = 10;          // jari-jari ban; sumbu roda duduk di y = WHEEL_R
const WHEEL_W = 7.5;
const WHEEL_X = 20.5;        // jarak sumbu roda dari garis tengah
// Gandar: DEPAN = +z (arah hadap boss). Dua gandar belakang berdekatan (tandem)
// persis seperti Anoa, jadi jaraknya sengaja tidak sama rata.
const AXLE_Z = Object.freeze([27, -2, -25]);
const WHEEL_OUT = WHEEL_X + WHEEL_W / 2;   // muka ban terluar
const STEER_MAX = 0.42;      // batas mekanis belok roda depan
const STEER_GAIN = 0.9;      // laju yaw -> sudut belok
const STEER_EASE = 6;        // kelambanan setir
const SUSPENSION = 0.85;     // ayun suspensi saat berjalan

function mesh(parent, geo, mat, x, y, z, rx = 0, ry = 0, rz = 0) {
    const m = new THREE.Mesh(geo, mat);
    m.position.set(x, y, z); m.rotation.set(rx, ry, rz);
    m.castShadow = true; m.receiveShadow = true; parent.add(m); return m;
}

function box(parent, mat, sx, sy, sz, x, y, z, rx = 0, ry = 0, rz = 0) {
    return mesh(parent, new THREE.BoxGeometry(sx, sy, sz), mat,
        x, y, z, rx, ry, rz);
}

// Arah sebuah sumbu lokal setelah rotasi Euler XYZ (R = Rx*Ry*Rz). Dipakai untuk
// MEMBUKTIKAN ke mana sebuah bagian benar-benar menghadap: pada rig sebesar ini
// sebuah sudut bisa terlihat masuk akal dan tetap menunjuk 90 derajat meleset.
function axisDir(rot, v) {
    const s1 = Math.sin(rot.x), c1 = Math.cos(rot.x);
    const s2 = Math.sin(rot.y), c2 = Math.cos(rot.y);
    const s3 = Math.sin(rot.z), c3 = Math.cos(rot.z);
    return {
        x: (c2 * c3) * v[0] + (-c2 * s3) * v[1] + s2 * v[2],
        y: (c1 * s3 + s1 * s2 * c3) * v[0] + (c1 * c3 - s1 * s2 * s3) * v[1]
            + (-s1 * c2) * v[2],
        z: (s1 * s3 - c1 * s2 * c3) * v[0] + (s1 * c3 + c1 * s2 * s3) * v[1]
            + (c1 * c2) * v[2],
    };
}
const xyz = v => ({ x: v.x, y: v.y, z: v.z });

function mats() {
    return dress({
        armor: new THREE.MeshLambertMaterial({ color: PAL.gunmetal }),
        armorDark: new THREE.MeshLambertMaterial({ color: PAL.ink }),
        plate: new THREE.MeshLambertMaterial({ color: PAL.concrete }),
        steel: new THREE.MeshLambertMaterial({ color: PAL.steel }),
        ember: new THREE.MeshLambertMaterial({ color: PAL.amberDim,
            emissive: PAL.amber, emissiveIntensity: EMISSIVE_MAX * 0.52 }),
        threat: new THREE.MeshLambertMaterial({ color: PAL.hazard,
            emissive: PAL.hazard, emissiveIntensity: EMISSIVE_MAX * 0.78 }),
        core: new THREE.MeshBasicMaterial({ color: 0xff2020, toneMapped: false }),
        dark: new THREE.MeshLambertMaterial({ color: PAL.rubber }),
        glass: new THREE.MeshLambertMaterial({ color: PAL.screenBg,
            emissive: PAL.techDim, emissiveIntensity: EMISSIVE_MAX * 0.18,
            transparent: true, opacity: 0.82 }),
    });
}

/**
 * Satu roda 6x6. DUA pivot bersarang, dan urutannya yang membuatnya benar:
 * `steer` (rotation.y, hanya gandar depan) membungkus `hub` (rotation.x =
 * berguling), jadi gulingan selalu terjadi pada sumbu roda YANG SUDAH dibelokkan
 * — bukan dua sudut Euler pada satu objek, yang urutannya justru terbalik.
 * Depan boss = +z lokal, jadi sumbu ban terletak di sumbu X dan berguling maju
 * berarti rotation.x MEMBESAR (Rx memutar +y menuju +z).
 */
function buildSiegeWheel(M, sideX, index) {
    const steer = new THREE.Group();
    steer.position.set(sideX * WHEEL_X, WHEEL_R, AXLE_Z[index]);
    const hub = new THREE.Group(); steer.add(hub);
    // Seluruh isi roda ikut berputar bersama, jadi ia DILAS jadi satu: enam roda
    // beserta tapak dan bautnya kalau berdiri sendiri menambah ~80 draw call.
    const raw = new THREE.Group();
    mesh(raw, new THREE.CylinderGeometry(WHEEL_R, WHEEL_R, WHEEL_W, 14), M.dark,
        0, 0, 0, 0, 0, Math.PI / 2);
    // Tapak ban pacul (off-road), dibuat dari balok-balok keliling.
    for (let i = 0; i < 10; i++) {
        const a = (i / 10) * Math.PI * 2;
        box(raw, M.dark, WHEEL_W + 1.4, 2.2, 4.6,
            0, Math.cos(a) * (WHEEL_R - 0.6), Math.sin(a) * (WHEEL_R - 0.6),
            -a, 0, 0);
    }
    // Velg + tutup naf + baut roda.
    mesh(raw, new THREE.CylinderGeometry(WHEEL_R * 0.6, WHEEL_R * 0.6,
        WHEEL_W + 0.6, 12), M.steel, 0, 0, 0, 0, 0, Math.PI / 2);
    mesh(raw, new THREE.CylinderGeometry(3, 3, WHEEL_W + 1.6, 10), M.armorDark,
        0, 0, 0, 0, 0, Math.PI / 2);
    for (let i = 0; i < 6; i++) {
        const a = (i / 6) * Math.PI * 2;
        mesh(raw, new THREE.CylinderGeometry(0.7, 0.7, WHEEL_W + 2.2, 6), M.steel,
            0, Math.cos(a) * 5.2, Math.sin(a) * 5.2, 0, 0, Math.PI / 2);
    }
    hub.add(mergeObjectInPlace(raw, { pack: false }));
    return { steer, hub, side: sideX, index, axleZ: AXLE_Z[index],
        steers: index === 0, baseY: WHEEL_R, bobPhase: index * 2.1 + (sideX > 0 ? 1.05 : 0) };
}

function buildBlade(M, side) {
    const pivot = new THREE.Group();
    mesh(pivot, new THREE.CylinderGeometry(1.2, 1.5, 15, 7), M.steel,
        0, -8, 0, 0, 0, side * 0.11);
    // Keris-inspired silhouette: three offset blade planes, restrained rather
    // than ornamental fantasy armour.
    box(pivot, M.ember, 2.8, 14, 1.1, side * 1.2, -19, 0, 0, 0, side * 0.13);
    box(pivot, M.ember, 2.4, 12, 0.9, -side * 0.5, -30, 0, 0, 0, -side * 0.12);
    mesh(pivot, new THREE.ConeGeometry(1.45, 7, 6), M.ember,
        side * 0.9, -39, 0, 0, 0, Math.PI);
    return pivot;
}

/** Build the two physically related silhouettes used by every boss phase. */
export function buildMahapatihMesh(scale = 1) {
    const group = new THREE.Group(); group.name = 'M0-Mahapatih-Sovereign-War-Body';
    const M = mats();

    // CHASSIS TERBELAH DUA (2026-09-04, permintaan user "ketika fase 1 hancur,
    // chasis itu terbelah 2 kemudian robot itu berdiri dan keluar"). Lambungnya
    // karena itu tidak lagi satu badan yang dilas, melainkan DUA paruh cangkang
    // kiri/kanan yang masing-masing dilas sendiri. `splitBox` mengiris tiap
    // kotak lambung pada bidang x = 0, jadi geometri yang digambar tetap sama
    // persis selama paruhnya masih rapat — belahannya baru terlihat saat dibuka.
    //
    // `siege` adalah JANGKAR bangkai: saat transisi ia DILEPAS dari `group` dan
    // dipindah ke parent dunia, sehingga cangkangnya tertinggal di tempat dan
    // tidak ikut ke mana pun robotnya pergi.
    const siege = new THREE.Group(); siege.name = 'Mahapatih-Siege-Chassis';
    group.add(siege);
    const shellL = new THREE.Group(); shellL.name = 'Siege-Shell-Port';
    const shellR = new THREE.Group(); shellR.name = 'Siege-Shell-Starboard';
    siege.add(shellL); siege.add(shellR);
    const rawL = new THREE.Group(), rawR = new THREE.Group();
    // `splitBox` menerima rx karena lambung panser penuh bidang MIRING (glacis,
    // hidung bawah, atap depan). Memutar terhadap X tidak pernah memindahkan
    // koordinat x, jadi mengiris di x = 0 lalu memutar tiap potongan pada sudut
    // yang sama menghasilkan bentuk yang PERSIS sama dengan memutar balok utuh.
    const splitBox = (mat, w, h, d, cx, cy, cz, rx = 0) => {
        const lo = cx - w / 2, hi = cx + w / 2;
        for (const [raw, a, b2] of [[rawL, lo, Math.min(hi, 0)],
            [rawR, Math.max(lo, 0), hi]]) {
            if (b2 - a <= 1e-6) continue;
            box(raw, mat, b2 - a, h, d, (a + b2) / 2, cy, cz, rx);
        }
    };
    // Detail yang memang hanya ada di SATU sisi tidak perlu diiris — ia sudah
    // seluruhnya milik satu paruh. Ini juga satu-satunya cara memasang bidang
    // miring terhadap Z (chamfer samping), yang tidak boleh lewat `splitBox`.
    const sideBox = (side, mat, w, h, d, cx, cy, cz, rx = 0, ry = 0, rz = 0) =>
        box(side < 0 ? rawL : rawR, mat, w, h, d, cx, cy, cz, rx, ry, rz);

    // ---- LAMBUNG MONOCOQUE ala Anoa. Roda menapak di y = 0, jadi kendaraan
    //      ini benar-benar berdiri di tanah alih-alih melayang di atas kaki.
    splitBox(M.armor, HULL_HW * 2, 15, 74, 0, 15.5, -2);            // badan bawah
    splitBox(M.armorDark, 44, 12, 66, 0, 28, -4);                   // bak atas
    splitBox(M.plate, 38, 3.4, 52, 0, 34.4, -8);                    // atap
    // Hidung: glacis miring + pelat bawah yang menunduk. rx>0 menundukkan ujung
    // +z, jadi hidungnya rendah dan naik ke belakang — persis bidang glacis.
    splitBox(M.plate, 44, 4.4, 30, 0, 30, 21, 0.66);
    splitBox(M.armor, HULL_HW * 2, 4.6, 26, 0, 16.5, 31, -0.5);
    splitBox(M.armorDark, 42, 12, 4.5, 0, 22, 39.5, 0.16);          // pelat hidung
    // Buritan: pelat rampa tegak + bibir atap.
    splitBox(M.armorDark, 40, 24, 4.5, 0, 24, -39.5);
    splitBox(M.plate, 34, 3, 5, 0, 35.5, -35);
    // Garis bahu (spall liner) sepanjang kedua sisi.
    for (const x of [-22.4, 22.4]) splitBox(M.steel, 1.6, 3, 62, x, 23, -4);

    for (const side of [-1, 1]) {
        const sx = side * 1;
        // BAN adalah titik TERLEBAR kendaraan — seperti panser sungguhan — jadi
        // setiap detail samping ditahan di dalam `WHEEL_OUT`. Itu pula yang
        // membuat elips badan menutupi seluruh yang digambar tanpa melebihinya.
        const outer = WHEEL_OUT;
        // Spatbor tiap roda: lengkung sederhana dari tiga pelat.
        for (const az of AXLE_Z) {
            sideBox(sx, M.armorDark, 7, 2.4, 27, side * (outer - 3.5), 21.5, az);
            sideBox(sx, M.armor, 7, 5, 4, side * (outer - 3.5), 18.5, az + 12.5, 0.5);
            sideBox(sx, M.armor, 7, 5, 4, side * (outer - 3.5), 18.5, az - 12.5, -0.5);
        }
        // Blok periskop / lubang tembak: tiga per sisi, seperti pada foto.
        for (const pz of [16, 2, -12]) {
            sideBox(sx, M.plate, 3.4, 6, 8, side * 21.3, 29, pz);
            sideBox(sx, M.armorDark, 2, 3.2, 5.4, side * (outer - 1), 30, pz);
        }
        // Kotak perbekalan samping + pijakan naik.
        sideBox(sx, M.armorDark, 4.5, 8, 17, side * (outer - 2.25), 27, -24);
        sideBox(sx, M.steel, 5, 1.6, 12, side * (outer - 2.5), 12, -18);
        // Tutup knalpot berlubang di sponson depan.
        sideBox(sx, M.steel, 3, 7, 15, side * (outer - 1.5), 24, 22);
        for (const hz of [-4.5, 0, 4.5])
            sideBox(sx, M.armorDark, 1.4, 5, 2.2, side * (outer - 0.7), 24, 22 + hz);
        // Lampu depan berpasang + rumahnya, dan kaca spion di sudut hidung.
        sideBox(sx, M.armorDark, 8, 5, 3, side * 16, 25, 39);
        sideBox(sx, M.ember, 3, 3, 1.6, side * 14, 25, 40.6);
        sideBox(sx, M.ember, 3, 3, 1.6, side * 18, 25, 40.6);
        sideBox(sx, M.steel, 1.2, 9, 1.2, side * 21.5, 32, 36);
        sideBox(sx, M.armorDark, 1.6, 5, 4.5, side * 21.5, 37, 36);
        // Segitiga penarik dan sengkang derek di pelat hidung.
        sideBox(sx, M.steel, 2.4, 4, 3, side * 8, 14, 40);
        // Antena cambuk: satu per paruh, jadi keduanya ikut terbelah.
        sideBox(sx, M.steel, 0.9, 26, 0.9, side * 17, 48, -26);
    }

    const hullL = mergeObjectInPlace(rawL, { pack: false }); hullL.name = 'Welded-Siege-Armour-Port';
    const hullR = mergeObjectInPlace(rawR, { pack: false }); hullR.name = 'Welded-Siege-Armour-Starboard';
    shellL.add(hullL); shellR.add(hullR);
    const hull = hullL;   // kompatibilitas: rujukan lambung utama

    // Tiap roda ikut paruh di sisinya, jadi cangkang yang terbelah membawa
    // rodanya sendiri alih-alih meninggalkan roda melayang di tengah — aturan
    // yang sama persis dengan kaki yang digantikannya.
    const wheels = [];
    for (const sx of [-1, 1]) for (let i = 0; i < AXLE_Z.length; i++) {
        const w = buildSiegeWheel(M, sx, i);
        (sx < 0 ? shellL : shellR).add(w.steer); wheels.push(w);
    }
    // DEPAN BOSS = +z LOKAL. `faceToward` menulis rotation.y = atan2(dx, dz),
    // dan sebuah grup ber-rotation.y memetakan +z lokal ke arah itu — jadi
    // SELURUH rig harus menghadap +z. Laras menara dulu diarahkan dengan
    // rz = PI/2, yang menunjuk ke -x: bossnya menghadap player tapi meriamnya
    // menembak 90 derajat ke samping.
    // Menara duduk di paruh KANAN: kalau tetap di jangkar, ia akan melayang di
    // udara begitu kedua cangkang membuka. Selama fase siege paruhnya belum
    // bergerak, jadi rantai rotasi menara tetap group.y + turret.y (aimTurret).
    const turret = new THREE.Group(); turret.position.set(5, 37, 4); shellR.add(turret);
    mesh(turret, new THREE.CylinderGeometry(10, 12, 6, 8), M.armor,
        0, 0, 0);
    box(turret, M.armorDark, 13, 4, 20, 0, 4, 4);
    const turretMuzzle = new THREE.Group(); turretMuzzle.position.set(0, 4, 9); turret.add(turretMuzzle);
    let turretAxis = null;
    for (const x of [-2.2, 0, 2.2]) {
        const barrel = mesh(turretMuzzle,
            new THREE.CylinderGeometry(0.65, 0.82, 21, 8), M.steel,
            x, 0, 8, Math.PI / 2, 0, 0);
        turretAxis = axisDir(barrel.rotation, [0, 1, 0]);
    }
    const muzzleFlash = mesh(turretMuzzle, new THREE.SphereGeometry(2.7, 8, 6),
        new THREE.MeshBasicMaterial({ color: PAL.amber, transparent: true,
            opacity: 0, depthWrite: false, toneMapped: false }), 0, 0, 19);
    muzzleFlash.castShadow = false;

    // Roof mortar and shoulder mortar use the same elevated tube and muzzle.
    const buildMortar = (parent, x, y, z) => {
        const cradle = new THREE.Group(); cradle.position.set(x, y, z); parent.add(cradle);
        box(cradle, M.armorDark, 11, 6, 13, 0, 0, 0);
        const tube = new THREE.Group(); tube.rotation.x = Math.PI / 5; cradle.add(tube);
        mesh(tube, new THREE.CylinderGeometry(2.8, 3.6, 22, 12), M.steel, 0, 11, 0);
        mesh(tube, new THREE.CylinderGeometry(3.6, 3.6, 3, 12), M.armor, 0, 21, 0);
        mesh(tube, new THREE.CylinderGeometry(2.3, 2.3, 0.3, 12), M.dark, 0, 22.6, 0);
        const muzzle = new THREE.Object3D(); muzzle.position.y = 23; tube.add(muzzle);
        return { cradle, tube, muzzle };
    };
    const siegeMortar = buildMortar(shellL, -9, 37, -18);

    const combat = new THREE.Group(); combat.name = 'Mahapatih-Personal-Frame';
    combat.position.y = 9; group.add(combat);
    const pelvis = new THREE.Group(); pelvis.position.y = 7; combat.add(pelvis);
    box(pelvis, M.armorDark, 14, 7, 10, 0, 0, 0);
    const torso = new THREE.Group(); torso.position.y = 12; pelvis.add(torso);
    box(torso, M.armor, 19, 20, 12, 0, 6, 0);
    box(torso, M.plate, 22, 6, 14, 0, 9, 0);
    box(torso, M.armorDark, 13, 5, 14, 0, 17, 0);
    // Inti terbuka ada di DADA (muka +z), dan rananya menggeser ke kiri-kanan
    // (x) untuk menyingkap — dulu keduanya di sisi -x dan bergeser di z, jadi
    // inti yang harus ditembak menghadap ke samping.
    const core = mesh(torso, new THREE.SphereGeometry(4.2, 12, 8), M.core,
        0, 6, 6.2); core.castShadow = false;
    const shutterL = box(torso, M.armor, 5.8, 11, 2, -3.2, 6, 6.2, 0, 0, 0.08);
    const shutterR = box(torso, M.armor, 5.8, 11, 2, 3.2, 6, 6.2, 0, 0, -0.08);
    const neck = mesh(torso, new THREE.CylinderGeometry(2.4, 3, 4, 8), M.steel,
        0, 20, 0);
    const head = new THREE.Group(); head.position.set(0, 24, 0); torso.add(head);
    box(head, M.armorDark, 8, 7, 7, 0, 0, 0);
    box(head, M.plate, 8, 3, 6, 0, 2, 1);
    // Visor membentang melintang di WAJAH (+z), bukan di pipi kiri.
    const eye = box(head, M.core, 7.4, 1.4, 1, 0, 0.5, 4.1); eye.castShadow = false;
    const shoulderCannon = new THREE.Group(); shoulderCannon.position.set(-9, 20, 0); torso.add(shoulderCannon);
    box(shoulderCannon, M.armorDark, 6, 6, 13, 0, 0, 0);
    const cannonBarrel = mesh(shoulderCannon,
        new THREE.CylinderGeometry(1.2, 1.5, 15, 8), M.steel,
        0, 0, 9, Math.PI / 2, 0, 0);
    // Titik lahir peluru meriam bahu: UJUNG laras, bukan titik asal grup boss.
    const cannonMuzzle = new THREE.Group();
    cannonMuzzle.position.set(0, 0, 17); shoulderCannon.add(cannonMuzzle);
    const combatMortar = buildMortar(torso, 10, 20, -5);
    combatMortar.cradle.scale.setScalar(0.6);
    const aura = mesh(group, new THREE.SphereGeometry(1, 24, 16),
        new THREE.MeshBasicMaterial({ color: 0x258cff, transparent: true,
            opacity: 0.18, depthWrite: false, toneMapped: false }), 0, 29, 0);
    aura.scale.set(31, 43, 29); aura.visible = false; aura.castShadow = false;
    const phaseRing = marker(1, 0x65baff); group.add(phaseRing);
    const slashTrails = [];
    for (let i = 0; i < 2; i++) {
        const trail = mesh(combat, new THREE.RingGeometry(25, 35, 32, 1, 0, Math.PI * 1.35),
            new THREE.MeshBasicMaterial({ color: 0xffcc67, transparent: true,
                opacity: 0, side: THREE.DoubleSide, depthWrite: false, toneMapped: false }),
            0, 12 + i * 5, 0, -Math.PI / 2, 0, 0);
        trail.visible = false; trail.castShadow = false; slashTrails.push(trail);
    }

    const arms = [], blades = [];
    for (const side of [-1, 1]) {
        // Lengan berada di KIRI dan KANAN badan (sumbu x). Versi lama menaruhnya
        // di z = +-10, yaitu satu di DEPAN dada dan satu di punggung — bertentangan
        // dengan torsonya sendiri, yang memang lebih lebar di x (19) daripada
        // dalam di z (12) seperti bahu manusia.
        const shoulder = new THREE.Group(); shoulder.position.set(side * 10, 16, 0); torso.add(shoulder);
        mesh(shoulder, new THREE.CylinderGeometry(4.6, 4.6, 7, 8), M.armor,
            0, 0, 0, 0, 0, Math.PI / 2);
        const arm = new THREE.Group(); arm.position.set(side * 3, -4, 0); shoulder.add(arm);
        box(arm, M.armor, 7, 17, 7, 0, -8, 0, 0, 0, side * 0.08);
        mesh(arm, new THREE.CylinderGeometry(2.5, 3, 5, 8), M.steel,
            0, -17, 0);
        const blade = buildBlade(M, side); blade.position.set(0, -17, 0); arm.add(blade);
        arms.push({ shoulder, arm }); blades.push(blade);
    }
    const legsCombat = [];
    for (const side of [-1, 1]) {
        const leg = new THREE.Group(); leg.position.set(side * 5, -2, 0); pelvis.add(leg);
        box(leg, M.armor, 8, 18, 8, 0, -9, 0, 0, 0, side * 0.05);
        box(leg, M.armorDark, 11, 5, 13, side * 1.5, -19, 2);   // telapak ke +z
        legsCombat.push(leg);
    }
    combat.visible = false;
    group.scale.setScalar(scale);
    group.userData.mahapatihRig = true;
    // BENTUK YANG DIUKUR, bukan yang diniatkan. `faceToward` memutar grup dengan
    // rotation.y = atan2(dx, dz), jadi DEPAN boss adalah +z lokal dan setiap
    // bagian penunjuk arah wajib mengikutinya. Angka-angka ini dipublikasikan
    // supaya tes bisa mematok ARAH HASIL, bukan sudut yang tertulis.
    const form = {
        forward: 'z',
        turretAxis, cannonAxis: axisDir(cannonBarrel.rotation, [0, 1, 0]),
        eye: xyz(eye.position), core: xyz(core.position),
        shutters: [xyz(shutterL.position), xyz(shutterR.position)],
        shoulders: arms.map(a => xyz(a.shoulder.position)),
        upperArms: arms.map(a => xyz(a.arm.position)),
        legs: legsCombat.map(l => xyz(l.position)),
        // CHASSIS 6x6: yang dipublikasikan adalah roda yang BENAR-BENAR dibangun,
        // dan `siegeBody` adalah setengah-rentang lambung yang digambar — volume
        // tembak/tabrak fase siege diturunkan dari sini, bukan dari angka tulis.
        siegeWheels: wheels.map(w => xyz(w.steer.position)),
        siegeBody: {
            halfWidth: WHEEL_OUT, halfLength: HULL_HL, wheelRadius: WHEEL_R,
            axles: AXLE_Z.length, steered: wheels.filter(w => w.steers).length,
            steerMax: STEER_MAX, wheelWidth: WHEEL_W,
        },
        torso: { spanX: 19, depthZ: 12 },
    };
    batchRig(siege, { cull: false });
    batchRig(group, { cull: false });
    return {
        group, siege, shellL, shellR, hull, hullL, hullR,
        wheels, turret, turretMuzzle, muzzleFlash, siegeMortar, combatMortar, aura, phaseRing, slashTrails,
        combat, pelvis, torso, core, shutterL, shutterR, neck, head, eye,
        shoulderCannon, cannonMuzzle, arms, blades, legsCombat, materials: M, form,
    };
}

export function buildMahapatihWaveMesh() {
    const g = new THREE.Group();
    const mat = new THREE.MeshBasicMaterial({ color: PAL.amber, transparent: true,
        opacity: 0.72, side: THREE.DoubleSide, depthWrite: false, toneMapped: false });
    for (const z of [-3, 0, 3]) box(g, mat, 2.4, 1.0, 13, 0, 1.1, z, 0, 0, z * 0.018);
    g.visible = false; return g;
}

export function buildMahapatihShellMesh() {
    const g = new THREE.Group();
    const body = new THREE.MeshLambertMaterial({ color: PAL.gunmetal });
    const hot = new THREE.MeshBasicMaterial({ color: PAL.amber, toneMapped: false });
    mesh(g, new THREE.CylinderGeometry(0.85, 1.1, 5.2, 8), body,
        0, 0, 0, 0, 0, Math.PI / 2);
    mesh(g, new THREE.ConeGeometry(0.86, 2.1, 8), body,
        3.6, 0, 0, 0, 0, -Math.PI / 2);
    mesh(g, new THREE.ConeGeometry(0.5, 1.3, 7), hot,
        -3.2, 0, 0, 0, 0, Math.PI / 2).castShadow = false;
    g.visible = false; return g;
}

function marker(radius, color = PAL.hazard) {
    const mat = new THREE.MeshBasicMaterial({ color, transparent: true,
        opacity: 0.5, side: THREE.DoubleSide, depthWrite: false, toneMapped: false });
    const m = new THREE.Mesh(new THREE.RingGeometry(radius * 0.74, radius, 32), mat);
    m.rotation.x = -Math.PI / 2; m.position.y = 0.35; m.visible = false; return m;
}

function laneMarker(width = 18) {
    const mat = new THREE.MeshBasicMaterial({ color: PAL.hazard, transparent: true,
        opacity: 0.34, depthWrite: false, toneMapped: false });
    const m = new THREE.Mesh(new THREE.BoxGeometry(1, 0.12, width), mat);
    m.visible = false; return m;
}

function buildHardline(index, count) {
    const group = new THREE.Group(); group.name = `Mahapatih-Hardline-${index + 1}`;
    const M = mats();
    const a = index / Math.max(1, count) * Math.PI * 2 + Math.PI / 4;
    const radius = 128;
    group.position.set(Math.cos(a) * radius, 0, Math.sin(a) * radius);
    mesh(group, new THREE.CylinderGeometry(13, 16, 5, 8), M.armorDark, 0, 2.5, 0);
    mesh(group, new THREE.CylinderGeometry(9, 11, 12, 8), M.armor, 0, 9, 0);
    for (let i = 0; i < 4; i++) box(group, M.steel, 2, 10, 2,
        Math.cos(i * Math.PI / 2) * 8, 9, Math.sin(i * Math.PI / 2) * 8);
    const core = mesh(group, new THREE.SphereGeometry(4.2, 10, 7), M.core, 0, 15, 0);
    const cable = new THREE.Group();
    const len = radius - 13;
    box(cable, M.armorDark, len, 1.8, 4.2, -len / 2 - 12, 1.0, 0);
    box(cable, M.threat, len, 0.55, 1.1, -len / 2 - 12, 2.0, 0);
    cable.rotation.y = -a; group.add(cable);
    group.visible = false;
    return { group, core, cable, home: group.position.clone(), hp: 0, maxHp: 0, alive: true, hitT: 0, index };
}

function addTo(parent, object) { (parent || scene).add(object); return object; }

// LEPAS cangkang dari boss. Setelah ini `siege` bukan lagi anak `group`, jadi
// setiap pergerakan/putaran robot TIDAK menyeret bangkainya — inilah inti
// permintaan "chasis yang terbelah itu tidak boleh menempel dan mengikuti
// pergerakan robot, harus tertinggal di tempat". Polanya sama dengan turret tank
// Stage 4 yang terlepas menjadi benda dunia.
//
// Pose dunia dipertahankan dengan menyalin transform `group` ke jangkar: cangkang
// duduk di origin `group` (position 0, rotation 0), jadi menyalin posisi dan yaw
// menghasilkan pose yang identik pada frame pelepasan.
function detachSiege(b) {
    const p = b.parts;
    if (p.siege.parent === p.worldParent) return;
    p.worldParent.add(p.siege);
    p.siege.position.copy(p.group.position);
    p.siege.rotation.set(0, p.group.rotation.y, 0);
    p.siege.scale.copy(p.group.scale);
    b.siegeDetached = true;
}

function reattachSiege(b) {
    const p = b.parts;
    if (p.siege.parent !== p.group) p.group.add(p.siege);
    p.siege.position.set(0, 0, 0); p.siege.rotation.set(0, 0, 0);
    p.siege.scale.setScalar(1);
    for (const [shell, side] of [[p.shellL, -1], [p.shellR, 1]]) {
        shell.position.set(0, 0, 0); shell.rotation.set(0, 0, 0); void side;
    }
    b.siegeDetached = false;
}

// Membuka kedua paruh: menggeser ke luar, merebah keluar, dan ambruk sedikit.
// `k` 0..1 sepanjang transisi.
function openSiegeShells(b, k) {
    const p = b.parts, e = k * k * (3 - 2 * k);
    for (const [shell, side] of [[p.shellL, -1], [p.shellR, 1]]) {
        shell.position.x = side * SHELL_OPEN_X * e;
        shell.position.y = -SHELL_DROP * e;
        // Rz positif menjatuhkan puncak ke -x, jadi paruh kiri memakai +roll.
        shell.rotation.z = -side * SHELL_ROLL * e;
    }
}

/** Allocate the full final-boss rig and every phase asset up front. */
export function createMahapatih(opts = {}) {
    const B = bossCfg();
    const parent = opts.parent || scene;
    const parts = buildMahapatihMesh(opts.scale == null ? 1 : opts.scale);
    addTo(parent, parts.group);
    // Ke mana cangkang dipindahkan saat terlepas. Sengaja parent yang SAMA dengan
    // boss, bukan `scene`: di Stage 12 itu root dunia campaign, jadi bangkainya
    // ikut disembunyikan bersama dunianya.
    parts.worldParent = parent || scene;
    const artillery = [];
    for (let i = 0; i < Math.max(1, B.artillery.poolSize | 0); i++) {
        const shell = addTo(parent, mortarShell()); shell.visible = false;
        const mark = addTo(parent, marker(B.artillery.radius));
        artillery.push({ shell, marker: mark, active: false, t: 0, locked: false,
            x: 0, z: 0, offset: 0, serial: 0 });
    }
    const waves = [];
    for (let i = 0; i < Math.max(1, B.wave.poolSize | 0); i++) {
        const body = addTo(parent, buildMahapatihWaveMesh());
        waves.push({ body, active: false, x: 0, z: 0, dx: 0, dz: 0,
            speed: 0, life: 0, damage: 0, radius: 0, kind: 'wave' });
    }
    const shots = [];
    const shotCount = Math.max(4, (B.turret.burst | 0) + 2);
    const shotGeo = new THREE.SphereGeometry(1.15, 8, 6);
    const shotMat = new THREE.MeshBasicMaterial({ color: 0x72a8e8, toneMapped: false });
    for (let i = 0; i < shotCount; i++) {
        const body = new THREE.Mesh(shotGeo, shotMat); body.visible = false; addTo(parent, body);
        shots.push({ body, active: false, dx: 0, dz: 0, speed: 0,
            life: 0, damage: 0, radius: 2, kind: 'turret' });
    }
    const telegraphs = {
        charge: addTo(parent, laneMarker(B.charge.knockback * 0.5)),
        lunge: addTo(parent, laneMarker(B.lunge.width * 2)),
        // Lingkaran seismik digambar SEBESAR ledakan yang dijanjikannya
        // (0.62/0.68 R) — dulu 0.58R dan 1.0R, tak satu pun sama dengan
        // radius ledakan yang benar-benar dipakai.
        seismicA: addTo(parent, marker(B.seismic.radius * 0.62, PAL.amber)),
        seismicB: addTo(parent, marker(B.seismic.radius * 0.68, PAL.amber)),
        blade: addTo(parent, marker(B.blade.radius, PAL.amber)),
        sweep: addTo(parent, laneMarker(B.hardline.sweepWidth * 2)),
    };
    const hardlines = [];
    for (let i = 0; i < Math.max(1, B.hardline.anchorCount | 0); i++) {
        const h = buildHardline(i, B.hardline.anchorCount | 0);
        parts.group.add(h.group); hardlines.push(h);
    }
    const boss = {
        parent, parts, artillery, waves, shots, telegraphs, hardlines,
        combatFx: buildMahapatihCombatFx(parent),
        deathFx: buildMahapatihDeath(parts, parent),
        active: false, phase: 'dormant', phaseSerial: 0, hp: 0, maxHp: 0,
        score: B.score, dead: false, deathDone: false, deathT: 0,
        transitionT: 0, phaseBeat: 0, mortarLeft: 0, mortarT: 0, siegeDetached: false,
        attackIndex: 0, attackState: 'cooldown', attackT: 0,
        attackData: null, turretLeft: 0, turretT: 0, hoverT: 0, hitT: 0,
        sweepAngle: 0, sweepState: 'telegraph', sweepT: B.hardline.sweepTelegraphSec,
        sweepHitCd: 0, shutterOpen: false, shutterT: B.core.shutterClosedSec,
        chargePath: null, lastChargePath: null, hazardsCleared: true,
        rewardGranted: false, callbackPhase: null,
        // Perburuan: laju nyata, fase langkah, jarak kejar dan arah mengitari.
        speedNow: 0, rollNow: 0, yawRate: 0, steerNow: 0,
        lastX: 0, lastZ: 0, lastYaw: 0, gaitT: 0, chaseDist: null, orbitSign: 1,
        moveVX: 0, moveVZ: 0, maneuverT: 0, accelNow: 0, actionKick: 0,
    };
    resetMahapatih(boss, opts);
    return boss;
}

function setVisible(b, visible) {
    b.parts.group.visible = visible;
    // Cangkang yang sudah terlepas bukan anak `group` lagi, jadi ia harus
    // disembunyikan/ditampilkan sendiri — kalau tidak, bangkainya tetap terlihat
    // setelah bossnya disembunyikan.
    if (b.parts.siege.parent !== b.parts.group) b.parts.siege.visible = visible;
    for (const h of b.hardlines) if (h.group.parent !== b.parts.group) h.group.visible = visible;
    if (!visible) clearMahapatihHazards(b);
}

export function resetMahapatih(b, opts = {}) {
    if (!b) return;
    const B = bossCfg();
    clearMahapatihHazards(b);
    resetMahapatihDeath(b.deathFx);
    b.active = !!opts.active; b.dead = false; b.deathDone = false; b.deathT = 0;
    b.phase = b.active ? (opts.phase || 'siege') : 'dormant'; b.phaseSerial = 0;
    b.hp = B.siegeHp; b.maxHp = B.siegeHp; b.score = B.score;
    b.transitionT = 0; b.attackIndex = 0; b.attackState = 'cooldown';
    b.phaseBeat = 0; b.mortarLeft = 0; b.mortarT = 0;
    b.attackT = opts.holdSec == null ? B.attackGapSec : opts.holdSec;
    b.attackData = null; b.turretLeft = 0; b.turretT = 0; b.hoverT = 0; b.hitT = 0;
    b.sweepAngle = 0; b.sweepState = 'telegraph'; b.sweepT = B.hardline.sweepTelegraphSec;
    b.sweepHitCd = 0; b.shutterOpen = false; b.shutterT = B.core.shutterClosedSec;
    b.chargePath = null; b.lastChargePath = null; b.rewardGranted = false;
    b.callbackPhase = null;
    b.combatFx.hits = 0;
    b.speedNow = 0; b.rollNow = 0; b.yawRate = 0; b.steerNow = 0;
    b.gaitT = 0; b.chaseDist = null; b.orbitSign = 1;
    b.moveVX = 0; b.moveVZ = 0; b.maneuverT = 0; b.accelNow = 0; b.actionKick = 0;
    const p = b.parts;
    p.group.position.set(opts.x || 0, opts.y || 0, opts.z || 0);
    b.lastX = p.group.position.x; b.lastZ = p.group.position.z;
    p.group.rotation.set(0, opts.yaw || 0, 0); p.group.scale.setScalar(opts.scale || 1);
    b.lastYaw = p.group.rotation.y;
    reattachSiege(b);
    p.siege.visible = b.active && (b.phase === 'siege' || b.phase === 'dormant');
    p.combat.visible = b.active && !p.siege.visible;
    p.combat.position.set(0, 9, 0); p.combat.rotation.set(0, 0, 0);
    p.pelvis.rotation.set(0, 0, 0);
    p.torso.rotation.set(0, 0, 0);
    p.torso.position.y = 12;
    p.shoulderCannon.position.z = 0;
    p.aura.visible = b.phase === 'hardline'; p.phaseRing.visible = false;
    p.siegeMortar.tube.position.y = p.combatMortar.tube.position.y = 0;
    p.siegeMortar.cradle.rotation.y = p.combatMortar.cradle.rotation.y = 0;
    for (const trail of p.slashTrails) trail.visible = false;
    p.head.rotation.set(0, 0, 0);
    for (const leg of p.legsCombat) leg.rotation.set(0, 0, 0);
    p.turret.rotation.set(0, 0, 0); p.muzzleFlash.material.opacity = 0;
    p.core.visible = true; p.core.scale.setScalar(1); p.materials.core.color.setHex(0xff2020);
    p.shutterL.position.x = -3.2; p.shutterR.position.x = 3.2;
    p.materials.threat.emissiveIntensity = EMISSIVE_MAX * 0.78;
    for (const w of p.wheels) {
        w.steer.rotation.set(0, 0, 0); w.hub.rotation.set(0, 0, 0);
        w.steer.position.y = w.baseY;
    }
    for (const arm of p.arms) {
        arm.shoulder.rotation.set(0, 0, 0); arm.arm.rotation.set(0, 0, 0);
    }
    for (const blade of p.blades) blade.rotation.set(0, 0, 0);
    for (const h of b.hardlines) {
        if (h.group.parent !== p.group) p.group.add(h.group);
        h.group.position.copy(h.home); h.group.rotation.set(0, 0, 0); h.group.scale.setScalar(1);
        h.hp = h.maxHp = B.hardline.anchorHp; h.alive = true; h.hitT = 0;
        h.group.visible = b.phase === 'hardline'; h.core.visible = true; h.cable.visible = true;
        h.core.scale.setScalar(1);
    }
    setVisible(b, b.active);
}

// Loading-only visibility surface. It reveals every already-allocated program
// near the boss origin so campaignWorldRegistry/preload can compile all phases.
// resetMahapatih() restores authoritative gameplay visibility before enter.
export function setMahapatihWarmupVisible(b, visible = true) {
    if (!b) return;
    b.combatFx.root.position.copy(b.parts.group.position);
    b.combatFx.sweep.visible = b.combatFx.hit.visible = visible;
    b.deathFx.root.position.copy(b.parts.group.position);
    warmMahapatihDeath(b.deathFx, visible);
    const at = b.parts.group.position;
    b.parts.group.visible = visible; b.parts.siege.visible = visible;
    b.parts.combat.visible = visible;
    b.parts.aura.visible = visible; b.parts.phaseRing.visible = visible;
    for (const trail of b.parts.slashTrails) { trail.visible = visible; trail.material.opacity = 0.5; }
    for (const h of b.hardlines) h.group.visible = visible;
    let slot = 0;
    for (const a of b.artillery) {
        a.shell.visible = visible; a.marker.visible = visible;
        a.shell.position.set(at.x + (slot % 5) * 9 - 18, 7,
            at.z - 74 - ((slot / 5) | 0) * 12);
        a.marker.position.set(at.x + (slot % 5) * 9 - 18, 0.3,
            at.z - 74 - ((slot / 5) | 0) * 12); slot++;
    }
    slot = 0;
    for (const p of [...b.waves, ...b.shots]) {
        p.body.visible = visible; p.body.position.set(at.x + (slot % 8) * 7 - 25,
            2, at.z + 72 + ((slot / 8) | 0) * 9); slot++;
    }
    slot = 0;
    for (const t of Object.values(b.telegraphs)) {
        t.visible = visible; t.position.set(at.x + slot * 8 - 20, 0.25, at.z + 45); slot++;
    }
}

function hideProjectile(p) {
    p.active = false; p.body.visible = false;
}

/** Clear every damaging/telegraph surface without deleting the persistent rig. */
export function clearMahapatihHazards(b) {
    if (!b) return;
    if (b.combatFx) {
        b.combatFx.root.position.set(0, 0, 0);
        b.combatFx.hitT = 0; b.combatFx.sweep.visible = b.combatFx.hit.visible = false;
        setAvatarElectricHit(0);
    }
    for (const a of b.artillery || []) {
        stopLoopSFX(a.snd); a.snd = null;
        a.active = false; a.shell.visible = false; a.marker.visible = false;
    }
    for (const p of b.waves || []) hideProjectile(p);
    for (const p of b.shots || []) hideProjectile(p);
    if (b.telegraphs) for (const t of Object.values(b.telegraphs)) t.visible = false;
    if (b.parts) b.parts.muzzleFlash.material.opacity = 0;
    b.hazardsCleared = true;
    b.mortarLeft = 0;
    if (b.parts) {
        b.parts.aura.visible = false; b.parts.phaseRing.visible = false;
        for (const trail of b.parts.slashTrails) trail.visible = false;
    }
}

function phaseChanged(b, phase, ctx) {
    b.moveVX = b.moveVZ = 0;
    b.phase = phase; b.phaseSerial++; b.callbackPhase = phase;
    if (ctx.onPhase) ctx.onPhase(phase, b);
}

function gap(b) {
    const B = bossCfg();
    const frac = b.maxHp > 0 ? b.hp / b.maxHp : 1;
    return B.attackGapSec * (frac <= 0.35 ? B.enrageGapMul : 1);
}

function endAttack(b) {
    b.attackIndex++; b.attackState = 'cooldown'; b.attackT = gap(b);
    b.attackData = null; b.chargePath = null;
    for (const t of Object.values(b.telegraphs)) t.visible = false;
    b.hazardsCleared = !anyHazard(b);
}

function anyHazard(b) {
    return b.artillery.some(a => a.active)
        || b.waves.some(p => p.active) || b.shots.some(p => p.active)
        || Object.values(b.telegraphs).some(t => t.visible);
}

function faceToward(b, x, z, rate, dt) {
    const p = b.parts.group.position;
    const want = Math.atan2(x - p.x, z - p.z);
    let d = want - b.parts.group.rotation.y;
    while (d > Math.PI) d -= Math.PI * 2;
    while (d < -Math.PI) d += Math.PI * 2;
    b.parts.group.rotation.y += clamp(d, -rate * dt, rate * dt);
    return Math.abs(d);
}

function setLaneMesh(m, path) {
    const dx = path.x1 - path.x0, dz = path.z1 - path.z0;
    const len = Math.hypot(dx, dz);
    m.scale.x = Math.max(1, len); m.position.set((path.x0 + path.x1) / 2,
        0.3, (path.z0 + path.z1) / 2); m.rotation.y = -Math.atan2(dz, dx);
    m.visible = true;
}

function nearestChargePath(b, ctx) {
    const p = b.parts.group.position;
    const lanes = ctx.chargeLanes || [];
    if (!lanes.length) {
        const z = p.z < (ctx.center?.z || 0) ? (ctx.center?.z || 0) - 120 : (ctx.center?.z || 0) + 120;
        return { x0: p.x, z0: z, x1: p.x + (p.x < (ctx.center?.x || p.x) ? 220 : -220), z1: z };
    }
    let best = null, bestD = Infinity;
    for (const lane of lanes) for (const rev of [false, true]) {
        const x0 = rev ? lane.x1 : lane.x0, z0 = rev ? lane.z1 : lane.z0;
        const d = Math.hypot(p.x - x0, p.z - z0);
        if (d < bestD) {
            bestD = d; best = rev ? { x0: lane.x1, z0: lane.z1, x1: lane.x0, z1: lane.z0 }
                : { ...lane };
        }
    }
    return best;
}

// ===== PERBURUAN: siege, personal, core; Hardline stays anchored ===========
// Laporan user (2026-09-04): "bossnya hanya berjalan di tempat, dan ketika harus
// menabrak player malah tidak ke arah player, seperti terbatas di area sebelah
// Monas." Tiga sebabnya semua ada di file ini: (1) fase `siege` TIDAK punya
// langkah kejar sama sekali — badannya terpaku di depan vault sementara kakinya
// tetap melangkah, (2) serangan tabrak berlari di LANE TETAP keliling monumen,
// jadi arahnya tidak pernah berhubungan dengan posisi player, dan (3) kecepatan
// jalannya jauh di bawah kecepatan player sehingga jarak tak pernah tertutup.
// Sekarang setiap fase bertarung mengejar ke seluruh arena, dan tabrakannya
// membidik player.

const CHARGE_MAX_SEC = 2.6;   // tabrakan tidak boleh mendorong tembok selamanya
const ALIGN_MAX_SEC = 3;

/** Ruas a→b menembus lingkaran larangan? Dipakai agar boss tak menggilas Monas. */
function segmentBlocked(ax, az, bx, bz, avoid) {
    if (!avoid) return false;
    return segPointDist2(ax, 0, az, bx, 0, bz, avoid.x, 0, avoid.z) < avoid.radius ** 2;
}

/** Arah maju yang sudah dibelokkan menyusuri tepi rintangan bundar (monumen). */
function steerDir(px, pz, tx, tz, avoid) {
    let dx = tx - px, dz = tz - pz;
    const d = Math.hypot(dx, dz) || 1;
    dx /= d; dz /= d;
    if (!avoid) return { x: dx, z: dz };
    const ax = avoid.x - px, az = avoid.z - pz;
    const along = ax * dx + az * dz;              // rintangan ada di depan?
    if (along <= 0 || along - avoid.radius > d) return { x: dx, z: dz };
    const side = -ax * dz + az * dx;              // simpangan tegak lurus, bertanda
    const k = 1 - Math.min(1, Math.abs(side) / avoid.radius);
    if (k <= 0) return { x: dx, z: dz };
    const sign = side >= 0 ? -1 : 1;              // membelok MENJAUHI pusat rintangan
    const mx = dx + -dz * sign * k * 1.6, mz = dz + dx * sign * k * 1.6;
    const m = Math.hypot(mx, mz) || 1;
    return { x: mx / m, z: mz / m };
}

/** Satu langkah kejar. Mengembalikan jarak ke player SEBELUM langkah ini. */
function pursue(b, dt, ctx, speed, standoff) {
    const B = bossCfg(), M = B.motion, g = b.parts.group, p = g.position;
    const tx = camera.position.x, tz = camera.position.z;
    const dist = Math.hypot(tx - p.x, tz - p.z);
    b.maneuverT += dt;
    // A sweeping flank changes sides smoothly, rather than flipping velocity
    // on an attack index. Far away, approach directly to keep closing the gap.
    const side = Math.sin(b.maneuverT * Math.PI * 2 / M.orbitPeriodSec);
    b.orbitSign = side < 0 ? -1 : 1;
    const nx = (tx - p.x) / Math.max(1, dist), nz = (tz - p.z) / Math.max(1, dist);
    const radial = clamp((dist - standoff) / Math.max(1, standoff), -1, 1);
    const near = 1 - clamp((dist - standoff) / M.flankRange, 0, 1);
    const lateral = side * near * (dist <= standoff ? M.orbitSpeedMul : M.flankStrength);
    let dx = nx * radial - nz * lateral, dz = nz * radial + nx * lateral;
    const weight = Math.min(1, Math.hypot(dx, dz));
    // Steer the actual flanking destination around Monas too, not just the
    // direct bearing to the player. The stage still owns the final clamp.
    const dir = steerDir(p.x, p.z, p.x + dx * M.flankRange,
        p.z + dz * M.flankRange, ctx.avoid);
    dx = dir.x * speed * weight; dz = dir.z * speed * weight;
    const dvx = dx - b.moveVX, dvz = dz - b.moveVZ;
    const dv = Math.hypot(dvx, dvz);
    const rate = Math.hypot(dx, dz) < Math.hypot(b.moveVX, b.moveVZ)
        ? M.braking : M.acceleration;
    const ease = dv > 0 ? Math.min(1, rate * dt / dv) : 0;
    b.moveVX += dvx * ease; b.moveVZ += dvz * ease;
    if (b.phase === 'siege') {
        // A wheeled chassis turns into its travel; the personal frame can strafe
        // while keeping its chest toward the player.
        if (Math.hypot(b.moveVX, b.moveVZ) > 0.01)
            faceToward(b, p.x + b.moveVX, p.z + b.moveVZ, B.turnRadPerSec, dt);
        const forward = Math.max(0, b.moveVX * Math.sin(g.rotation.y)
            + b.moveVZ * Math.cos(g.rotation.y));
        b.moveVX = Math.sin(g.rotation.y) * forward;
        b.moveVZ = Math.cos(g.rotation.y) * forward;
    } else {
        faceToward(b, tx, tz, B.turnRadPerSec, dt);
    }
    const oldX = p.x, oldZ = p.z;
    p.x += b.moveVX * dt; p.z += b.moveVZ * dt;
    if (ctx.clampBoss) ctx.clampBoss(p);
    // Do not store speed pushing into a wall for the next frame's animation.
    if (dt > 0) { b.moveVX = (p.x - oldX) / dt; b.moveVZ = (p.z - oldZ) / dt; }
    return dist;
}

/** Kecepatan jalan/lari untuk fase yang sedang berjalan. */
function chaseSpeed(b, dist) {
    const B = bossCfg();
    const M = B.motion;
    const k = clamp((dist - M.dashFrom) / M.dashBlend, 0, 1);
    const blend = k * k * (3 - 2 * k);
    const walk = b.phase === 'siege' ? B.moveSpeed : B.combat.speed;
    const dash = b.phase === 'siege' ? B.moveSpeed * M.siegeDashMul : B.combat.dashSpeed;
    return walk + (dash - walk) * blend;
}

/**
 * Lintasan tabrak yang MEMBIDIK PLAYER dan menembus lewat di belakangnya.
 * Lane karangan hanya dipakai sebagai jalan memutar ketika monumen benar-benar
 * berdiri di antara boss dan player — di situlah lane itu memang berguna.
 */
function playerChargePath(b, ctx) {
    const p = b.parts.group.position;
    const dx = camera.position.x - p.x, dz = camera.position.z - p.z;
    const d = Math.hypot(dx, dz);
    if (d < 1 || segmentBlocked(p.x, p.z, camera.position.x, camera.position.z, ctx.avoid))
        return { ...nearestChargePath(b, ctx), align: true };
    const run = d + Math.max(90, bossCfg().charge.speed * 0.55);
    return { x0: p.x, z0: p.z,
        x1: p.x + dx / d * run, z1: p.z + dz / d * run, align: false };
}

function startArtillery(b) {
    b.mortarLeft = bossCfg().artillery.burst; b.mortarT = 0;
    b.attackState = 'artillery'; b.hazardsCleared = false;
}

function fireArtillery(b) {
    const A = bossCfg().artillery, a = b.artillery.find(q => !q.active);
    if (!a) return false;
    const rig = b.phase === 'siege' ? b.parts.siegeMortar : b.parts.combatMortar;
    rig.cradle.rotation.y = Math.atan2(camera.position.x - b.parts.group.position.x,
        camera.position.z - b.parts.group.position.z) - b.parts.group.rotation.y;
    rig.muzzle.getWorldPosition(muz);
    const dist = Math.hypot(camera.position.x - muz.x, camera.position.z - muz.z);
    const rise = Math.min(0.5 * A.gravity * (A.maxFlightSec * 0.45) ** 2,
        Math.max(A.apexHeight, dist * A.apexRatio));
    const apex = Math.max(muz.y, 5) + rise;
    const up = Math.sqrt(2 * (apex - muz.y) / A.gravity);
    a.t = up + Math.sqrt(2 * (apex - 5) / A.gravity);
    a.vy = A.gravity * up; a.trailT = 0; a.snd = null;
    a.x = camera.position.x; a.z = camera.position.z;
    a.vx = (a.x - muz.x) / a.t; a.vz = (a.z - muz.z) / a.t;
    a.locked = false; a.active = true; a.shell.visible = a.marker.visible = true;
    a.serial++;
    a.shell.position.copy(muz); a.marker.position.set(a.x, 0.38, a.z);
    a.marker.scale.setScalar(1); a.marker.material.opacity = 0.32;
    tmp.set(a.vx, a.vy, a.vz).normalize(); a.shell.quaternion.setFromUnitVectors(UP, tmp);
    rig.tube.position.y = -2; b.actionKick = 0.55;
    spawnGroundPuff(muz.x, muz.z, 0xcbd2da, 3, muz.y);
    playSFX(sfxTankMortar, 0.7, muz); return true;
}

function startSiegeAttack(b, ctx) {
    const B = bossCfg();
    b.moveVX = b.moveVZ = 0;
    switch (b.attackIndex % 4) {
    case 0:
        startArtillery(b); break;
    case 1: {
        const path = playerChargePath(b, ctx);
        b.attackData = { path, state: path.align ? 'align' : 'telegraph',
            hit: false, t: 0 };
        b.attackState = 'charge'; b.attackT = B.charge.telegraphSec;
        b.chargePath = path; b.lastChargePath = { ...path };
        if (!path.align) setLaneMesh(b.telegraphs.charge, path);
        break;
    }
    case 2:
        b.attackState = 'seismicTelegraph'; b.attackT = B.seismic.telegraphSec;
        b.attackData = { x: camera.position.x, z: camera.position.z };
        placeSeismicTelegraphs(b);
        b.telegraphs.seismicA.visible = true; b.telegraphs.seismicB.visible = true;
        b.hazardsCleared = false; break;
    default:
        b.attackState = 'turretTelegraph'; b.attackT = B.turret.telegraphSec;
        b.hazardsCleared = false; break;
    }
}

function startPersonalAttack(b) {
    const B = bossCfg();
    b.moveVX = b.moveVZ = 0;
    // Core retains blade/cannon. Hardline has its own stationary mortar loop.
    const choice = b.phase === 'core' ? (b.attackIndex % 2 ? 3 : 0)
            : b.attackIndex % 4;
    switch (choice) {
    case 0:
        b.attackState = 'bladeApproach'; b.attackT = B.blade.approachSec;
        break;
    case 1: {
        const p = b.parts.group.position;
        const dx = camera.position.x - p.x, dz = camera.position.z - p.z;
        const d = Math.hypot(dx, dz) || 1;
        const path = { x0: p.x, z0: p.z,
            x1: p.x + dx / d * 150, z1: p.z + dz / d * 150 };
        b.attackData = { path, hit: false }; b.chargePath = path;
        b.lastChargePath = { ...path }; setLaneMesh(b.telegraphs.lunge, path);
        b.attackState = 'lungeTelegraph'; b.attackT = B.lunge.telegraphSec; break;
    }
    case 2:
    default: {
        // GELOMBANG dan MERIAM dulu tidak menggambar apa pun dan tidak mengunci
        // apa pun: keadaannya BERNAMA "telegraph", detiknya berjalan, tetapi
        // arahnya baru dihitung pada detik peluru dilepas — jadi tidak ada yang
        // bisa dibaca dan tidak ada yang bisa dihindari. Sekarang sudutnya
        // DIBEKUKAN saat telegraph dimulai (kontrak stage: pola serangan
        // dikunci pada saat telegraph) dan digambar memakai penanda lajur yang
        // memang sudah dialokasikan dan menganggur di fase ini.
        const p = b.parts.group.position;
        const angle = Math.atan2(camera.position.z - p.z, camera.position.x - p.x);
        const reach = choice === 2 ? B.wave.speed * B.wave.lifeSec * 0.5 : 220;
        const lane = { x0: p.x, z0: p.z,
            x1: p.x + Math.cos(angle) * reach, z1: p.z + Math.sin(angle) * reach };
        b.attackData = { angle, lane };
        if (choice === 2) {
            b.attackState = 'waveTelegraph'; b.attackT = B.wave.telegraphSec;
            setLaneMesh(b.telegraphs.charge, lane);
        } else {
            b.attackState = 'cannonTelegraph'; b.attackT = B.cannon.telegraphSec;
            setLaneMesh(b.telegraphs.lunge, lane);
        }
        break;
    }
    }
    b.hazardsCleared = false;
}

/**
 * Satu proyektil, LAHIR DI MONCONG. Versi lama selalu memakai titik asal grup
 * boss, jadi peluru muncul begitu saja di tengah badan — cacat yang sama yang
 * sudah diperbaiki pada gunship dan tank ("peluru harus benar-benar keluar dari
 * moncong senjatanya"), dan yang menjadi jauh lebih kentara sejak chassis fase 1
 * berubah menjadi panser sepanjang 84 unit.
 *
 * `cruiseY` tetap tinggi jelajah yang lama: uji kena bersifat 2D (x/z), jadi
 * peluru yang dibiarkan di ketinggian moncong akan melintas DI ATAS kepala
 * player padahal tercatat mengenainya — persis alasan rudal gunship menukik.
 */
function spawnShot(b, kind, speed, damage, radius, tx, tz, muzzle) {
    const p = b.shots.find(x => !x.active); if (!p) return false;
    const at = b.parts.group.position;
    const cruiseY = kind === 'cannon' ? 24 : 29;
    if (muzzle) muzzle.getWorldPosition(muz); else muz.set(at.x, cruiseY, at.z);
    // Sudut dihitung DARI MONCONG ke sasaran, bukan dari titik pusat badan.
    // Memindahkan titik lahir ke moncong tanpa ini justru membuat tembakannya
    // MELESET sejauh simpangan moncong itu sendiri — menara duduk ~32 unit di
    // depan dan 5 unit ke kanan poros, jadi seluruh rentetannya lewat begitu saja.
    const angle = Math.atan2(tz - muz.z, tx - muz.x);
    p.active = true; p.kind = kind; p.speed = speed; p.damage = damage; p.radius = radius;
    p.dx = Math.cos(angle); p.dz = Math.sin(angle); p.life = 5; p.cruiseY = cruiseY;
    p.body.visible = true; p.body.position.set(muz.x, muz.y, muz.z);
    p.body.scale.setScalar(kind === 'cannon' ? 2.2 : 1);
    return true;
}

function spawnWaves(b, frozen) {
    const B = bossCfg(), p = b.parts.group.position;
    // Sudut DIBEKUKAN saat telegraph, bukan dihitung ulang saat melepas.
    const base = frozen != null ? frozen
        : Math.atan2(camera.position.z - p.z, camera.position.x - p.x);
    for (const off of [-0.32, 0, 0.32]) {
        const w = b.waves.find(x => !x.active); if (!w) break;
        w.active = true; w.kind = 'wave'; w.x = p.x; w.z = p.z;
        w.dx = Math.cos(base + off); w.dz = Math.sin(base + off);
        w.speed = B.wave.speed; w.damage = B.wave.damage; w.radius = B.wave.radius;
        w.life = B.wave.lifeSec; w.body.visible = true;
        w.body.position.set(w.x, 0.7, w.z); w.body.rotation.y = -(base + off);
    }
}

function updateArtillery(b, dt) {
    const B = bossCfg();
    b.mortarT -= dt;
    if (b.mortarLeft > 0 && b.mortarT <= 0 && fireArtillery(b)) {
        b.mortarLeft--; b.mortarT += B.artillery.burstGapSec;
    }
    for (const a of b.artillery) if (a.active) {
        // Stage-4 mortar: gravity determines the arc; horizontal correction
        // follows the player until the final lock window, then stays fixed.
        if (!a.locked) {
            a.x = camera.position.x; a.z = camera.position.z;
            a.vx = (a.x - a.shell.position.x) / Math.max(0.001, a.t);
            a.vz = (a.z - a.shell.position.z) / Math.max(0.001, a.t);
            a.marker.position.set(a.x, 0.38, a.z);
            if (a.t <= B.artillery.lockSec) {
                a.locked = true; a.marker.material.opacity = 0.82;
                a.snd = playSFX(sfxTankIncoming, 0.7, a);
            }
        }
        const step = Math.min(dt, a.t);
        a.shell.position.x += a.vx * step; a.shell.position.z += a.vz * step;
        a.shell.position.y += a.vy * step - 0.5 * B.artillery.gravity * step * step;
        a.vy -= B.artillery.gravity * step; a.t -= step;
        tmp.set(a.vx, a.vy, a.vz).normalize(); a.shell.quaternion.setFromUnitVectors(UP, tmp);
        a.trailT -= dt;
        if (a.trailT <= 0) {
            a.trailT = 0.12;
            spawnGroundPuff(a.shell.position.x, a.shell.position.z, 0x8a8f96, 1.6, a.shell.position.y);
        }
        if (a.t <= 0) {
            queueBoom(a.x, 2, a.z, B.artillery.radius, true,
                B.artillery.damage, 1, sfxTankBlast);
            a.active = false; a.shell.visible = false; a.marker.visible = false;
            stopLoopSFX(a.snd); a.snd = null;
            addCamShake(2.4);
        }
    }
    if (b.phase !== 'hardline' && b.mortarLeft <= 0 && !b.artillery.some(a => a.active)) endAttack(b);
}

function moveToward(group, x, z, speed, dt) {
    const dx = x - group.position.x, dz = z - group.position.z;
    const d = Math.hypot(dx, dz);
    if (d <= speed * dt || d < 0.01) { group.position.x = x; group.position.z = z; return true; }
    group.position.x += dx / d * speed * dt; group.position.z += dz / d * speed * dt;
    return false;
}

function updateCharge(b, dt, ctx = {}) {
    const B = bossCfg(), d = b.attackData, g = b.parts.group;
    if (!d) { endAttack(b); return; }
    d.t = (d.t || 0) + dt;
    if (d.state === 'align') {
        // Hanya jalur memutar (monumen menghalangi) yang masih perlu berjalan ke
        // pangkal lane. Kalau tersangkut, lane dipangkas ke posisi sekarang —
        // dulu tanpa ini boss bisa mendorong tembok tanpa pernah menyerang.
        const arrived = moveToward(g, d.path.x0, d.path.z0, B.moveSpeed * 1.4, dt);
        if (ctx.clampBoss) ctx.clampBoss(g.position);
        faceToward(b, d.path.x1, d.path.z1, B.turnRadPerSec, dt);
        if (arrived || d.t > ALIGN_MAX_SEC) {
            d.path.x0 = g.position.x; d.path.z0 = g.position.z;
            d.state = 'telegraph'; d.t = 0; b.attackT = B.charge.telegraphSec;
            setLaneMesh(b.telegraphs.charge, d.path);
        }
        return;
    }
    if (d.state === 'telegraph') {
        b.attackT -= dt;
        // Face the locked warning lane, even if the player dodges sideways.
        faceToward(b, d.path.x1, d.path.z1, B.turnRadPerSec, dt);
        b.telegraphs.charge.material.opacity = 0.24 + Math.sin(b.hoverT * 16) * 0.1;
        if (b.attackT <= 0) {
            d.state = 'commit'; d.t = 0; b.telegraphs.charge.visible = false;
            playSFX(sfxHorn, 0.7, g.position, 0.8);
            b.actionKick = 1;
        }
        return;
    }
    const oldX = g.position.x, oldZ = g.position.z;
    const stepSpeed = attackSpeed(B.charge.speed, d.t, B.motion.attackRampSec);
    const arrived = moveToward(g, d.path.x1, d.path.z1, stepSpeed, dt);
    if (ctx.clampBoss) ctx.clampBoss(g.position);
    if (!d.hit && segPointDist2(oldX, 0, oldZ, g.position.x, 0, g.position.z,
        camera.position.x, 0, camera.position.z) < (B.bodyRadius + player.radius) ** 2) {
        d.hit = true; queueBoom(camera.position.x, 4, camera.position.z, 2,
            true, B.charge.damage, 1, sfxSlam); addCamShake(3);
    }
    const moved = Math.hypot(g.position.x - oldX, g.position.z - oldZ);
    if (arrived || d.t > CHARGE_MAX_SEC || moved < stepSpeed * dt * 0.2) endAttack(b);
}

function attackSpeed(top, elapsed, ramp) {
    const k = clamp(elapsed / Math.max(0.01, ramp), 0, 1);
    return top * (0.25 + 0.75 * k * k * (3 - 2 * k));
}

/**
 * SATU sumber untuk gelombang seismik: lingkaran yang digambar dan ledakan yang
 * dilepas membaca fungsi yang sama, jadi keduanya tidak bisa berselisih.
 *
 * Bug yang diperbaiki: penandanya digambar TEPAT DI BOSS sementara ledakannya
 * jatuh 0.36R/0.72R DI DEPANNYA — terukur 18 unit meleset dari lingkaran yang
 * dijanjikan. Player yang berdiri di tepi belakang lingkaran aman, dan yang
 * berdiri di luar lingkaran bagian depan tetap kena. Sebuah telegraph adalah
 * janji; kalau tidak menandai daerah yang benar, ia menyesatkan.
 */
function seismicSpot(b, beat) {
    const B = bossCfg(), p = b.attackData;
    return { x: p.x, z: p.z,
        r: B.seismic.radius * (beat === 0 ? 0.62 : 0.68) };
}

/** Tempatkan kedua lingkaran pada titik ledaknya. Dipanggil saat serangan
 *  DIMULAI juga, supaya penandanya tidak berkedip satu frame di posisi lama. */
function placeSeismicTelegraphs(b) {
    const a0 = seismicSpot(b, 0), a1 = seismicSpot(b, 1);
    b.telegraphs.seismicA.position.set(a0.x, 0.36, a0.z);
    b.telegraphs.seismicB.position.set(a1.x, 0.35, a1.z);
    return [a0, a1];
}

function updateSeismic(b, dt) {
    const B = bossCfg();
    b.attackT -= dt;
    const [a0, a1] = placeSeismicTelegraphs(b);
    if (b.attackState === 'seismicTelegraph' && b.attackT <= 0) {
        queueBoom(a0.x, 2, a0.z, a0.r, true, B.seismic.damage, 1, sfxSlam);
        b.telegraphs.seismicA.visible = false;
        b.attackState = 'seismicSecond'; b.attackT = B.seismic.gapSec;
    } else if (b.attackState === 'seismicSecond' && b.attackT <= 0) {
        queueBoom(a1.x, 2, a1.z, a1.r, true, B.seismic.damage, 1, sfxSlam);
        b.telegraphs.seismicB.visible = false; endAttack(b);
    }
}

// Menara membidik SENDIRI. Badan sudah diputar `faceToward`, jadi yang tersisa
// hanyalah sudut sisa terhadap player — tanpa ini laras diam menghadap lurus ke
// depan sementara peluru berangkat ke arah lain, dan itulah yang membuat
// tembakannya terlihat tidak keluar dari moncongnya.
function aimTurret(b, dt) {
    const g = b.parts.group, t = b.parts.turret;
    const want = Math.atan2(camera.position.x - g.position.x,
        camera.position.z - g.position.z) - g.rotation.y;
    let d = want - t.rotation.y;
    while (d > Math.PI) d -= Math.PI * 2;
    while (d < -Math.PI) d += Math.PI * 2;
    t.rotation.y += clamp(d, -2.6 * dt, 2.6 * dt);
}

function updateTurretAttack(b, dt) {
    const B = bossCfg(), p = b.parts.group.position;
    if (b.attackState === 'turretTelegraph') {
        b.attackT -= dt;
        faceToward(b, camera.position.x, camera.position.z, B.turnRadPerSec, dt);
        aimTurret(b, dt);
        if (b.attackT <= 0) {
            b.attackState = 'turretBurst'; b.turretLeft = B.turret.burst | 0; b.turretT = 0;
        }
        return;
    }
    if (b.attackState === 'turretBurst') {
        b.turretT -= dt;
        aimTurret(b, dt);
        if (b.turretLeft > 0 && b.turretT <= 0) {
            spawnShot(b, 'turret', B.turret.bulletSpeed, B.turret.damage, 2.4,
                camera.position.x, camera.position.z, b.parts.muzzleFlash);
            b.parts.muzzleFlash.material.opacity = 1; playSFX(sfxTankMG, 0.55, p);
            b.turretLeft--; b.turretT = B.turret.intervalSec;
        }
        if (b.turretLeft <= 0 && b.turretT <= 0) b.attackState = 'waitProjectiles';
    }
}

function updateBlade(b, dt, ctx) {
    const B = bossCfg(), p = b.parts.group.position;
    if (b.attackState === 'bladeApproach') {
        const d = pursue(b, dt, ctx, B.combat.dashSpeed, B.blade.radius * 0.7);
        b.attackT -= dt;
        if (d <= B.blade.radius || b.attackT <= 0) {
            b.moveVX = b.moveVZ = 0;
            b.attackState = 'bladeTelegraph'; b.attackT = B.blade.telegraphSec;
            b.attackData = { hit: false };
            b.telegraphs.blade.visible = true;
        }
        return;
    }
    b.attackT -= dt; b.telegraphs.blade.position.set(p.x, 0.35, p.z);
    const state = b.attackState;
    const duration = state === 'bladeTelegraph' ? B.blade.telegraphSec
        : state === 'bladeFirst' ? B.blade.firstSwingSec
            : state === 'bladeSecond' ? B.blade.secondGapSec : B.blade.recoverSec;
    const k = clamp(1 - b.attackT / duration, 0, 1);
    poseMahapatihBlade(b.parts, state, k, B.blade.radius);
    if ((state === 'bladeFirst' || state === 'bladeSecond') && k >= 0.48 && !b.attackData.hit) {
        b.attackData.hit = true; b.actionKick = 1;
        queueBoom(p.x, 4, p.z, B.blade.radius, true, B.blade.damage, 1, sfxMeleeHit);
        if (Math.hypot(camera.position.x - p.x, camera.position.z - p.z) < B.blade.radius)
            addCamShake(B.blade.hitShake);
    }
    if (b.attackT > 0) return;
    if (state === 'bladeTelegraph') {
        b.attackState = 'bladeFirst'; b.attackT = B.blade.firstSwingSec;
        b.attackData.hit = false; playSFX(sfxEnergySlash, 0.7, p);
    } else if (state === 'bladeFirst') {
        b.attackState = 'bladeSecond'; b.attackT = B.blade.secondGapSec;
        b.attackData.hit = false; playSFX(sfxEnergySlash, 0.8, p, 0.86);
    } else if (state === 'bladeSecond') {
        b.telegraphs.blade.visible = false;
        b.attackState = 'bladeRecover'; b.attackT = B.blade.recoverSec;
    } else {
        for (const trail of b.parts.slashTrails) trail.visible = false;
        endAttack(b);
    }
}

function updateLunge(b, dt, ctx) {
    const B = bossCfg(), d = b.attackData, g = b.parts.group;
    if (b.attackState === 'lungeTelegraph') {
        b.attackT -= dt;
        faceToward(b, d.path.x1, d.path.z1, B.turnRadPerSec, dt);
        if (b.attackT <= 0) {
            b.attackState = 'lungeCommit'; b.telegraphs.lunge.visible = false;
            d.t = 0; b.actionKick = 1;
        }
        return;
    }
    const oldX = g.position.x, oldZ = g.position.z;
    d.t = (d.t || 0) + dt;
    const stepSpeed = attackSpeed(B.lunge.speed, d.t, B.motion.attackRampSec);
    const arrived = moveToward(g, d.path.x1, d.path.z1, stepSpeed, dt);
    if (ctx.clampBoss) ctx.clampBoss(g.position);
    if (!d.hit && segPointDist2(oldX, 0, oldZ, g.position.x, 0, g.position.z,
        camera.position.x, 0, camera.position.z) < (B.lunge.width + player.radius) ** 2) {
        d.hit = true; queueBoom(camera.position.x, 4, camera.position.z, 2,
            true, B.lunge.damage, 1, sfxSlam);
    }
    // Sama seperti tabrakan: menghantam batas arena MENGAKHIRI terjangan.
    const moved = Math.hypot(g.position.x - oldX, g.position.z - oldZ);
    if (arrived || d.t > CHARGE_MAX_SEC || moved < stepSpeed * dt * 0.2) endAttack(b);
}

function updatePersonalAttack(b, dt, ctx) {
    const B = bossCfg();
    if (b.attackState.startsWith('blade')) {
        updateBlade(b, dt, ctx); return;
    }
    if (b.attackState === 'lungeTelegraph' || b.attackState === 'lungeCommit') {
        updateLunge(b, dt, ctx); return;
    }
    if (b.attackState === 'waveTelegraph') {
        b.attackT -= dt;
        // Badan berputar ke lajur yang DITANDAI, bukan ke player: penandanya
        // yang jadi janji, dan boss terlihat memang membidik ke sana.
        if (b.attackData) faceToward(b, b.attackData.lane.x1,
            b.attackData.lane.z1, B.turnRadPerSec, dt);
        if (b.attackT <= 0) {
            spawnWaves(b, b.attackData?.angle);
            b.actionKick = 0.7; playSFX(sfxEnergyCannon, 0.6, b.parts.group.position, 1.35);
            b.telegraphs.charge.visible = false;
            b.attackState = 'waitProjectiles';
        }
        return;
    }
    if (b.attackState === 'cannonTelegraph') {
        b.attackT -= dt;
        if (b.attackData) faceToward(b, b.attackData.lane.x1,
            b.attackData.lane.z1, B.turnRadPerSec, dt);
        if (b.attackT <= 0) {
            // Sasarannya adalah UJUNG LAJUR YANG DITANDAI, jadi peluru terbang
            // ke titik yang sama dengan yang dijanjikan telegraph-nya.
            const lane = b.attackData?.lane;
            b.actionKick = 1;
            spawnShot(b, 'cannon', B.cannon.speed, B.cannon.damage, B.cannon.radius,
                lane ? lane.x1 : camera.position.x, lane ? lane.z1 : camera.position.z,
                b.parts.cannonMuzzle);
            b.telegraphs.lunge.visible = false;
            playSFX(sfxEnergyCannon, 0.75, b.parts.group.position); b.attackState = 'waitProjectiles';
        }
    }
}

/**
 * Ledakan sebuah proyektil yang MENGENAI player, dipusatkan DI PLAYER.
 *
 * Bug yang diperbaiki: uji kena menggembungkan jarak dengan `player.radius`
 * (benar — player itu lingkaran, bukan titik), tetapi `processPendingBooms`
 * melukai hanya bila jarak pusat-ledakan ke player < radius ledakan, yaitu
 * memperlakukan player sebagai TITIK. Selisihnya persis `player.radius`: ada pita
 * selebar 5 unit tempat proyektil tercatat mengenai player, ledakannya digambar,
 * dan kerusakannya NOL. Terukur: 14 dari 14 peluru menara berakhir tanpa melukai
 * sama sekali — serangan yang paling sering dipakai boss praktis tidak berbahaya.
 *
 * Memusatkan ledakan di player adalah idiom yang SUDAH dipakai file ini untuk
 * benturan langsung (`updateCharge`/`updateLunge`), dan ia tetap melewati satu
 * jalur `queueBoom` yang sama — jadi armor, god-mode dan i-frame dodge tetap
 * berlaku, tidak ada logika kerusakan kedua.
 */
function hitPlayerWith(p) {
    queueBoom(camera.position.x, 3, camera.position.z, p.radius,
        true, p.damage, 1, sfxTankBlast);
}

function updateProjectiles(b, dt, ctx) {
    for (const p of b.waves) if (p.active) {
        const oldX = p.x, oldZ = p.z;
        p.x += p.dx * p.speed * dt; p.z += p.dz * p.speed * dt; p.life -= dt;
        p.body.position.set(p.x, 0.7, p.z);
        if (segPointDist2(oldX, 0, oldZ, p.x, 0, p.z,
            camera.position.x, 0, camera.position.z) < (p.radius + player.radius) ** 2) {
            hitPlayerWith(p); hideProjectile(p);
        } else if (p.life <= 0 || (ctx.projectileAllowed && !ctx.projectileAllowed(p.x, p.z))) hideProjectile(p);
    }
    for (const p of b.shots) if (p.active) {
        const oldX = p.body.position.x, oldZ = p.body.position.z;
        p.body.position.x += p.dx * p.speed * dt; p.body.position.z += p.dz * p.speed * dt;
        p.life -= dt;
        // Menukik ke tinggi jelajah: lahir di moncong, lalu turun ke ketinggian
        // badan supaya tidak terlihat melayang di atas kepala player.
        if (p.cruiseY != null)
            p.body.position.y += (p.cruiseY - p.body.position.y) * Math.min(1, dt * 5);
        if (segPointDist2(oldX, 0, oldZ, p.body.position.x, 0, p.body.position.z,
            camera.position.x, 0, camera.position.z) < (p.radius + player.radius) ** 2) {
            hitPlayerWith(p); hideProjectile(p);
        } else if (p.life <= 0 || (ctx.projectileAllowed
            && !ctx.projectileAllowed(p.body.position.x, p.body.position.z))) hideProjectile(p);
    }
}

function beginTransition(b, ctx) {
    const B = bossCfg(); clearMahapatihHazards(b);
    b.hp = 0; b.transitionT = B.transitionSec; b.attackState = 'transition';
    b.phaseBeat = 0;
    // Cangkang dilepas PADA FRAME PECAHNYA, bukan di akhir animasi: sejak detik
    // ini boss boleh bergerak dan bangkainya tetap di tempat.
    detachSiege(b);
    phaseChanged(b, 'transition', ctx); addCamShake(5);
    explodeAt(new THREE.Vector3(b.parts.group.position.x, 18,
        b.parts.group.position.z), 18, 1, sfxTankExplode);
}

function finishTransition(b, ctx) {
    const B = bossCfg(), p = b.parts;
    openSiegeShells(b, 1);        // cangkang berhenti terbuka, dan DIAM di sana
    p.combat.visible = true; p.combat.position.y = 9;
    p.combat.rotation.set(0, 0, 0); p.phaseRing.visible = false;
    b.hp = b.maxHp = B.combatHp; b.attackIndex = 0; b.attackState = 'cooldown'; b.attackT = B.attackGapSec;
    phaseChanged(b, 'personal', ctx);
}

function beginHardline(b, ctx) {
    const B = bossCfg(); clearMahapatihHazards(b);
    b.parts.pelvis.rotation.set(0, 0, 0); b.parts.combat.position.y = 9;
    for (const arm of b.parts.arms) arm.arm.rotation.set(0, 0, 0);
    b.hp = 0; b.maxHp = B.combatHp; b.attackIndex = 2;
    b.attackState = 'cooldown'; b.attackT = B.attackGapSec;
    b.sweepState = 'telegraph'; b.sweepT = B.hardline.sweepTelegraphSec;
    b.sweepAngle = 0; b.sweepHitCd = 0;
    b.transitionT = B.phaseFx.hardlineSec; b.phaseBeat = 0;
    b.attackState = 'phaseTransition';
    for (const h of b.hardlines) {
        h.hp = h.maxHp = B.hardline.anchorHp; h.alive = true;
        h.group.visible = true; h.core.visible = true; h.cable.visible = true;
    }
    phaseChanged(b, 'hardline', ctx);
}

function beginCore(b, ctx) {
    const B = bossCfg(); clearMahapatihHazards(b);
    // These are world wrecks now. attach keeps their exact world transform,
    // including a rotated/scaled carrier, while Core is free to pursue again.
    b.parts.group.updateMatrixWorld(true);
    for (const h of b.hardlines) b.parent.attach(h.group);
    b.hp = b.maxHp = B.coreHp; b.attackIndex = 2;
    b.attackState = 'cooldown'; b.attackT = B.attackGapSec;
    b.shutterOpen = false; b.shutterT = B.core.shutterClosedSec;
    b.transitionT = B.phaseFx.coreSec; b.phaseBeat = 0;
    b.attackState = 'phaseTransition';
    phaseChanged(b, 'core', ctx);
}

function updatePhaseTransition(b, dt, ctx) {
    const B = bossCfg(), p = b.parts;
    const siege = b.phase === 'transition', hard = b.phase === 'hardline';
    const duration = siege ? B.transitionSec : hard ? B.phaseFx.hardlineSec : B.phaseFx.coreSec;
    b.transitionT = Math.max(0, b.transitionT - dt);
    const k = 1 - b.transitionT / duration;
    const smooth = v => { v = clamp(v, 0, 1); return v * v * (3 - 2 * v); };
    // Time thresholds also run on skip: all beats resolve, then settle exactly.
    const beats = [0.18, 0.43, 0.72];
    while (b.phaseBeat < beats.length && k >= beats[b.phaseBeat]) {
        p.group.getWorldPosition(tmp); tmp.y += 22 + b.phaseBeat * 9;
        explodeAt(tmp, 12 + b.phaseBeat * 6, 1, siege ? sfxVehicleExplode : sfxZap);
        playSFX(b.phaseBeat === 2 ? sfxRoar : sfxPowerUp, 0.75, tmp, siege ? 0.85 : 1);
        addCamShake(B.phaseFx.pulseShake); b.phaseBeat++;
    }
    p.phaseRing.visible = true;
    p.phaseRing.material.color.setHex(hard ? 0x55aaff : PAL.amber);
    p.phaseRing.scale.setScalar(12 + smooth((k - 0.18) / 0.7) * 135);
    p.phaseRing.material.opacity = Math.sin(k * Math.PI) * 0.8;
    if (siege) {
        openSiegeShells(b, smooth((k - 0.18) / 0.48));
        const rise = smooth((k - 0.3) / 0.46);
        p.combat.visible = k >= 0.22;
        p.combat.position.y = -7 + rise * 16 + Math.sin(Math.PI * rise) * 8;
        p.combat.rotation.x = (1 - rise) * 0.35;
        p.torso.rotation.x = -Math.sin(rise * Math.PI) * 0.45;
        for (let i = 0; i < p.arms.length; i++) {
            p.arms[i].shoulder.rotation.z = (i ? -1 : 1) * Math.sin(k * Math.PI) * 0.9;
        }
    } else {
        p.aura.visible = true;
        const power = hard ? smooth(k / 0.75) : 1 - smooth((k - 0.35) / 0.4);
        p.aura.scale.set(31 * (0.8 + power * 0.2), 43, 29 * (0.8 + power * 0.2));
        p.aura.material.opacity = power * (0.18 + Math.sin(k * 80) * 0.05);
        p.torso.rotation.x = Math.sin(k * Math.PI * 2) * 0.22;
        p.torso.rotation.z = Math.sin(k * 95) * Math.sin(k * Math.PI) * 0.035;
        p.torso.position.y = 12 - Math.sin(k * Math.PI) * 3;
        p.head.rotation.x = -Math.sin(k * Math.PI) * 0.25;
        for (let i = 0; i < p.arms.length; i++) {
            p.arms[i].shoulder.rotation.z = (i ? -1 : 1) * Math.sin(k * Math.PI) * 0.65;
        }
        for (let i = 0; i < b.hardlines.length; i++) {
            const h = b.hardlines[i];
            if (hard) { h.group.visible = k > i * 0.12; h.cable.visible = k > 0.2 + i * 0.12; }
        }
        const opening = hard ? 0 : smooth((k - 0.55) / 0.4);
        p.shutterL.position.x = -3.2 - opening * 5.3;
        p.shutterR.position.x = 3.2 + opening * 5.3;
    }
    if (b.transitionT > 0) return;
    p.phaseRing.visible = false; p.torso.rotation.set(0, 0, 0);
    p.torso.position.y = 12; p.head.rotation.set(0, 0, 0);
    for (const arm of p.arms) arm.shoulder.rotation.set(0, 0, 0);
    if (siege) { finishTransition(b, ctx); return; }
    p.aura.visible = hard;
    b.attackState = 'cooldown'; b.attackT = B.attackGapSec;
    b.mortarT = 0; b.shutterOpen = !hard;
    b.shutterT = B.core.shutterOpenSec;
    // The scene releases its cinematic only after every joint has settled.
    if (ctx.onPhase) ctx.onPhase(b.phase, b);
}

function killMahapatih(b, ctx) {
    recordBossAchievement('mahapatih');
    const B = bossCfg(); clearMahapatihHazards(b);
    b.hp = 0; b.dead = true; b.deathDone = false; b.deathT = 0;
    b.attackState = 'dead';
    if (!b.rewardGranted) { b.rewardGranted = true; addScore(B.score); stats.kills++; }
    beginMahapatihDeath(b, ctx);
    phaseChanged(b, 'dying', ctx);
}

function updateHardlineSweep(b, dt) {
    const B = bossCfg(), t = b.telegraphs.sweep, p = b.parts.group.position;
    b.sweepHitCd = Math.max(0, b.sweepHitCd - dt);
    if (b.sweepState === 'telegraph') {
        b.sweepT -= dt; t.visible = true; t.position.set(p.x, 0.32, p.z);
        t.scale.x = 300; t.rotation.y = -b.sweepAngle;
        t.material.color.setHex(0x59bfff);
        t.material.opacity = 0.18 + Math.sin(b.hoverT * 15) * 0.07;
        if (b.sweepT <= 0) { b.sweepState = 'active'; t.material.opacity = 0.12; }
        return;
    }
    b.sweepAngle += B.hardline.sweepRadPerSec * dt; t.rotation.y = -b.sweepAngle;
    const dx = camera.position.x - p.x, dz = camera.position.z - p.z;
    const side = Math.abs(-Math.sin(b.sweepAngle) * dx + Math.cos(b.sweepAngle) * dz);
    const along = Math.abs(Math.cos(b.sweepAngle) * dx + Math.sin(b.sweepAngle) * dz);
    const playerAngle = Math.atan2(dz, dx) + b.parts.group.rotation.y;
    let quadrant = Math.round((playerAngle - Math.PI / 4) / (Math.PI * 2)
        * b.hardlines.length);
    quadrant = ((quadrant % b.hardlines.length) + b.hardlines.length) % b.hardlines.length;
    // Destroying an anchor permanently makes its arena quadrant safe.
    const sectorPowered = !!b.hardlines[quadrant]?.alive;
    if (sectorPowered && side < B.hardline.sweepWidth + player.radius
        && along < 150 && b.sweepHitCd <= 0) {
        if (damagePlayerElectric(B.hardline.sweepDamage, p.x, p.z)) {
            playSFX(sfxZap);
            b.combatFx.hitT = B.hardline.electricHitSec; b.combatFx.hits++;
            setAvatarElectricHit(B.hardline.electricHitSec);
        }
        b.sweepHitCd = B.hardline.sweepHitCooldownSec;
    }
}

function updateCoreShutters(b, dt) {
    const B = bossCfg(); b.shutterT -= dt;
    if (b.shutterT <= 0) {
        b.shutterOpen = !b.shutterOpen;
        b.shutterT = b.shutterOpen ? B.core.shutterOpenSec : B.core.shutterClosedSec;
    }
    const target = b.shutterOpen ? 8.5 : 3.2;
    b.parts.shutterL.position.x += (-target - b.parts.shutterL.position.x) * Math.min(1, dt * 7);
    b.parts.shutterR.position.x += (target - b.parts.shutterR.position.x) * Math.min(1, dt * 7);
}

// ===== VOLUME BADAN: lingkaran untuk robotnya, ELIPS untuk pansernya ========
// Chassis fase 1 kini panser 46x84 (2026-09-04). Sebuah lingkaran ber-jari-jari
// `hitRadius` tidak bisa mewakilinya: dipas ke lebarnya, hidung dan buritan jadi
// tak bisa ditembak; dipas ke panjangnya, peluru "kena" udara kosong di sampingnya
// — kedua-duanya persis cacat yang berulang kali diperbaiki di proyek ini
// ("yang digambar itulah yang kena"). Jadi fase `siege` memakai ELIPS yang
// BERPUTAR BERSAMA BADAN, dengan setengah-sumbu diambil dari `form.siegeBody`,
// yaitu ukuran lambung yang benar-benar dibangun. Fase lain tidak berubah sama
// sekali: robot personalnya memang bulat.
function siegeEllipse(b, pad = 0) {
    const f = b.parts.form.siegeBody;
    return { hw: f.halfWidth + pad, hl: f.halfLength + pad,
        yaw: b.parts.group.rotation.y };
}

/** Dunia -> ruang elips yang dinormalkan (lingkaran satuan). */
function toEllipse(e, cx, cz, wx, wz) {
    const c = Math.cos(e.yaw), s = Math.sin(e.yaw);
    const dx = wx - cx, dz = wz - cz;
    return { x: (dx * c - dz * s) / e.hw, z: (dx * s + dz * c) / e.hl };
}

function bodyHit(b, bx, bz, px, pz) {
    const B = bossCfg(), p = b.parts.group.position;
    if (b.phase !== 'siege')
        return segPointDist2(px, 0, pz, bx, 0, bz, p.x, 0, p.z) < B.hitRadius ** 2;
    // Menskala ruang secara anisotropik mengubah uji "ruas memotong elips"
    // menjadi "ruas memotong lingkaran satuan" — tetap EKSAK, bukan hampiran.
    const e = siegeEllipse(b);
    const a = toEllipse(e, p.x, p.z, px, pz);
    const c = toEllipse(e, p.x, p.z, bx, bz);
    return segPointDist2(a.x, 0, a.z, c.x, 0, c.z, 0, 0, 0) < 1;
}

/**
 * Swept hit for ONE just-moved player bullet. Called by the scene's
 * `bulletBlocked` hook inside updateBullets, before world collision consumes the
 * shot. Returning true tells the shared bullet loop to remove/impact it.
 */
export function mahapatihBulletHit(b, shot, ctx = {}) {
    if (!b || !shot || !b.active || b.dead || b.transitionT > 0 || b.phase === 'transition'
        || b.phase === 'dormant' || b.phase === 'dying' || b.phase === 'wreck') return false;
    const B = bossCfg();
    const bx = shot.mesh.position.x, bz = shot.mesh.position.z;
    if (b.phase === 'hardline') {
        for (const h of b.hardlines) if (h.alive) {
            h.group.getWorldPosition(tmp);
            if (segPointDist2(shot.px, 0, shot.pz, bx, 0, bz,
                tmp.x, 0, tmp.z) < B.hardline.hitRadius ** 2) {
                const damage = shot.damage != null ? shot.damage : CFG.weapons.bulletDamage;
                h.hp -= Math.max(1, damage); h.hitT = 1; stats.hits++;
                if (h.hp <= 0) {
                    h.hp = 0; h.alive = false; h.core.visible = false; h.cable.visible = false;
                    explodeAt(new THREE.Vector3(tmp.x, 7, tmp.z), 12, 1, sfxVehicleExplode);
                    const remaining = b.hardlines.filter(x => x.alive).length;
                    if (ctx.onAnchor) ctx.onAnchor(h.index, remaining);
                    if (remaining === 0) beginCore(b, ctx);
                }
                return true;
            }
        }
        // Direct body fire strikes the visibly powered shield and is consumed.
        return bodyHit(b, bx, bz, shot.px, shot.pz);
    }
    if (!bodyHit(b, bx, bz, shot.px, shot.pz)) return false;
    if (b.phase !== 'core' || b.shutterOpen) {
        const damage = shot.damage != null ? shot.damage : CFG.weapons.bulletDamage;
        damageMahapatih(b, damage, { ctx }); stats.hits++;
    }
    // Closed core shutters still physically stop the bullet but take no damage.
    return true;
}

/** Direct debug/external damage; normal gunplay is handled by swept hit tests. */
export function damageMahapatih(b, damage, opts = {}) {
    if (!b || !b.active || b.dead || b.transitionT > 0 || b.phase === 'dormant'
        || b.phase === 'transition' || b.phase === 'hardline') return false;
    if (b.phase === 'core' && !b.shutterOpen && !opts.force) return false;
    const ctx = opts.ctx || {};
    b.hp -= Math.max(1, damage); b.hitT = 1;
    if (b.hp <= 0) {
        if (b.phase === 'siege') beginTransition(b, ctx);
        else if (b.phase === 'personal') beginHardline(b, ctx);
        else if (b.phase === 'core') killMahapatih(b, ctx);
    }
    return true;
}

// Panser fase 1 = diesel enam roda; robot personalnya = reaktor + hentakan kaki.
function bossSound(b, moveK) {
    const at = b.parts.group.position;
    if (b.phase === 'siege') hum('mahapatih', engChassis, at, 0.55 + 0.2 * Math.min(1, moveK), 0.72 + 0.3 * moveK);
    else if (b.phase !== 'dormant') {
        hum('mahapatih', engReactor, at, 0.6, b.phase === 'core' ? 1.18 : 1);
        if (b.phase === 'hardline') hum('mahapatih-arc', engElectric, at, 0.7);
        const foot = Math.floor(b.gaitT / Math.PI);
        if (foot !== b.footN) { if (moveK > 0.12) playSFX(sfxStomp, 0.7, at); b.footN = foot; }
    }
}

function updateRig(b, dt) {
    const p = b.parts; b.hoverT += dt;
    p.siegeMortar.tube.position.y *= Math.exp(-dt * 9);
    p.combatMortar.tube.position.y *= Math.exp(-dt * 9);
    b.actionKick = Math.max(0, b.actionKick - dt * 4.5);
    p.muzzleFlash.material.opacity = Math.max(0, p.muzzleFlash.material.opacity - dt * 12);
    if (b.hitT > 0) b.hitT = Math.max(0, b.hitT - dt * 6);
    // Roda berputar sejauh JARAK YANG BENAR-BENAR DITEMPUH (berguling tanpa
    // slip), bukan mengikuti pencacah waktu — chassis yang berdiri diam karena
    // itu tidak bisa lagi "berjalan di tempat".
    const B = bossCfg();
    const moveK = clamp((b.speedNow || 0) / Math.max(1, B.moveSpeed), 0, 1.8);
    const poseEase = 1 - Math.exp(-dt * 10);
    b.gaitT += dt * (2.4 + moveK * 6.5);
    if (b.phase !== 'dying' && b.phase !== 'wreck') bossSound(b, moveK);
    if (b.phase === 'siege') {
        // Menara MELACAK player terus-menerus, bukan hanya saat menembak: sebuah
        // meriam yang diam menghadap lurus ke depan lalu tiba-tiba melepas
        // peluru ke samping adalah persis yang membuat serangannya terlihat
        // tidak keluar dari moncongnya.
        if (!b.dead) aimTurret(b, dt);
        // Upper weapon mass settles under acceleration and the charge release;
        // leave the grounded wheels and gameplay carrier level.
        const pitch = clamp(b.accelNow / B.motion.acceleration, -1, 1) * -0.055
            - b.actionKick * 0.08;
        p.turret.rotation.x += (pitch - p.turret.rotation.x) * poseEase;
        // SETIR: sudut roda depan diturunkan dari laju yaw badan, dengan sedikit
        // kelambanan. Ia ditulis pada pivot `steer` yang MEMBUNGKUS pivot guling,
        // jadi ban berputar pada sumbunya sendiri yang sudah dibelokkan.
        const want = clamp((b.yawRate || 0) * STEER_GAIN, -STEER_MAX, STEER_MAX);
        b.steerNow += (want - b.steerNow) * Math.min(1, dt * STEER_EASE);
        // Depan = +z, sumbu ban di X: berguling maju berarti rotation.x MEMBESAR.
        const spin = (b.rollNow || 0) * dt / WHEEL_R;
        for (const w of p.wheels) {
            w.hub.rotation.x += spin;
            if (w.steers) w.steer.rotation.y = b.steerNow;
            // Ayun suspensi tipis, hanya selagi berjalan.
            w.steer.position.y = w.baseY
                + Math.sin(b.gaitT * 1.7 + w.bobPhase) * SUSPENSION * Math.min(1, moveK);
        }
    } else if (b.phase === 'personal' || b.phase === 'hardline' || b.phase === 'core') {
        const yaw = p.group.rotation.y;
        const forward = (b.moveVX * Math.sin(yaw) + b.moveVZ * Math.cos(yaw))
            / Math.max(1, B.combat.dashSpeed);
        const sideways = (b.moveVX * Math.cos(yaw) - b.moveVZ * Math.sin(yaw))
            / Math.max(1, B.combat.dashSpeed);
        const windup = b.attackState.endsWith('Telegraph');
        const committed = b.attackState === 'lungeCommit';
        const blade = b.attackState.startsWith('blade');
        const stride = Math.sin(b.gaitT) * Math.min(1, moveK);
        p.combat.position.y = 9 + Math.sin(b.hoverT * 2.4) * 0.35
            + Math.abs(stride) * 1.4;
        // Anticipation -> release -> follow-through, on the upper-body rig.
        // The root remains upright, so collision and locked lanes cannot drift.
        const pitch = windup ? -0.13 : committed ? 0.28
            : forward * 0.16 + b.actionKick * 0.14;
        const roll = -sideways * 0.18;
        p.torso.rotation.x += (pitch - p.torso.rotation.x) * poseEase;
        p.torso.rotation.z += (roll - p.torso.rotation.z) * poseEase;
        const twist = blade ? (b.attackState === 'bladeSecond' ? -0.3 : 0.3) : stride * 0.045;
        p.torso.rotation.y += (twist - p.torso.rotation.y) * poseEase;
        p.torso.position.y += ((windup ? 10 : 12) - p.torso.position.y) * poseEase;
        p.head.rotation.y = -p.torso.rotation.y * 0.65;
        p.shoulderCannon.position.z = -b.actionKick * 1.8;
        for (let i = 0; i < p.legsCombat.length; i++) {
            const sign = i ? -1 : 1;
            p.legsCombat[i].rotation.x = stride * sign * 0.45;
            p.legsCombat[i].rotation.z = -sideways * 0.12;
            const armPitch = blade ? -0.3 : windup ? -0.22 : -stride * sign * 0.22;
            p.arms[i].shoulder.rotation.x += (armPitch - p.arms[i].shoulder.rotation.x) * poseEase;
        }
        if (!b.attackState.startsWith('blade')) for (const blade of p.blades) {
            blade.rotation.x *= Math.exp(-dt * 5);
            blade.rotation.z *= Math.exp(-dt * 5);
        }
    }
    p.materials.core.color.setHex(b.hitT > 0 ? PAL.white : 0xff2020);
    if (b.phase === 'hardline' && b.transitionT <= 0) {
        // Stationary carrier, fixed facing; only small breathing and joint
        // corrections animate. Anchors and their safe sectors cannot rotate.
        p.aura.visible = true;
        p.aura.material.opacity = 0.16 + Math.sin(b.hoverT * 3.1) * 0.045;
        const pulse = 1 + Math.sin(b.hoverT * 2.3) * 0.025;
        p.aura.scale.set(31 * pulse, 43 * pulse, 29 * pulse);
        p.torso.position.y = 12 + Math.sin(b.hoverT * 2.2) * 0.45;
        p.torso.rotation.x = Math.sin(b.hoverT * 1.6) * 0.025;
        p.head.rotation.x = Math.sin(b.hoverT * 1.3) * 0.035;
        for (let i = 0; i < p.arms.length; i++)
            p.arms[i].shoulder.rotation.z = (i ? -1 : 1) * (0.08 + Math.sin(b.hoverT * 1.8) * 0.025);
    }
    if (b.phase === 'core' && b.transitionT <= 0) {
        // Bright open core and a rising warning pulse before shutters close.
        p.core.scale.setScalar(b.shutterOpen ? 1.12 + Math.sin(b.hoverT * 10) * 0.09 : 0.9);
        p.materials.core.color.setHex(b.hitT > 0 ? PAL.white : b.shutterOpen ? 0xffad48 : 0xff2020);
    }
    for (const h of b.hardlines) {
        h.hitT = Math.max(0, h.hitT - dt * 5);
        if (h.core.visible) h.core.scale.setScalar(1 + h.hitT * 0.24);
    }
}

function updateDeath(b, dt, ctx) {
    if (updateMahapatihDeath(b, dt)) {
        b.deathDone = true; b.dead = true; phaseChanged(b, 'wreck', ctx);
    }
}

/** Advance one boss frame. Context keeps map geometry out of the entity. */
export function updateMahapatih(b, dt, ctx = {}) {
    if (!b || !b.active) return;
    // The destruction director exclusively owns all joints once combat ends.
    if (b.phase === 'dying') { updateDeath(b, dt, ctx); return; }
    if (b.phase === 'wreck') return;
    // Laju NYATA badan frame lalu — rig kaki membacanya supaya langkahnya
    // mengikuti perpindahan sungguhan, bukan berdetak terus di tempat.
    const gp = b.parts.group.position, gy = b.parts.group.rotation.y;
    const mvX = gp.x - b.lastX, mvZ = gp.z - b.lastZ;
    const travel = Math.hypot(mvX, mvZ);
    const speed = dt > 1e-5 ? travel / dt : 0;
    b.accelNow = dt > 1e-5 ? (speed - b.speedNow) / dt : 0;
    b.speedNow = speed;
    // Arah guling roda ditentukan oleh komponen MAJU dari perpindahan: mundur
    // memutar ban ke belakang, dan mengitari tetap memutarnya sebanyak jarak
    // yang benar-benar ditempuh (panser tidak bisa menggeser menyamping).
    const fwd = mvX * Math.sin(gy) + mvZ * Math.cos(gy);
    b.rollNow = dt > 1e-5 ? (fwd >= 0 ? travel : -travel) / dt : 0;
    let dyaw = gy - b.lastYaw;
    while (dyaw > Math.PI) dyaw -= Math.PI * 2;
    while (dyaw < -Math.PI) dyaw += Math.PI * 2;
    b.yawRate = dt > 1e-5 ? dyaw / dt : 0;
    b.lastX = gp.x; b.lastZ = gp.z; b.lastYaw = gy;
    updateRig(b, dt); updateProjectiles(b, dt, ctx);
    if (b.phase === 'dormant') return;
    if (b.transitionT > 0 || b.phase === 'transition') { updatePhaseTransition(b, dt, ctx); return; }
    if (ctx.clampBoss) ctx.clampBoss(b.parts.group.position);
    if (b.phase === 'hardline') {
        b.moveVX = b.moveVZ = 0;
        if (!ctx.allowAttack) return;
        updateHardlineSweep(b, dt); updateMahapatihElectric(b, dt);
        // Continuous mortar stream; airborne shells do not delay the next launch.
        b.attackState = 'artillery'; b.hazardsCleared = false;
        if (b.mortarT <= 1e-8 && fireArtillery(b)) b.mortarT += bossCfg().hardline.barrageGapSec;
        updateArtillery(b, dt);
        return;
    }
    if (b.phase === 'core') updateCoreShutters(b, dt);
    if (!ctx.allowAttack) { b.moveVX = b.moveVZ = 0; return; }

    // Track player only outside committed paths. Phase 2 is faster but bounded
    // by the stage-supplied clamp and never teleports.
    if (b.attackState === 'cooldown') {
        const B = bossCfg();
        // Mobile phases pursue here; Hardline returns through its own loop.
        const p = b.parts.group.position;
        const dist = Math.hypot(camera.position.x - p.x, camera.position.z - p.z);
        b.chaseDist = pursue(b, dt, ctx, chaseSpeed(b, dist), B.chaseStandoff);
        b.attackT -= dt;
        if (b.attackT <= 0 && !anyHazard(b)) {
            if (b.phase === 'siege') startSiegeAttack(b, ctx);
            else startPersonalAttack(b);
        }
        return;
    }
    if (b.attackState === 'artillery') updateArtillery(b, dt);
    else if (b.attackState === 'charge') updateCharge(b, dt, ctx);
    else if (b.attackState === 'seismicTelegraph' || b.attackState === 'seismicSecond') updateSeismic(b, dt);
    else if (b.attackState === 'turretTelegraph' || b.attackState === 'turretBurst') updateTurretAttack(b, dt);
    else if (b.attackState === 'waitProjectiles') {
        // Gelombang hidup sampai `wave.lifeSec` detik: menunggunya sambil
        // mematung adalah jeda diam terpanjang yang dimiliki boss ini, jadi ia
        // tetap merangsek (pelan) selagi proyektilnya melayang.
        const B2 = bossCfg();
        b.chaseDist = pursue(b, dt, ctx,
            chaseSpeed(b, Math.hypot(camera.position.x - gp.x,
                camera.position.z - gp.z)) * B2.motion.waitSpeedMul,
            B2.chaseStandoff);
        if (!b.waves.some(p => p.active) && !b.shots.some(p => p.active)) endAttack(b);
    } else updatePersonalAttack(b, dt, ctx);
}

function pushCircle(pos, x, z, radius) {
    const dx = pos.x - x, dz = pos.z - z, d2 = dx * dx + dz * dz;
    if (d2 >= radius * radius) return false;
    if (d2 < 1e-6) { pos.x = x - radius; return true; }
    const d = Math.sqrt(d2); pos.x = x + dx / d * radius; pos.z = z + dz / d * radius;
    return true;
}

/** Dorong keluar dari elips badan panser; `radius` menebalkan KEDUA sumbu. */
function pushEllipse(pos, cx, cz, e) {
    const l = toEllipse(e, cx, cz, pos.x, pos.z);
    const d2 = l.x * l.x + l.z * l.z;
    if (d2 >= 1) return false;
    let lx = l.x, lz = l.z;
    if (d2 < 1e-9) { lx = 1; lz = 0; }
    else { const d = Math.sqrt(d2); lx /= d; lz /= d; }
    const ox = lx * e.hw, oz = lz * e.hl;
    const c = Math.cos(e.yaw), s = Math.sin(e.yaw);
    pos.x = cx + ox * c + oz * s; pos.z = cz - ox * s + oz * c;
    return true;
}

/** Player/body collision that follows the visible phase and persistent wreck. */
export function resolveMahapatihBlock(b, pos, radius = player.radius) {
    if (!b || !b.active || !b.parts.group.visible) return false;
    const B = bossCfg(), p = b.parts.group.position;
    // Fase siege memakai elips yang sama dengan uji tembak, jadi badan yang
    // menahan player PERSIS badan yang bisa ditembak dan yang digambar.
    let hit = b.phase === 'siege'
        ? pushEllipse(pos, p.x, p.z, siegeEllipse(b, radius))
        : pushCircle(pos, p.x, p.z,
            radius + B.bodyRadius * (b.phase === 'personal' || b.phase === 'core' ? 0.72 : 1));
    if (b.phase === 'hardline') for (const h of b.hardlines) if (h.alive) {
        h.group.getWorldPosition(tmp);
        hit = pushCircle(pos, tmp.x, tmp.z, radius + B.hardline.hitRadius * 0.72) || hit;
    }
    return hit;
}

/** Direct anchor damage surface for deterministic smoke/debug phase simulation. */
export function damageMahapatihHardline(b, index, damage, ctx = {}) {
    if (!b || b.phase !== 'hardline' || b.transitionT > 0) return false;
    const h = b.hardlines[index];
    if (!h || !h.alive) return false;
    h.hp -= Math.max(1, damage); h.hitT = 1;
    if (h.hp <= 0) {
        h.hp = 0; h.alive = false; h.core.visible = false; h.cable.visible = false;
        h.group.getWorldPosition(tmp);
        explodeAt(new THREE.Vector3(tmp.x, 7, tmp.z), 12, 1, sfxVehicleExplode);
        const remaining = b.hardlines.filter(x => x.alive).length;
        if (ctx.onAnchor) ctx.onAnchor(h.index, remaining);
        if (remaining === 0) beginCore(b, ctx);
    }
    return true;
}

export function disposeMahapatih(b) {
    if (!b) return;
    clearMahapatihHazards(b); b.active = false;
    const roots = [b.parts.group, b.deathFx.root,
        b.combatFx.root, ...b.hardlines.filter(h => h.group.parent !== b.parts.group).map(h => h.group),
        ...(b.siegeDetached ? [b.parts.siege] : []),
        ...b.artillery.flatMap(a => [a.shell, a.marker]),
        ...b.waves.map(p => p.body), ...b.shots.map(p => p.body),
        ...Object.values(b.telegraphs)];
    for (const root of roots) {
        if (root.parent) root.parent.remove(root);
        root.traverse?.(o => {
            if (o.geometry?.dispose) o.geometry.dispose();
            const materials = Array.isArray(o.material) ? o.material : (o.material ? [o.material] : []);
            for (const m of materials) if (m.dispose) m.dispose();
        });
    }
}

export function mahapatihDebug(b) {
    if (!b) return null;
    const B = bossCfg();
    return {
        active: b.active, phase: b.phase, phaseSerial: b.phaseSerial,
        form: b.parts.form,
        // Bangkai cangkang: terlepas dari boss dan tertinggal di tempatnya.
        wreck: {
            detached: b.siegeDetached === true,
            attachedToBoss: b.parts.siege.parent === b.parts.group,
            anchor: { x: b.parts.siege.position.x, y: b.parts.siege.position.y,
                z: b.parts.siege.position.z, yaw: b.parts.siege.rotation.y },
            shells: [b.parts.shellL, b.parts.shellR].map(sh => ({
                x: sh.position.x, y: sh.position.y, rz: sh.rotation.z })),
            splitGap: b.parts.shellR.position.x - b.parts.shellL.position.x,
        },
        hp: b.hp, maxHp: b.maxHp, dead: b.dead, deathDone: b.deathDone,
        destruction: mahapatihDeathDebug(b.deathFx),
        rewardGranted: b.rewardGranted, attack: b.attackState,
        attackIndex: b.attackIndex, attackT: b.attackT,
        hitVolumes: {
            body: { x: b.parts.group.position.x, z: b.parts.group.position.z,
                radius: B.hitRadius },
            collisionRadius: B.bodyRadius,
            // Fase siege: elips badan panser, diturunkan dari lambung terbangun.
            siege: { ...b.parts.form.siegeBody, yaw: b.parts.group.rotation.y },
            coreOpen: b.phase === 'core' && b.shutterOpen,
        },
        transitionComplete: b.phase !== 'transition' && b.transitionT <= 0,
        transitionT: b.transitionT, phaseBeat: b.phaseBeat,
        electric: { hits: b.combatFx.hits, hitVisible: b.combatFx.hit.visible,
            sweepVisible: b.combatFx.sweep.visible },
        auraVisible: b.parts.aura.visible,
        hardlines: b.hardlines.map(h => {
            const p = new THREE.Vector3(); h.group.getWorldPosition(p);
            return { index: h.index, hp: h.hp, maxHp: h.maxHp,
                alive: h.alive, visible: h.group.visible, x: p.x, z: p.z,
                detached: h.group.parent !== b.parts.group, hazardSectorEnabled: h.alive };
        }),
        anchorsRemaining: b.hardlines.filter(h => h.alive).length,
        countermand: b.phase === 'hardline' ? {
            state: b.sweepState, angle: b.sweepAngle, telegraphT: b.sweepT,
        } : null,
        artillery: b.artillery.map(a => ({ active: a.active, locked: a.locked,
            x: a.x, z: a.z, time: a.t })),
        telegraphs: Object.fromEntries(Object.entries(b.telegraphs)
            .map(([key, value]) => [key, { visible: value.visible,
                x: value.position.x, z: value.position.z,
                opacity: value.material.opacity } ])),
        chargePath: b.chargePath ? { ...b.chargePath } : null,
        lastChargePath: b.lastChargePath ? { ...b.lastChargePath } : null,
        // Perburuan: apa yang benar-benar bergerak, bukan yang diniatkan.
        chase: {
            speed: b.speedNow || 0, dist: b.chaseDist,
            velocity: { x: b.moveVX, z: b.moveVZ }, maneuverT: b.maneuverT,
            acceleration: b.accelNow, orbitSign: b.orbitSign,
            pose: { pitch: b.parts.torso.rotation.x, roll: b.parts.torso.rotation.z,
                twist: b.parts.torso.rotation.y, recoil: b.actionKick },
            roll: b.rollNow || 0, yawRate: b.yawRate || 0, steer: b.steerNow || 0,
            wheelRoll: b.parts.wheels.map(w => w.hub.rotation.x),
            standoff: B.chaseStandoff, walkSpeed: B.moveSpeed,
            combatSpeed: B.combat.speed, dashSpeed: B.combat.dashSpeed,
            x: b.parts.group.position.x, z: b.parts.group.position.z,
        },
        pools: { artillery: b.artillery.length, waves: b.waves.length,
            shots: b.shots.length },
        activeProjectiles: b.artillery.filter(a => a.active).length
            + b.waves.filter(p => p.active).length + b.shots.filter(p => p.active).length,
        hazardsCleared: !anyHazard(b), wreckVisible: b.phase === 'wreck' && b.parts.group.visible,
        zeroPointLights: (() => {
            let n = 0; b.parts.group.traverse(o => { if (o.isPointLight) n++; }); return n === 0;
        })(),
    };
}
