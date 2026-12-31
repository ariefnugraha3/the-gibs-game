// Stage 9 Chapter 3 — apron/runway, fuel pump, aircraft and takeoff.

import { CFG } from '../../../../core/config.js';
import { player, keys, setCinematicActive } from '../../../../core/state.js';
import { camera, setCineFocus } from '../../../../core/renderer.js';
import {
    showStageMsg, setCineBars, showCutsceneSkip,
} from '../../../../core/dom.js';
import { releaseInputs } from '../../../../core/input.js';
import { clearMoveTarget } from '../../../../entities/player.js';
import { avatarGroup } from '../../../../entities/playerAvatar.js';
import { resolveCrateBlock } from '../../../../entities/crates.js';
import { resolveBarrelBlock } from '../../../../entities/barrels.js';
import { slideWalk } from '../../../../utils/collision.js';
import { hum, playSFX, sfxClamp, sfxGenStart, sfxTurbineStart, engPump, engFanIdle, engFanThrust } from '../../../../utils/sfx.js';
import { setActiveCampaignWorldRoots } from '../../utility/campaignWorldRegistry.js';
import { setActiveStageLights } from '../../../../world/lighting.js';
import { enterCityEnv } from '../../utility/cityscape.js';
import { campaignRobotAI, campaignClampRobot } from '../../utility/common.js';
import {
    S9_RUNWAY_KEY, S9_RUNWAY_START, S9_RUNWAY_CHECKPOINT,
    S9_PUMP, S9_PUMP_STAND, S9_AIRCRAFT, S9_BOUNDS, S9_EXTERIOR_ENV, S9_TAKEOFF,
    stage9RunwayWalkable, stage9Resolve, stage9SegHitsWall, stage9NavGrid,
    stage9BlockedAt, stage9Transport, stage9SetFuelPumpOn, stage9SetMarkers,
    stage9UpdateWorld, setStage9WorldChapter, stage9AtBoardArea,
} from './world.js';
import {
    phase, complete, cine, stageElapsed, fuelT, fuelPumpOn, takeoffT,
    setStage9Phase, setStage9Cine, setStage9FuelPumpOn, setStage9TakeoffTime,
    addStage9Fuel, setStage9Fuel, cleanupStage9Cine, queueStage9Dialogue,
    spawnStage9Encounter, stage9EncounterCount, finishStage9,
} from './runtime.js';
import {
    beginStage9FuelDefense, endStage9FuelDefense, updateStage9FuelDefense,
    stage9SaboteurAI, stage9StructureClaw, stage9StructureShot,
    stage9FuelDefenseShotBlocked, stage9SaboteurCount,
    stage9StructureFraction, stage9StructureDown,
} from './fuelDefense.js';

// Diskalakan bersama transport (2026-08-27): pesawat 25 m dengan offset lama
// akan memenuhi layar dan memanjat melewati kamera.
const cineCam = new THREE.Vector3(-205, 185, 215);

function near(p, r) {
    return Math.hypot(camera.position.x - p.x, camera.position.z - p.z) <= r;
}

function startFuelPump() {
    // Kedekatan diuji terhadap TITIK BERDIRI di depan pompa, bukan bodi
    // pompanya: bodi itu solid, jadi jarak ke pusatnya tak pernah menjadi nol
    // dan "berdiri di kotak kuning" harus benar-benar berarti sesuatu.
    if (phase !== 'fuelPump' || fuelPumpOn
        || !near(S9_PUMP_STAND, CFG.campaign.stage9.fuel.interactionRange)) return;
    setStage9FuelPumpOn(true);
    setStage9Phase('fueling'); playSFX(sfxGenStart, 0.7, S9_PUMP);
    stage9SetFuelPumpOn(true);
    stage9SetMarkers([]);
    beginStage9FuelDefense();
    queueStage9Dialogue('pumpStarted');
    queueStage9Dialogue('pumpDefense');
    showStageMsg('FUEL PUMP ACTIVE — DEFEND THE PUMP AND THE AIRCRAFT', 4600);
}

function finishFueling() {
    if (phase !== 'fueling' || fuelT < CFG.campaign.stage9.fuel.durationSec) return;
    setStage9Phase('board');
    endStage9FuelDefense();
    stage9SetMarkers(['board']);
    queueStage9Dialogue('fuelFull');
    showStageMsg('AIRCRAFT FUEL FULL — REACH THE TRANSPORT', 4600);
}

function finishTakeoff(skipped = false) {
    if (complete) return;
    if (skipped) {
        setStage9TakeoffTime(CFG.campaign.stage9.takeoffSec);
        stage9UpdateWorld(0, stageElapsed, 1, fuelPumpOn, 1);
    }
    if (avatarGroup) avatarGroup.visible = true;
    finishStage9();
}

