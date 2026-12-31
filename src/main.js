// Entry point: muat config -> menu pilih mode -> LAYAR LOADING (bangun engine
// + scene mode terpilih + pemanasan shader/tekstur di core/preload.js) -> loop
// render. Urutan init di dalam startGame tetap mengikuti init() lama — hanya
// dipenggal dgn await loadingStep() agar overlay & bar sempat dilukis browser.

import { loadConfig, CFG } from './core/config.js';
import { startAchievementSession, invalidateAchievementRun } from './core/achievements.js';
import { godMode } from './core/state.js';
import { setMode, configurePlayer, isPaused, isGameOver, highScore, cinematicActive } from './core/state.js';
import {
    initRenderer, initQualityUI, scene, camera, viewCam, renderer, composer, postFxOn,
    followViewCam, camFocusPos, governFrame, QUALITY, qualityTier
} from './core/renderer.js';
import {
    initGrain, bestScoreEl, showFatal,
    bootProgress, nextPaint, fontsReady, hideBootScreen
} from './core/dom.js';
import { setScene, activeScene } from './core/sceneManager.js';
import { updateGame } from './core/game.js';
import { updateEndScreen } from './core/endScreen.js';
import { globalTimeScale } from './core/timeScale.js';
import { updateUI, drawRadar, drawObjective } from './core/hud.js';
import { initInput, updateTopdownAim } from './core/input.js';
import { showStartPrompt } from './core/pauseMenu.js';
import { initPlayerAvatar, updatePlayerAvatar } from './entities/playerAvatar.js';
import {
    createBaseLights, updateShadowFollow, updateLightPool, activeStageLightsKey
} from './world/lighting.js';
import { tickMotes } from './core/particles.js';
import { setLook, tickLook, activeLook } from './world/looks.js';
import { setRigCull } from './utils/rigBatch.js';
import { setViewGround } from './core/viewlist.js';
import { syncLooks } from './core/looktable.js';
import { prelink, prelinkDone } from './core/prelink.js';
import { updateWorldDecor } from './world/decor.js';
import { createSky, createEmbers, updateEmbers } from './world/sky.js';
import { initEffects } from './entities/effects.js';
import { initGore } from './entities/gore.js';
import { initWeapons, updateWeaponVisuals } from './entities/weapons.js';
import { resetPlayerState } from './entities/player.js';
import { initMenu } from './scenes/menu.js';
import { survivalScene } from './scenes/survival/index.js';
import {
    survivalIntroScene, beginSurvivalIntro, warmupSurvivalIntro
} from './scenes/survival/cutscenes/monasIntro.js';
import { stage1Scene } from './scenes/campaign/stages/stage1/index.js';
import {
    introScene, beginIntro, warmupIntro,
    ensureIntroCampaignWorldsProgressive,
} from './scenes/campaign/cutscenes/intro.js';
import {
    prologueScene, beginPrologue, setPrologueLoadingReady, prologueDebug,
} from './scenes/campaign/cutscenes/prologue.js';
import { campaignJumpToStage } from './scenes/campaign/utility/transition.js';
import { menuArtReady, showLoading, loadingStep, hideLoading, warmupAll } from './core/preload.js';
import { preloadAllSFX } from './utils/sfx.js';
import { soundFrame } from './audio/places.js';
import { initUiSounds } from './audio/ui.js';
import { deathTimeScale } from './core/deathCine.js';
import { asciiFrame, asciiOverlay, setAsciiRenderer } from './ascii/cine.js';
import { soloClose } from './ascii/solo.js';
import { cutsceneFrameDue, nextCutsceneDeadline } from './core/cutsceneRate.js';

