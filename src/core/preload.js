// Layar loading pra-game + pemanasan renderer. Three.js baru mengompilasi
// program shader sebuah material saat objeknya PERTAMA KALI dirender (objek
// visible=false tidak pernah dikompilasi) dan baru mengunggah tekstur saat
// draw pertama — itulah sumber "jeda" saat equip granat/medkit pertama atau
// spawn entitas pertama di tengah permainan. Solusi: di balik overlay loading
// yang OPAK, tampilkan semua rig kamera + satu contoh tiap visual spawn-nanti,
// panggil renderer.compile(), lalu render beberapa frame nyata; setelah hangat,
// semuanya dikembalikan persis seperti semula. Teks UI English (aturan permanen).

import { prelinkDone } from './prelink.js';
import { GEO, MAT, makeEnemyBulletMesh } from './state.js';
import { scene, viewCam, renderer, composer, postFxOn } from './renderer.js';
import { buildGrenadeMesh, buildRocketMesh } from '../entities/grenades.js';
import { buildMedkitMesh, buildLootMesh } from '../entities/drops.js';
import { buildAmmoMesh, AMMO_WEAPONS } from '../entities/ammoPickups.js';
import { buildBarrelMesh } from '../entities/barrels.js';
import { buildCrateMesh } from '../entities/crates.js';
import { buildRobotMesh, disposeRobot } from '../entities/robots.js';
import { borrowBloodSprite, borrowMuzzleFlash, borrowShellCasing } from '../entities/effects.js';
import { avatarGroup } from '../entities/playerAvatar.js';
import { primeParticles } from './particles.js';
import { buildHeliFlameSprite } from '../entities/helicopter.js';
import { buildEnemyPickupMesh } from '../entities/enemyPickup.js';
import {
    buildCombatGunshipMesh, buildCombatGunshipMissileMesh,
    buildCombatGunshipShellMesh,
} from '../entities/combatGunship.js';

let loadEl = null, barEl = null, textEl = null;

// Tunggu 1 frame + 1 paint: callback rAF berjalan SEBELUM browser melukis,
// jadi resolve lewat setTimeout(0) SETELAHNYA — menjamin overlay/bar benar-benar
// tergambar sebelum kerja sinkron berat berikutnya memblokir main thread.
function nextPaint() {
    return new Promise(res => requestAnimationFrame(() => setTimeout(res, 0)));
}

// Gambar baja untuk semua layar: ditahan di sini supaya sudah terurai saat layarnya
// pertama kali dibuka (tanpa ini plat bajanya muncul terlambat).
const MENU_ART = ['wall', 'plate', 'rust', 'bolt-a', 'bolt-b', 'flywheel', 'sign', 'panel', 'chain'];
const PLAY_ART = ['tile', 'wheel', 'ring', 'desk', 'blood', 'crack'];
const panelArt = new Map();
function fetchPanelArt(names) {
    if (typeof Image === 'undefined') return [];
    return names.map(n => {
        if (!panelArt.has(n)) {
            const im = new Image();
            im.src = `assets/images/hud/${n}.webp`;
            panelArt.set(n, { im, ready: im.decode ? im.decode().catch(() => {}) : null });
        }
        return panelArt.get(n).ready;
    });
}
// papan menu tidak boleh terlihat setengah jadi, tapi gambar yang gagal juga tak boleh menahan boot
export function menuArtReady(timeoutMs = 2500) {
    return Promise.race([Promise.all(fetchPanelArt(MENU_ART)), new Promise(res => setTimeout(res, timeoutMs))]);
}

export function showLoading() {
    fetchPanelArt([...MENU_ART, ...PLAY_ART]);
    loadEl = document.getElementById('loadingScreen');
    barEl = document.getElementById('loadingBarFill');
    textEl = document.getElementById('loadingText');
    if (loadEl) loadEl.style.display = 'flex';
}

// Perbarui bar (0..100) + label langkah BERIKUTNYA, lalu beri browser satu
// kesempatan melukis sebelum pemanggil lanjut ke kerja beratnya.
export async function loadingStep(pct, label) {
    if (barEl) barEl.style.width = pct + '%';
    if (textEl) textEl.textContent = label;
    await nextPaint();
}

export function hideLoading() {
    if (loadEl) loadEl.style.display = 'none';
}