function startTakeoff() {
    // Sampai di pesawat = berdiri di mana pun pada JEJAK BADANNYA, bukan pada
    // satu kotak kecil di belakang ramp: badan pesawat 143 unit panjang, jadi
    // sebuah lingkaran 18 unit di ekor membuat separuh pesawat terasa tak dapat
    // dinaiki. Sayap sengaja TIDAK ikut — bentangnya 138 unit dan memakainya
    // berarti player naik dari 60 unit di samping pesawat.
    if (phase !== 'board' || cine
        || !stage9AtBoardArea(camera.position.x, camera.position.z, player.radius)) return;
    setStage9Phase('takeoff');
    setStage9TakeoffTime(0);
    stage9SetMarkers([]);
    releaseInputs(); clearMoveTarget();
    keys.w = keys.a = keys.s = keys.d = false;
    setCinematicActive(true); setCineBars(true);
    setStage9Cine({ kind: 'takeoff', t: 0, shot: -1 });
    if (avatarGroup) avatarGroup.visible = false;
    queueStage9Dialogue('departure'); playSFX(sfxClamp, 0.7); playSFX(sfxTurbineStart, 0.7);
    setCineFocus(stage9Transport().position.x, stage9Transport().position.z, true);
    showCutsceneSkip(() => finishTakeoff(true));
}

function updateTakeoff(dt) {
    const next = Math.min(CFG.campaign.stage9.takeoffSec, takeoffT + dt);
    setStage9TakeoffTime(next);
    const progress = next / CFG.campaign.stage9.takeoffSec;
    stage9UpdateWorld(dt, stageElapsed, 1, fuelPumpOn, progress);
    const aircraft = stage9Transport();
    // Kamera MENGIKUTI larinya, lalu DITAHAN di titik angkat: sesudah roda
    // lepas, pesawat memanjat menjauh keluar bingkai — jauh lebih terbaca
    // daripada mengejar benda yang toh mengecil, dan itu menjaga lantai tetap
    // ada di bawah bingkai sampai shot terakhir.
    const thrust = Math.min(1, progress * 3.2);
    hum('fans', engFanIdle, aircraft.position, 0.6 * (1 - thrust * 0.7), 0.9 + thrust * 0.4);
    hum('thrust', engFanThrust, aircraft.position, 0.8 * thrust, 0.7 + 0.35 * thrust);
    const heldX = S9_TAKEOFF.yaw > Math.PI * 0.5
        ? Math.max(aircraft.position.x, S9_TAKEOFF.rotateX)
        : Math.min(aircraft.position.x, S9_TAKEOFF.rotateX);
    setCineFocus(heldX, aircraft.position.z);
    if (next >= CFG.campaign.stage9.takeoffSec) finishTakeoff(false);
}

function updateFueling(dt) {
    // Laju isian ditentukan gelombang sabotase: 1 = mengalir, negatif = satu
    // struktur tumbang sehingga tangki justru menyusut.
    const rate = updateStage9FuelDefense(dt);
    if (rate >= 0) addStage9Fuel(dt * rate);
    else setStage9Fuel(fuelT + dt * rate);
    finishFueling();
}

function updateObjective(dt) {
    if (phase === 'runwayApron'
        && spawnGateReady('runwayApron', S9_RUNWAY_CHECKPOINT)) {
        setStage9Phase('runwayAircraft');
        stage9SetMarkers(['pump']);
        spawnStage9Encounter('runwayAircraft',
            CFG.campaign.stage9.encounters.runwayAircraft, true);
        showStageMsg('SERVICE YARD CLEAR — CROSS THE TAXIWAY', 4600);
    } else if (phase === 'runwayAircraft'
        && stage9EncounterCount('runwayAircraft') === 0) {
        setStage9Phase('fuelPump');
        showStageMsg('AIRCRAFT STAND CLEAR — ACTIVATE THE FUEL PUMP', 4400);
    } else if (phase === 'fuelPump') startFuelPump();
    else if (phase === 'fueling') updateFueling(dt);
    else if (phase === 'board') startTakeoff();
}

function spawnGateReady(name, point) {
    return stage9EncounterCount(name) === 0
        && near(point, CFG.campaign.stage9.interactionRange * 2);
}

const robotCtx = () => ({
    walkable: stage9RunwayWalkable, resolve: stage9Resolve,
    nav: stage9NavGrid('runway'),
    los: (x0, z0, x1, z1) => !stage9SegHitsWall(x0, z0, x1, z1, 8),
});

const pct = (v) => Math.round(v * 100);