// Boot BERTAHAP di balik #bootScreen (2026-08-10, permintaan user): menu utama
// baru diperlihatkan setelah config dimuat, DOM menu dibangun, font UI siap,
// dan latar kotanya benar-benar sempat dilukis. Sebelumnya menu langsung
// tampil dgn lapis kota MASIH KOSONG — siluetnya baru muncul belakangan, dan
// itulah "delay" yang terasa. Bila #bootScreen tak ada (mis. harness), seluruh
// pemanggilan di bawah tak berefek dan urutannya tetap sama.
export async function boot() {
    bootProgress(0.12, 'Loading configuration');
    const steel = menuArtReady();
    try {
        await loadConfig();
    } catch (e) {
        // ES module + fetch config butuh HTTP server — file:// pasti gagal.
        showFatal('<b>Failed to load the game configuration.</b><br>' +
            'Run the game from a local HTTP server, e.g.:<br>' +
            '<code>python -m http.server 8000</code> &rarr; open ' +
            '<code>http://localhost:8000</code><br><br>' +
            '<small>' + (e && e.message ? e.message : e) + '</small>');
        throw e;   // layar boot sengaja DIBIARKAN: #fatalMsg (z-99) di atasnya
    }
    bootProgress(0.4, 'Building menu');
    initUiSounds();
    initMenu(startGame);           // termasuk paintMenuArt: siluet kota disuntikkan
    bootProgress(0.65, 'Loading fonts');
    await fontsReady();
    await steel;
    bootProgress(0.85, 'Rendering background');
    await nextPaint();             // beri browser satu frame utk melukis kota + blur
    bootProgress(1, 'Ready');
    preloadAllSFX();               // sintesis semua bunyi di worker selagi player di menu
    await hideBootScreen();
}

// opts.stage (campaign): titik-mulai stage (1..12) — dipakai untuk MELANJUTKAN
// game tersimpan (checkpoint). Default 1 = mulai dari awal.
let animationStarted = false;
function startAnimationLoop() {
    if (animationStarted) return;
    animationStarted = true;
    animate();
}

function updatePrologueForElapsed(dt) {
    let left = Math.min(Math.max(0, dt), 2);
    let guard = 0;
    while (left > 0 && guard++ < 120) {
        const state = prologueDebug();
        if (!state.active || state.waitingForLoad) return;
        const step = Math.min(left, 1 / 30);
        prologueScene.updateMode(step);
        left -= step;
    }
}