// Pemanasan inti — dipanggil startGame setelah SELURUH init selesai (viewCam
// di scene, avatar terpasang, pool efek terisi, dunia terbangun):
// 1) grup warmup anak VIEWCAM berisi satu contoh tiap visual spawn-nanti
//    (tracer peluru, granat dunia, magazen, medkit, trio ledakan + cincin debu,
//    satu robot, sprite darah pinjaman) — pasti masuk frustum;
// 2) renderer.compile() = jaring pengaman: menyusuri SELURUH scene (termasuk
//    objek tersembunyi) dan menginisialisasi program tiap material;
// 3) beberapa frame render NYATA (jalur sama dgn animate) — unggah tekstur,
//    link program di draw pertama, panaskan render target bloom/FXAA composer.
//    (Avatar player + dunia ikut hangat; rig FPS tersembunyi permanen dan tak
//    pernah dirender, jadi tak perlu dipanaskan.)
export async function warmupAll() {
    await prelinkDone();
    // Grup warmup jadi ANAK viewCam (kamera render top-down) di z -60 —
    // pasti masuk frustum apa pun posisi/sudut dunianya. Avatar player &
    // dunia ikut hangat karena frame render nyata di bawah.
    const warm = new THREE.Group();
    const put = (obj, x) => { obj.position.set(x, 0, -60); warm.add(obj); return obj; };

    put(new THREE.Mesh(GEO.bullet, MAT.bullet), -12).scale.set(1, 1, 8.5);   // tracer player
    // Peluru robot ranged: pakai PABRIK bersama (2026-08-28) supaya inti biru DAN
    // material selubung pijar aditifnya sama-sama ikut terkompilasi di sini.
    put(makeEnemyBulletMesh(0, 1), -10);
    put(buildGrenadeMesh(0.7), -8);    // peluru Grenade Launcher Lv1-2 (mesh Mk2 bersama — hangatkan agar tembakan pertama tak nge-hitch)
    put(buildRocketMesh(0.7), -6);     // peluru ROKET launcher Lv3 (geo/mat bersama, Lambert/Basic)
    // Amunisi PER-SENJATA (2026-07-26): keempat jenis punya mesh sendiri — semua
    // dihangatkan supaya drop pertama tiap jenis tak nge-hitch.
    AMMO_WEAPONS.forEach((w, i) => put(buildAmmoMesh(w), -4 + i * 3));
    put(buildMedkitMesh(), 0);         // drop medkit (mat bersama)
    put(buildLootMesh(), 18);          // chip loot/uang amber (geo/mat bersama)
    put(buildBarrelMesh(), -18);       // barel peledak (geo/mat bersama)
    put(buildCrateMesh(), 22);         // peti persediaan yang bisa dihancurkan (geo/mat bersama)
    // Trio visual ledakan + cincin debu: material per-instance PERSIS seperti
    // explodeAt/spawnGroundPuff (toneMapped true & false = dua program berbeda).
    const boomMats = [
        new THREE.MeshBasicMaterial({ color: 0xff4500, transparent: true, opacity: 0.85 }),
        new THREE.MeshBasicMaterial({ color: 0xfff2c0, transparent: true, opacity: 0.95, toneMapped: false }),
        new THREE.MeshBasicMaterial({
            color: 0xffa040, transparent: true, opacity: 0.9, side: THREE.DoubleSide,
            blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false
        }),
        new THREE.MeshBasicMaterial({ color: 0x8a7a5a, transparent: true, opacity: 0.85, side: THREE.DoubleSide, depthWrite: false })
    ];
    put(new THREE.Mesh(GEO.explosion, boomMats[0]), 4);
    put(new THREE.Mesh(GEO.explosion, boomMats[1]), 7);
    put(new THREE.Mesh(GEO.ring, boomMats[2]), 10);
    put(new THREE.Mesh(GEO.ring, boomMats[3]), 13);
    // Satu robot KELAS PENEMBAK ('B': lengan meriam + visor/inti emisif):
    // program Lambert (termasuk jalur emissive) terkompilasi — kelas lain
    // hanya beda warna/geometri (program GPU sama).
    const zw = buildRobotMesh('B');
    zw.group.position.set(16, -10, -60);
    warm.add(zw.group);

    // Stage 8: kendaraan pengejar, gunship, missile dan cannon adalah visual
    // yang baru muncul jauh setelah loading. Paksa satu contoh tiap program
    // material berada di frustum agar kemunculan pertamanya tidak compile shader.
    const pickupWarm = buildEnemyPickupMesh(0.55);
    pickupWarm.group.visible = true; put(pickupWarm.group, 24);
    const gunshipWarm = buildCombatGunshipMesh(0.55);
    put(gunshipWarm.group, 28);
    const missileWarm = buildCombatGunshipMissileMesh(); missileWarm.visible = true;
    put(missileWarm, 32);
    const shellWarm = buildCombatGunshipShellMesh(); shellWarm.visible = true;
    put(shellWarm, 36);

    // Sprite darah pinjaman dari pool efek (program sprite + unggah teksturnya).
    const bspr = borrowBloodSprite();
    let bsprState = null;
    if (bspr) {
        bsprState = { visible: bspr.visible, opacity: bspr.material.opacity };
        warm.add(bspr);                    // reparent otomatis melepasnya dari scene
        bspr.position.set(-16, 4, -60);
        bspr.material.opacity = 0.5;
        bspr.visible = true;
    }

    // Kilat moncong robot pinjaman dari pool (2026-07-27): unggah TEKSTURNYA
    // sekarang, bukan pada tembakan robot A/B pertama.
    const mzf = borrowMuzzleFlash();
    let mzfState = null;
    if (mzf) {
        mzfState = { visible: mzf.visible, opacity: mzf.material.opacity, scale: mzf.scale.x };
        warm.add(mzf);
        mzf.position.set(-22, 4, -60);
        mzf.scale.setScalar(3);
        mzf.material.opacity = 0.5;
        mzf.visible = true;
    }

    // Selongsong peluru pinjaman dari pool (2026-07-28): program Lambert
    // TRANSPARAN-nya beda dari Lambert opak biasa — tanpa ini, tembakan PERTAMA
    // (yang melontarkan selongsong pertama) menanggung kompilasinya.
    const csg = borrowShellCasing();
    let csgState = null;
    if (csg) {
        csgState = { visible: csg.visible, opacity: csg.material.opacity };
        warm.add(csg);
        csg.position.set(-26, 4, -60);
        csg.material.opacity = 0.6;
        csg.visible = true;
    }

    // AVATAR player (2026-07-18): render NYATA di depan viewCam supaya SEMUA
    // tekstur/materialnya terunggah SEKARANG — menghilangkan stutter saat avatar
    // pertama TAMPIL turun dari heli di cutscene intro (di sana ia visible=false
    // sampai fase 'descend', jadi frame render biasa tak menghangatkannya).
    let avParent = null, avVisible = false;
    if (avatarGroup) {
        avParent = avatarGroup.parent; avVisible = avatarGroup.visible;
        warm.add(avatarGroup);             // reparent (anak viewCam) — pasti masuk frustum
        avatarGroup.position.set(30, -8, -58);
        avatarGroup.rotation.set(0, 0, 0);
        avatarGroup.visible = true;
    }
    // Lidah API bangkai heli (cutscene boss Stage 4): program SpriteMaterial sudah
    // hangat, tapi teksturnya baru — unggah sekarang agar tak nge-hitch saat heli meledak.
    const flame = buildHeliFlameSprite();
    flame.position.set(-24, 2, -58); flame.scale.set(9, 13, 1);
    warm.add(flame);

    viewCam.add(warm);

    primeParticles(viewCam.position.x, viewCam.position.y - 20, viewCam.position.z - 40);
    renderer.compile(scene, viewCam);
    await loadingStep(88, 'Warming up the renderer…');

    // Jalur render sama persis dgn animate() (RenderPass composer = viewCam).
    for (let i = 0; i < 3; i++) {
        if (composer && postFxOn) composer.render();
        else renderer.render(scene, viewCam);
        await loadingStep(90 + i * 3, 'Warming up the renderer…');
    }

    // ----- Bereskan: kembalikan semuanya persis seperti semula -----
    if (bspr) {
        bspr.visible = bsprState.visible;
        bspr.material.opacity = bsprState.opacity;
        scene.add(bspr);                   // kembali ke induk semula (scene root)
    }
    if (mzf) {
        mzf.visible = mzfState.visible;
        mzf.material.opacity = mzfState.opacity;
        mzf.scale.setScalar(mzfState.scale);
        mzf.rotation.set(-Math.PI / 2, 0, 0);   // pose rebah pool seperti semula
        scene.add(mzf);
    }
    if (csg) {
        csg.visible = csgState.visible;
        csg.material.opacity = csgState.opacity;
        csg.rotation.set(0, 0, 0);
        scene.add(csg);                    // kembali ke induk semula (scene root)
    }
    if (avatarGroup) {
        (avParent || scene).add(avatarGroup);   // kembali ke induk semula (biasanya scene)
        avatarGroup.visible = avVisible;         // pulihkan visibilitas (intro: false)
        avatarGroup.position.set(0, 0, 0);
    }
    flame.material.dispose();              // material per-instance (tekstur api DIBAGI — jangan)
    viewCam.remove(warm);
    disposeRobot({ mesh: zw.group });     // material robot per-instance
    for (const root of [pickupWarm.group, gunshipWarm.group, missileWarm, shellWarm]) {
        root.traverse(o => {
            if (o.geometry) o.geometry.dispose();
            if (o.material) {
                const mats = Array.isArray(o.material) ? o.material : [o.material];
                for (const m of mats) m.dispose();
            }
        });
    }
    boomMats.forEach(m => m.dispose());    // hanya material buatan warmup —
    // GEO/MAT bersama + resource granat/magazen/medkit JANGAN di-dispose.
    await loadingStep(100, 'Ready!');
}