export const runwayScene = {
    id: 'campaign-9-runway',
    chapter: 3,
    enter() {
        setStage9WorldChapter('runway');
        setActiveCampaignWorldRoots(S9_RUNWAY_KEY);
        setActiveStageLights(S9_RUNWAY_KEY);
        enterCityEnv(S9_EXTERIOR_ENV);
        camera.position.set(S9_RUNWAY_START.x, CFG.player.eyeHeight, S9_RUNWAY_START.z);
        player.vy = 0; player.onGround = true;
        stage9SetMarkers(['runwayCheckpoint']);
        spawnStage9Encounter('runwayApron',
            CFG.campaign.stage9.encounters.runwayApron, true);
        queueStage9Dialogue('runwayEntry');
        showStageMsg('CHAPTER 3 — CLEAR THE APRON SERVICE YARD', 4800);
    },
    exit() {
        if (cine?.kind === 'takeoff') cleanupStage9Cine(0);
        if (avatarGroup) avatarGroup.visible = true;
        endStage9FuelDefense();
        stage9SetMarkers([]);
    },
    updateMode(dt) {
        if (cine?.kind === 'takeoff') updateTakeoff(dt);
        else {
            stage9UpdateWorld(dt, stageElapsed,
                CFG.campaign.stage9.fuel.durationSec > 0
                    ? fuelT / CFG.campaign.stage9.fuel.durationSec : 1,
                fuelPumpOn, complete ? 1 : 0);
            if (phase === 'fueling') hum('pump', engPump, S9_PUMP, 0.6);
            if (phase === 'fueling' || phase === 'board') hum('fans', engFanIdle, S9_AIRCRAFT, 0.45, 0.8);
            if (!complete) updateObjective(dt);
        }
    },
    playerCollide(pos, oldX, oldZ, feetY) {
        slideWalk(stage9RunwayWalkable, pos, oldX, oldZ, player.radius);
        stage9Resolve(pos, player.radius, feetY);
        resolveCrateBlock(pos, player.radius);
        resolveBarrelBlock(pos, player.radius);
        slideWalk(stage9RunwayWalkable, pos, oldX, oldZ, player.radius);
        if (player.onGround) { pos.y = CFG.player.eyeHeight; player.vy = 0; }
    },
    groundHeight: () => 0,
    get camOffset() { return cine ? cineCam : null; },
    bulletBlocked(b) {
        // Peluru penyabot yang DITUJUKAN ke pompa/pesawat berhenti di badan
        // sasarannya; peluru lain (termasuk seluruh tembakan player) tetap
        // hanya diuji terhadap dinding seperti sebelumnya.
        if (stage9FuelDefenseShotBlocked(b)) return true;
        return stage9SegHitsWall(b.px, b.pz, b.mesh.position.x,
            b.mesh.position.z, b.mesh.position.y);
    },
    blastBlocked: stage9SegHitsWall,
    robotStructureClaw: stage9StructureClaw,
    enemyBulletHitStructure: stage9StructureShot,
    grenadeCollide(g, oldX, oldZ) {
        if (!stage9RunwayWalkable(g.mesh.position.x, g.mesh.position.z, 2)) {
            g.mesh.position.x = oldX; g.mesh.position.z = oldZ;
            g.vx *= -0.4; g.vz *= -0.4;
        }
        stage9Resolve(g.mesh.position, 2, 0);
    },
    robotAI(robot, dt, step) {
        if (robot.stage !== 9) return { skip: true };
        if (phase === 'takeoff' || phase === 'complete') {
            robot.state = 'idle'; robot.moving = false; robot.aiming = false; return {};
        }
        const ctx = robotCtx();
        const sabotage = stage9SaboteurAI(robot, dt, step, ctx);
        return sabotage || campaignRobotAI(robot, dt, step, ctx);
    },
    clampRobot(robot, oldX, oldZ) {
        campaignClampRobot(robot, oldX, oldZ,
            { walkable: stage9RunwayWalkable, resolve: stage9Resolve });
    },
    clampDropPos(x, z) {
        if (stage9RunwayWalkable(x, z, 2) && !stage9BlockedAt(x, z, 2)) return [x, z, 0];
        const nx = Math.max(S9_BOUNDS.x0 + 20, Math.min(S9_BOUNDS.x1 - 20, x));
        const nz = Math.max(-285, Math.min(300, z));
        return [nx, nz, 0];
    },
    hudStatus() {
        if (phase === 'runwayApron')
            return 'Cross the service yard';
        if (phase === 'runwayAircraft')
            return 'Secure the aircraft stand';
        if (phase === 'fuelPump') return 'Find the fuel pump marker and start fueling';
        if (phase === 'fueling') {
            return stage9StructureDown('pump') || stage9StructureDown('aircraft')
                ? 'Restore the fuel line and protect the aircraft'
                : 'Protect the pump and aircraft while fueling';
        }
        if (phase === 'board') return 'Reach the transport';
        if (phase === 'takeoff') return 'Hold through departure';
        return 'Escape the airport';
    },
    radarLandmarks(plot) {
        const p = phase === 'runwayApron' ? S9_RUNWAY_CHECKPOINT
            : phase === 'board' ? S9_AIRCRAFT
                : phase === 'fueling' ? S9_PUMP : S9_PUMP_STAND;
        if (!complete) plot(p.x - camera.position.x, p.z - camera.position.z,
            '#ffb03b', 5, true);
    },
};