function startPrologueLoadingTicker() {
    let on = true;
    let last = globalThis.performance && typeof globalThis.performance.now === 'function'
        ? globalThis.performance.now() : Date.now();
    const tick = (now) => {
        if (!on) return;
        const t = Number.isFinite(now) ? now
            : (globalThis.performance && typeof globalThis.performance.now === 'function'
                ? globalThis.performance.now() : Date.now());
        const dt = Math.max(0, (t - last) / 1000);
        last = t;
        updatePrologueForElapsed(dt);
        requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
    return () => { on = false; };
}

// lampu titik yang sudah ada di adegan (kolam + ledakan); kilat moncong menyusul
const sceneLampCount = () => scene.children.reduce((n, o) => n + (o.isPointLight ? 1 : 0), 0);

export async function startGame(mode, opts = {}) {
    let stopPrologueTicker = null;
    try {
        setMode(mode);
        configurePlayer();
        if (mode !== 'campaign' || !(opts.stage > 1)) {
            startAchievementSession(mode);
            if (godMode) invalidateAchievementRun();
        }

        const playIntro = mode === 'campaign' && !(opts.stage > 1);
        const playSurvIntro = mode !== 'campaign';
        const showPrologue = playIntro && !!(
            CFG.campaign && CFG.campaign.prologue && CFG.campaign.prologue.enabled
        );
        if (playIntro && !showPrologue) {
            console.warn('[prologue] dilewati — CFG.campaign.prologue =', CFG.campaign && CFG.campaign.prologue);
        }

        showLoading();
        if (showPrologue === true) {
            setScene(prologueScene);
            beginPrologue(null, { showImmediately: true, loadingReady: false });
            stopPrologueTicker = startPrologueLoadingTicker();
        }
        await loadingStep(5, 'Starting the engine…');

        if (!showPrologue) soloClose();
        initRenderer();            // scene + fog + kamera + renderer + composer
        setAsciiRenderer(renderer);
        createBaseLights(scene);   // ambient/hemi/dir(bayangan)/rim — dipakai semua scene
        initQualityUI();           // baris tombol kualitas (butuh dirLight sudah ada)
        initEffects(scene);        // pool lampu ledakan + pool sprite darah
        prelink(renderer, viewCam, sceneLampCount() + 1, renderer.shadowMap.enabled && QUALITY[qualityTier].shadow > 0);
        initGore(scene);           // pool gib + genangan darah (mayat pakai mesh robot)
        createSky(scene);          // kubah langit + bulan (ikut player)
        await loadingStep(30, 'Building the world…');

        if (showPrologue) {
            initPlayerAvatar(scene);   // avatar top-down player (SEBELUM initWeapons)
            createEmbers(scene);       // partikel bara/abu ambien
            initWeapons();             // logika senjata + rig FPS tersembunyi + muzzle avatar
            initInput();               // pointer lock, kursor bidik, keyboard, jaring pengaman
            resetPlayerState();        // stamina/eyeH awal dari CFG
            initGrain();               // film grain overlay
            followViewCam();           // matrix kamera top-down valid utk raycast bidik frame pertama
            await loadingStep(45, 'Building the intro…');
            introScene.enter({ deferCampaignWorlds: true }); // rooftop intro dulu; campaign world dibangun bertahap di bawah
            let campaignLoadPct = 45;
            const campaignLoadStep = async (label = 'Building campaign areas') => {
                campaignLoadPct = Math.min(82, campaignLoadPct + 2);
                await loadingStep(campaignLoadPct, `${label}…`);
            };
            await ensureIntroCampaignWorldsProgressive(campaignLoadStep);
            await loadingStep(83, 'Loading sounds…');

            preloadAllSFX();           // sintesis SFX di worker (sudah mulai sejak menu) + fetch musik
            beginIntro();              // siapkan cutscene heli di balik prolog/loading
            await loadingStep(85, 'Preparing the briefing…');

            await loadingStep(88, 'Warming up the renderer…');
            await warmupAll();
            warmupIntro();
            await loadingStep(100, 'Ready!');

            setPrologueLoadingReady(true);
            hideLoading();
            bestScoreEl.innerText = `Best: ${highScore}`;
            updateUI();
            if (stopPrologueTicker) { stopPrologueTicker(); stopPrologueTicker = null; }
            startAnimationLoop();
            return;
        }

        // Scene mode terpilih membangun dunianya + menempatkan entitas + posisi awal.
        // stage1.enter membangun SEMUA dunia campaign (1-13, guard `built`;
        // 2026-07-16 — dulu stage 3/4 lazy sehingga loading transisinya lebih
        // lama), jadi lanjut ke stage >1 aman: setScene(stage1) dulu (bangun
        // semua dunia), lalu campaignJumpToStage lompat ke checkpoint (buang
        // robot stage 1, tempatkan robot stage tujuan). warmup di bawah
        // memanaskan shader SEMUA stage sekaligus.
        //
        // INTRO CUTSCENE (2026-07-17): start campaign BARU (bukan "Continue"
        // stage>1) diawali cutscene penurunan heli di atap (introScene) SEBELUM
        // Stage 1. introScene.enter() juga membangun SEMUA dunia campaign (via
        // ensureCampaignWorlds) sehingga warmup tetap meng-compile shadernya &
        // transisi ke Stage 1 di akhir cutscene instan; beginIntro() (di bawah,
        // setelah avatar/senjata ter-init) menyalakan mesin sinematiknya.
        //
        // CUTSCENE PEMBUKA SURVIVAL (2026-07-27, permintaan user — menggantikan
        // slideshow DOM 4 slide yang lama): mode Survival pun kini diawali adegan
        // sinematik 3D (`survivalIntroScene`, survival/cutscenes/monasIntro.js) di
        // dalam TAMAN MONAS yang sebenarnya. Pola persis intro campaign:
        // setScene di sini (dunia + panggung robot dibangun di balik layar
        // loading), beginSurvivalIntro() di bawah setelah avatar/senjata ter-init,
        // warmupSurvivalIntro() setelah warmupAll; cutscene sendiri yang menyerahkan
        // ke `survivalScene` (Wave 1) di akhir. Survival tak punya "Continue",
        // jadi selalu diputar; restart setelah mati TIDAK memutarnya lagi
        // (resetGame memakai activeScene = survivalScene).
        await prelinkDone();
        initPlayerAvatar(scene);   // avatar top-down player: SEBELUM scene (Stage 10 menyembunyikannya
                                   // di enter) dan SEBELUM initWeapons (muzzle flash di ujung senapannya)
        if (mode !== 'campaign') setScene(survivalIntroScene);
        else if (playIntro) setScene(introScene);
        else {
            // Bootstrap builds the worlds before attaching the saved attempt.
            setScene(stage1Scene);
            startAchievementSession(mode, opts.stage);
            if (godMode) invalidateAchievementRun();
            campaignJumpToStage(opts.stage);
        }
        await loadingStep(60, 'Preparing weapons…');

        createEmbers(scene);       // partikel bara/abu ambien (kedua mode)
        initWeapons();             // logika senjata + rig FPS tersembunyi + muzzle avatar
        initInput();               // pointer lock, kursor bidik, keyboard, jaring pengaman
        resetPlayerState();        // stamina/eyeH awal dari CFG
        initGrain();               // film grain overlay
        followViewCam();           // matrix kamera top-down valid utk raycast bidik frame pertama
        await loadingStep(75, 'Loading sounds…');

        preloadAllSFX();           // sintesis SFX di worker (sudah mulai sejak menu) + fetch musik
        // INTRO CUTSCENE: nyalakan mesin sinematiknya SETELAH avatar/senjata
        // ter-init (beginIntro menyembunyikan avatar & spawn heli) tapi SEBELUM
        // warmupAll — supaya heli/tali ikut ter-compile shadernya (tanpa hitch).
        if (playIntro) beginIntro();
        if (playSurvIntro) beginSurvivalIntro();   // idem utk cutscene pembuka Survival
        await loadingStep(85, 'Warming up the renderer…');
        await warmupAll();         // kompilasi shader + unggah tekstur (lihat preload.js)
        // INTRO: render KOTA latar dari semua sudut kamera cutscene MASIH di balik
        // layar loading → semua buffer/tekstur kota terunggah → cutscene tanpa lag.
        if (playIntro) { warmupIntro(); await loadingStep(98, 'Preparing the city…'); }
        if (playSurvIntro) { warmupSurvivalIntro(); await loadingStep(98, 'Preparing the park…'); }

        hideLoading();
        bestScoreEl.innerText = `Best: ${highScore}`;
        updateUI();
        if (!playIntro && !playSurvIntro) showStartPrompt();

        startAnimationLoop();
    } catch (e) {
        // startGame kini async: tanpa catch, error init cuma jadi unhandled
        // rejection sunyi — tampilkan layar fatal seperti kegagalan config.
        if (stopPrologueTicker) { stopPrologueTicker(); stopPrologueTicker = null; }
        hideLoading();
        showFatal('<b>Failed to start the game.</b><br><small>' +
            (e && e.message ? e.message : e) + '</small>');
        throw e;
    }
}

// Tampilan lokasi aktif + kolam lampu terdekat (dipanggil juga oleh pemanasan).
export function updateLook(T = 0) {
    setLook(activeStageLightsKey(), composer && composer.look ? composer : null);
    const f = camFocusPos();
    tickLook(T, f.x, f.z, camera.position);
    updateLightPool(f.x, f.z, composer && composer.lights);
    setRigCull(f.x, f.z, activeLook().reach);
    setViewGround(camera.position.y - 14);
    syncLooks();
    tickMotes(T, f.x, f.y - 11, f.z, activeLook().air);
}

// ----------- Frame Loop ----------- //
const clock = new THREE.Clock();
let radarTick = 0;
let cutsceneNextFrameAt = NaN;
let wasCinematic = false;

function animate(now) {
    requestAnimationFrame(animate);
    const frameNow = Number.isFinite(now)
        ? now
        : (globalThis.performance && typeof globalThis.performance.now === 'function'
            ? globalThis.performance.now() : Date.now());

    // Cutscene tick + render = maksimal 24 FPS. Gameplay biasa tetap mengikuti
    // requestAnimationFrame tanpa limiter. Deadline berjalan menghasilkan
    // distribusi 24 FPS yang stabil pada monitor 60 Hz.
    if (cinematicActive !== wasCinematic) {
        wasCinematic = cinematicActive;
        if (cinematicActive) cutsceneNextFrameAt = NaN;
    }
    if (cinematicActive) {
        if (!cutsceneFrameDue(frameNow, cutsceneNextFrameAt)) return;
        cutsceneNextFrameAt = nextCutsceneDeadline(frameNow, cutsceneNextFrameAt);
    }

    const rawDt = clock.getDelta();
    governFrame(rawDt, cinematicActive || document.hidden || !!(activeScene && activeScene.skipRender));
    const dtReal = Math.min(rawDt, 0.05);   // clamp anti-spike (tab switch)
    // SATU-SATUNYA skala waktu global (core/timeScale.js): slow-motion kematian
    // × HIT-STOP melee. 1 = normal, jadi frame biasa identik dengan sebelumnya.
    // Dunia + tubuh player memakai dt terskala; sutradara sinematik & hitung
    // mundur GAME OVER pakai dtReal.
    const dt = dtReal * globalTimeScale();
    const step = dt * 60;                          // normalisasi ke baseline 60fps
    const T = clock.elapsedTime;

    // Bidik top-down: kursor -> aimPoint + yaw pivot (pakai matrix viewCam
    // frame lalu — lag 1 frame tak terasa; harus SEBELUM updateGame supaya
    // tembakan/lemparan frame ini memakai arah kursor terkini).
    updateTopdownAim();

    updateGame(dt, step, T, dtReal);
    updateEndScreen(dtReal);

    // Kamera top-down & avatar mengikuti posisi pivot TERBARU (pasca-gerak).
    // Jalan juga saat pause (pose beku konsisten, kontrak lama updateDecor).
    // dt utk recenter halus saat player berhenti (followViewCam).
    followViewCam(dt);
    updatePlayerAvatar(dt);
    soundFrame(dtReal, deathTimeScale());

    // Dekoratif: jalan juga saat pause (kontrak lama updateDecor)
    updateShadowFollow(camera);
    updateLook(T);
    updateWorldDecor(dt, T, camera);
    updateWeaponVisuals(dt);

    if (!isPaused && !isGameOver) {
        updateEmbers(dt, T, camera);
        if (radarTick++ & 1) { drawRadar(); drawObjective(); }
    }

    // Scene yang menutup seluruh layar dgn overlay DOM opak (prolog teks) memasang
    // hook `skipRender` — render 3D dilewati: menggambar kota ber-bloom di balik
    // hitam pekat hanya membebani GPU (2026-07-31, keluhan "kok terasa berat").
    if (activeScene && activeScene.skipRender) return;
    if (asciiFrame(dtReal)) return;                // cutscene ascii menutup layar penuh
    if (composer && postFxOn) composer.render();   // bloom + gamma + FXAA (RenderPass = viewCam)
    else renderer.render(scene, viewCam);          // tier rendah / CDN post-fx gagal
    asciiOverlay();
}

// Auto-boot di browser; harness test meng-import modul ini tanpa boot.
if (!globalThis.__GIBS_TEST__) boot();
