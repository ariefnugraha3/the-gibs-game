// Stage 11 — the shared DOUBLE-CABIN WEAPON PICKUP.
//
// Both chapters field the same enemy: Chapter 1's forest checkpoints and
// Chapter 2's city blockades. They are therefore ONE module holding two named
// GROUPS, never two copies of 700 lines — the same rule the shared spawn machine
// and vehicle-wreck systems follow. A group owns its own rigs and its own root;
// the projectile pools are shared because only one chapter is ever live, and
// both groups read ONE weapon spec (`campaign.stage11.forestVehicles`), so a
// retune can never make the two chapters' pickups behave differently.
//
// Vehicle bodies, weapon rigs, MG bolts and homing missiles are all prebuilt.
// The mounted gunner remains a real campaign robot, so normal player weapons,
// kill accounting and drops keep using the shared robot pipeline.

import { CFG, CAMP_M } from '../../../../core/config.js';
import { scene, camera, addCamShake } from '../../../../core/renderer.js';
import {
    robots, bullets, enemyBullets, player, stats,
    makeEnemyBulletMesh,
} from '../../../../core/state.js';
import { crosshair } from '../../../../core/dom.js';
import { updateUI } from '../../../../core/hud.js';
import { spawnCampaignRobot } from '../../utility/common.js';
import { buildCombatGunshipMissileMesh } from '../../../../entities/combatGunship.js';
import {
    buildStage7RoadVehicle, STAGE7_ROAD_VEHICLE_SPECS,
} from '../stage7/roadVehicles.js';
import { queueBoom, killRobot } from '../../../../entities/robots.js';
import { explodeAt } from '../../../../entities/effects.js';
import { spawnDrop } from '../../../../entities/drops.js';
import { segPointDist2, clamp } from '../../../../utils/math.js';
import {
    playSFX, hum, startBattleMusic, engPickup,
    sfxTurretShot, sfxMissile, sfxRocketExplode, sfxVehicleExplode, sfxAirPop,
} from '../../../../utils/sfx.js';
import { PAL, EMISSIVE_MAX } from '../../../../world/palette.js';
import { batchRig } from '../../../../utils/rigBatch.js';
import { rigMats } from '../../../../utils/carKit.js';
import { Weld, mount } from '../../../../utils/vehicleKit.js';

export const STAGE11_DOUBLE_CABIN_METERS = STAGE7_ROAD_VEHICLE_SPECS.pickup;
// The two named groups. A group is only a namespace over the shared rig list,
// so both chapters keep one weapon spec, one wreck rig and one projectile pool.
export const STAGE11_FOREST_VEHICLE_GROUP = 'forest';
export const STAGE11_CITY_VEHICLE_GROUP = 'city';
const RIDER_ANCHOR = Object.freeze({ x: -1.72, y: 1.48, z: 0 });

let poolsBuilt = false;
const groups = new Map();          // group -> { root, counters }
const rigs = [], mgPool = [], missiles = [];
const mountPos = new THREE.Vector3(), muzzlePos = new THREE.Vector3();

function groupState(group) {
    let g = groups.get(group);
    if (!g) {
        g = { root: null, shotsFired: 0, missilesFired: 0,
            completedBursts: 0, vehiclesCleared: 0, vehicleHits: 0 };
        groups.set(group, g);
    }
    return g;
}
const groupRigs = group => rigs.filter(r => r.group === group);

function cfg() { return CFG.campaign.stage11.forestVehicles; }
function mk(parent, geo, material, x, y, z, rx = 0, ry = 0, rz = 0) {
    const m = new THREE.Mesh(geo, material);
    m.position.set(x, y, z); m.rotation.set(rx, ry, rz);
    m.castShadow = false; m.receiveShadow = false; parent.add(m); return m;
}

// One complete cinematic wreck rig is built for every hostile pickup during
// loading. Runtime only changes transforms, visibility and opacity—no mesh,
// material or light is created on the kill frame.
function buildVehicleWreckFx(parent, index) {
    const W = cfg().wreck;
    const group = new THREE.Group();
    group.name = `stage11-vehicle-wreck-fx-${index + 1}`;
    group.visible = false; parent.add(group);
    const blastOffsets = [
        { x: 0, y: 8, z: 0 },
        { x: -10, y: 10, z: 5 },
        { x: 8, y: 6, z: -6 },
    ];
    const blasts = [];
    for (let i = 0; i < W.blastCount; i++) {
        const holder = new THREE.Group(); group.add(holder); holder.visible = false;
        const o = blastOffsets[i % blastOffsets.length]; holder.position.set(o.x, o.y, o.z);
        const coreMat = new THREE.MeshBasicMaterial({
            color: i === 2 ? 0xffe1a3 : 0xff7a24, transparent: true,
            opacity: 0, depthWrite: false, toneMapped: false,
        });
        const ringMat = new THREE.MeshBasicMaterial({
            color: PAL.amber, transparent: true, opacity: 0,
            side: THREE.DoubleSide, blending: THREE.AdditiveBlending,
            depthWrite: false, toneMapped: false,
        });
        const core = mk(holder, new THREE.SphereGeometry(1, 9, 7), coreMat, 0, 0, 0);
        const ring = mk(holder, new THREE.RingGeometry(.45, 1, 22), ringMat,
            0, -o.y + .7, 0, -Math.PI / 2);
        blasts.push({ holder, core, ring, coreMat, ringMat });
    }
    const fires = [];
    for (let i = 0; i < W.fireCount; i++) {
        const material = new THREE.MeshBasicMaterial({
            color: i % 2 ? 0xffa52b : 0xff5a1f, transparent: true,
            opacity: 0, depthWrite: false, toneMapped: false,
        });
        const mesh = mk(group, new THREE.SphereGeometry(1, 8, 6), material,
            (i - 1) * 7, 4 + (i % 2) * 2, (i % 2 ? 1 : -1) * 3.5);
        mesh.visible = false; fires.push({ mesh, material, phase: i * 1.7 });
    }
    const smoke = [];
    for (let i = 0; i < W.smokeCount; i++) {
        const material = new THREE.MeshLambertMaterial({
            color: i % 2 ? 0x353230 : 0x262524, transparent: true,
            opacity: 0, depthWrite: false,
        });
        const mesh = mk(group, new THREE.SphereGeometry(1, 7, 5), material,
            ((i % 3) - 1) * 5, 6, (i % 2 ? 1 : -1) * 3);
        mesh.visible = false;
        smoke.push({ mesh, material, delay: i * .16,
            x: ((i % 3) - 1) * 5, z: (i % 2 ? 1 : -1) * 3 });
    }
    const sparks = [];
    for (let i = 0; i < W.sparkCount; i++) {
        const material = new THREE.MeshBasicMaterial({
            color: i % 3 ? PAL.amber : PAL.white, toneMapped: false,
        });
        const mesh = mk(group, new THREE.BoxGeometry(.48, .38, 2.5 + i % 3),
            material, 0, 8, 0);
        mesh.visible = false;
        sparks.push({ mesh, vx: 0, vy: 0, vz: 0, spin: 0 });
    }
    return { group, blasts, fires, smoke, sparks };
}

// Feedback tembakan biasa terpisah dari FX kehancuran. Setiap mobil mendapat
// satu flash/ring, spark pool dan HP bar saat loading; hit frame hanya mereset
// transform/opacity sehingga rentetan senapan tidak membuat object baru.
function buildVehicleHitFx(parent, index) {
    const H = cfg().hitReaction;
    const group = new THREE.Group();
    group.name = `stage11-vehicle-hit-fx-${index + 1}`;
    group.visible = false; parent.add(group);
    const flashMat = new THREE.MeshBasicMaterial({
        color: PAL.white, transparent: true, opacity: 0,
        depthWrite: false, toneMapped: false,
    });
    const ringMat = new THREE.MeshBasicMaterial({
        color: PAL.amber, transparent: true, opacity: 0,
        side: THREE.DoubleSide, blending: THREE.AdditiveBlending,
        depthWrite: false, toneMapped: false,
    });
    const flash = mk(group, new THREE.SphereGeometry(1, 8, 6), flashMat,
        0, 0, 0);
    const ring = mk(group, new THREE.RingGeometry(.45, 1, 18), ringMat,
        0, 0, 0, -Math.PI / 2);
    const sparks = [];
    for (let i = 0; i < H.sparkCount; i++) {
        const material = new THREE.MeshBasicMaterial({
            color: i % 3 ? PAL.amber : PAL.white, toneMapped: false,
        });
        const mesh = mk(group, new THREE.BoxGeometry(.34, .28, 1.5 + i % 2),
            material, 0, 0, 0);
        mesh.visible = false;
        sparks.push({ mesh, vx: 0, vy: 0, vz: 0, spin: 0 });
    }
    const hpBar = new THREE.Group(); group.add(hpBar); hpBar.visible = false;
    const hpBack = mk(hpBar, new THREE.BoxGeometry(1, .22, 1.05),
        new THREE.MeshBasicMaterial({ color: PAL.ink }), 0, 0, 0);
    const hpFill = mk(hpBar, new THREE.BoxGeometry(1, .28, .72),
        new THREE.MeshBasicMaterial({ color: PAL.hazard }), 0, .08, 0);
    return { group, flash, ring, flashMat, ringMat, sparks,
        hpBar, hpBack, hpFill };
}

function resetVehicleHitReaction(rig) {
    rig.hitT = rig.hitHudT = rig.hitAge = 0;
    rig.hitDirLocalX = rig.hitDirLocalZ = 0;
    rig.lastHitDamage = 0;
    const fx = rig.hitFx; fx.group.visible = false;
    fx.flashMat.opacity = fx.ringMat.opacity = 0;
    fx.flash.visible = fx.ring.visible = false; fx.hpBar.visible = false;
    for (const s of fx.sparks) {
        s.mesh.visible = false; s.vx = s.vy = s.vz = s.spin = 0;
    }
}

function startVehicleHitReaction(rig, hitX, hitY, hitZ, dirX, dirZ, damage) {
    const H = cfg().hitReaction, p = rig.pickup, fx = rig.hitFx;
    rig.hitT = H.durationSec; rig.hitHudT = H.hpBarSec; rig.hitAge = 0;
    rig.lastHitDamage = damage;
    const yaw = p.group.rotation.y, cy = Math.cos(yaw), sy = Math.sin(yaw);
    rig.hitDirLocalX = dirX * cy - dirZ * sy;
    rig.hitDirLocalZ = dirX * sy + dirZ * cy;
    fx.group.visible = true;
    fx.flash.position.set(hitX, hitY, hitZ); fx.flash.visible = true;
    fx.ring.position.set(hitX, H.ringHeightUnits, hitZ); fx.ring.visible = true;
    fx.flash.scale.setScalar(H.flashScale * .45);
    fx.ring.scale.setScalar(H.ringScale * .45);
    fx.flashMat.opacity = 1; fx.ringMat.opacity = .9;
    const hpFrac = riderAlive(rig)
        ? clamp(rig.rider.hp / Math.max(1, rig.rider.maxHp), 0, 1) : 0;
    fx.hpBar.visible = riderAlive(rig);
    fx.hpBar.position.set(p.group.position.x,
        STAGE11_DOUBLE_CABIN_METERS.height * CAMP_M + H.hpBarLiftUnits,
        p.group.position.z);
    fx.hpBack.scale.set(H.hpBarWidthUnits, 1, 1);
    fx.hpFill.scale.set(H.hpBarWidthUnits * hpFrac, 1, 1);
    fx.hpFill.position.x = -H.hpBarWidthUnits * (1 - hpFrac) * .5;
    const baseAngle = Math.atan2(dirZ, dirX) + Math.PI;
    for (let i = 0; i < fx.sparks.length; i++) {
        const s = fx.sparks[i];
        const a = baseAngle + (i - (fx.sparks.length - 1) * .5)
            * H.sparkSpreadRad / Math.max(1, fx.sparks.length - 1);
        const speed = H.sparkSpeed * (.76 + (i % 3) * .12);
        s.mesh.position.set(hitX, hitY, hitZ); s.mesh.rotation.set(0, -a, a * .3);
        s.mesh.visible = true; s.vx = Math.cos(a) * speed;
        s.vz = Math.sin(a) * speed; s.vy = speed * (.42 + (i % 2) * .16);
        s.spin = (i % 2 ? -1 : 1) * (8 + i * .5);
    }
}

function updateVehicleHitReaction(rig, dt) {
    const H = cfg().hitReaction, p = rig.pickup, fx = rig.hitFx;
    rig.hitT = Math.max(0, rig.hitT - dt);
    rig.hitHudT = Math.max(0, rig.hitHudT - dt);
    rig.hitAge = Math.min(H.durationSec, rig.hitAge + dt);
    if (rig.hitT > 0) {
        const q = clamp(rig.hitAge / Math.max(.01, H.durationSec), 0, 1);
        const fade = 1 - q, kick = Math.sin(q * Math.PI) * fade;
        p.group.position.y = kick * H.bodyLiftUnits;
        p.group.rotation.x = -rig.hitDirLocalZ * H.recoilTiltRad * kick;
        p.group.rotation.z = rig.hitDirLocalX * H.recoilTiltRad * kick;
        fx.flash.scale.setScalar(H.flashScale * (.45 + q * 1.15));
        fx.ring.scale.setScalar(H.ringScale * (.45 + q * 1.7));
        fx.flashMat.opacity = fade; fx.ringMat.opacity = fade * .86;
        for (const s of fx.sparks) if (s.mesh.visible) {
            s.mesh.position.x += s.vx * dt; s.mesh.position.y += s.vy * dt;
            s.mesh.position.z += s.vz * dt; s.vy -= H.sparkGravity * dt;
            s.mesh.rotation.x += s.spin * dt; s.mesh.rotation.z += s.spin * .7 * dt;
            if (q >= .86 || s.mesh.position.y < .2) s.mesh.visible = false;
        }
    } else {
        fx.flash.visible = fx.ring.visible = false;
        fx.flashMat.opacity = fx.ringMat.opacity = 0;
        for (const s of fx.sparks) s.mesh.visible = false;
        p.group.position.y = 0; p.group.rotation.x = 0; p.group.rotation.z = 0;
    }
    const showHp = rig.hitHudT > 0 && rig.active && riderAlive(rig);
    fx.hpBar.visible = showHp;
    if (showHp) {
        const hpFrac = clamp(rig.rider.hp / Math.max(1, rig.rider.maxHp), 0, 1);
        fx.hpBar.position.set(p.group.position.x,
            STAGE11_DOUBLE_CABIN_METERS.height * CAMP_M + H.hpBarLiftUnits,
            p.group.position.z);
        fx.hpBack.scale.set(H.hpBarWidthUnits, 1, 1);
        fx.hpFill.scale.set(H.hpBarWidthUnits * hpFrac, 1, 1);
        fx.hpFill.position.x = -H.hpBarWidthUnits * (1 - hpFrac) * .5;
    }
    fx.group.visible = rig.hitT > 0 || showHp;
}

function charHex(hex) {
    const r = (hex >> 16) & 255, g = (hex >> 8) & 255, b = hex & 255;
    return ((Math.max(13, r * .24) | 0) << 16)
        | ((Math.max(12, g * .22) | 0) << 8) | (Math.max(10, b * .20) | 0);
}

function captureWreckState(pickup, weapon) {
    const breakaways = pickup.group.children
        .filter(o => o.userData.stage7WreckLoose)
        .map((o, i) => ({
            o, role: o.userData.stage7WreckLoose, index: i,
            px: o.position.x, py: o.position.y, pz: o.position.z,
            rx: o.rotation.x, ry: o.rotation.y, rz: o.rotation.z,
            vx: 0, vy: 0, vz: 0, vrx: 0, vry: 0, vrz: 0, landed: false,
        }));
    breakaways.push({
        o: weapon.turret, role: 'weapon-turret', index: breakaways.length,
        px: weapon.turret.position.x, py: weapon.turret.position.y,
        pz: weapon.turret.position.z, rx: weapon.turret.rotation.x,
        ry: weapon.turret.rotation.y, rz: weapon.turret.rotation.z,
        vx: 0, vy: 0, vz: 0, vrx: 0, vry: 0, vrz: 0, landed: false,
    });
    const materials = [], seen = new Set();
    pickup.group.traverse(o => {
        const list = Array.isArray(o.material) ? o.material : [o.material];
        for (const m of list) if (m && m.color && !seen.has(m)) {
            seen.add(m); materials.push({ m, color: m.color.getHex(),
                emissive: m.emissive ? m.emissive.getHex() : null,
                emissiveIntensity: m.emissiveIntensity });
        }
    });
    return { breakaways, materials };
}

function resetVehicleWreck(rig) {
    rig.destroying = false; rig.destructionT = 0; rig.blastStage = 0;
    rig.charred = false;
    for (const p of rig.breakaways) {
        p.o.position.set(p.px, p.py, p.pz); p.o.rotation.set(p.rx, p.ry, p.rz);
        p.vx = p.vy = p.vz = p.vrx = p.vry = p.vrz = 0;
        p.landed = false; p.o.visible = true;
    }
    for (const x of rig.wreckMaterials) {
        x.m.color.setHex(x.color);
        if (x.emissive != null && x.m.emissive) x.m.emissive.setHex(x.emissive);
        x.m.emissiveIntensity = x.emissiveIntensity;
    }
    const fx = rig.wreckFx; fx.group.visible = false;
    for (const b of fx.blasts) {
        b.holder.visible = false; b.coreMat.opacity = b.ringMat.opacity = 0;
    }
    for (const f of fx.fires) { f.mesh.visible = false; f.material.opacity = 0; }
    for (const s of fx.smoke) { s.mesh.visible = false; s.material.opacity = 0; }
    for (const s of fx.sparks) s.mesh.visible = false;
}

function startVehicleWreck(rig) {
    const W = cfg().wreck, p = rig.pickup;
    resetVehicleHitReaction(rig);
    rig.cleared = true; rig.active = false; rig.engaged = false; rig.inView = false;
    rig.destroying = true; rig.destructionT = 0; rig.blastStage = 1;
    rig.charred = true; rig.weapon.flashMat.opacity = 0;
    groupState(rig.group).vehiclesCleared++; p.passengers = [];
    for (const x of rig.wreckMaterials) {
        x.m.color.setHex(charHex(x.color));
        if (x.m.emissive) x.m.emissive.setHex(0x100906);
        x.m.emissiveIntensity = 0;
    }
    for (const part of rig.breakaways) {
        const a = (part.index + 1) * 2.399963 + rig.id * .61;
        const f = W.partForce * (.78 + (part.index % 4) * .11);
        part.vx = Math.cos(a) * f; part.vz = Math.sin(a) * f;
        part.vy = W.partLift * (.82 + (part.index % 3) * .16);
        part.vrx = 2.6 + (part.index % 3) * .9;
        part.vry = (part.index % 2 ? -1 : 1) * (2.2 + part.index * .18);
        part.vrz = (part.index % 3 - 1) * 2.8; part.landed = false;
    }
    const fx = rig.wreckFx;
    fx.group.position.set(p.group.position.x, 0, p.group.position.z);
    fx.group.rotation.y = p.group.rotation.y; fx.group.visible = true;
    for (let i = 0; i < fx.sparks.length; i++) {
        const s = fx.sparks[i], a = i * 2.399963 + rig.id * .43;
        const speed = W.sparkSpeed * (.7 + (i % 4) * .12);
        s.mesh.position.set(0, 8, 0); s.mesh.rotation.set(0, a, a * .35);
        s.mesh.visible = true; s.vx = Math.cos(a) * speed;
        s.vz = Math.sin(a) * speed; s.vy = speed * (.65 + (i % 3) * .16);
        s.spin = (i % 2 ? -1 : 1) * (7 + i * .3);
    }
    addCamShake(W.cameraShake); playSFX(sfxVehicleExplode, .7, p.group.position);
}

function updateVehicleWreck(rig, dt) {
    const W = cfg().wreck, p = rig.pickup, fx = rig.wreckFx;
    rig.destructionT = Math.min(W.durationSec, rig.destructionT + dt);
    p.wreckT = rig.destructionT;
    const t = rig.destructionT;
    if (rig.blastStage < 2 && t >= W.secondaryBlastSec) {
        rig.blastStage = 2; addCamShake(W.secondaryShake);
        playSFX(sfxAirPop, .7, p.group.position);
    }
    if (rig.blastStage < 3 && t >= W.finalBlastSec) {
        rig.blastStage = 3; addCamShake(W.secondaryShake * .8);
        playSFX(sfxVehicleExplode, .45, p.group.position);
    }
    const starts = [0, W.secondaryBlastSec, W.finalBlastSec];
    for (let i = 0; i < fx.blasts.length; i++) {
        const b = fx.blasts[i], age = t - starts[i % starts.length];
        const live = age >= 0 && age < W.blastLifeSec;
        b.holder.visible = live;
        if (!live) continue;
        const q = age / W.blastLifeSec, scale = W.blastScales[i] || W.blastScales[0];
        b.core.scale.setScalar(scale * (.28 + q * .9));
        b.ring.scale.setScalar(scale * (.6 + q * 2.6));
        b.coreMat.opacity = (1 - q) * .95; b.ringMat.opacity = (1 - q) * .82;
    }
    const fireAge = t - W.fireStartSec;
    const fade = Math.max(0, Math.min(1, (W.durationSec - t) / 1.1));
    for (let i = 0; i < fx.fires.length; i++) {
        const f = fx.fires[i]; f.mesh.visible = fireAge >= 0;
        if (!f.mesh.visible) continue;
        const pulse = .88 + Math.sin(t * 13 + f.phase) * .18;
        f.mesh.scale.set(5.2 * pulse, 8.6 * pulse, 5.2 * pulse);
        f.mesh.position.y = 4 + Math.sin(t * 9 + f.phase) * 1.2;
        f.material.opacity = .82 * fade;
    }
    for (const s of fx.smoke) {
        const age = fireAge - s.delay; s.mesh.visible = age >= 0;
        if (!s.mesh.visible) continue;
        s.mesh.position.set(s.x + Math.sin(age * 1.7 + s.delay) * 2,
            7 + age * W.smokeRisePerSec, s.z + Math.cos(age * 1.3) * 1.5);
        const scale = 5.5 + age * 3.2;
        s.mesh.scale.set(scale * 1.15, scale, scale * .9);
        s.material.opacity = Math.min(.68, age * 1.8) * fade;
    }
    for (const s of fx.sparks) if (s.mesh.visible) {
        s.mesh.position.x += s.vx * dt; s.mesh.position.y += s.vy * dt;
        s.mesh.position.z += s.vz * dt; s.vy -= W.sparkGravity * dt;
        s.mesh.rotation.x += s.spin * dt; s.mesh.rotation.z += s.spin * .7 * dt;
        if (t > 1.25 || s.mesh.position.y < .3) s.mesh.visible = false;
    }
    for (const part of rig.breakaways) if (!part.landed) {
        part.o.position.x += part.vx * dt; part.o.position.y += part.vy * dt;
        part.o.position.z += part.vz * dt; part.vy -= W.partGravity * dt;
        part.o.rotation.x += part.vrx * dt; part.o.rotation.y += part.vry * dt;
        part.o.rotation.z += part.vrz * dt;
        if (part.o.position.y > W.partFloor) continue;
        part.o.position.y = W.partFloor;
        part.vy = Math.abs(part.vy) * W.partBounce;
        const drag = Math.max(0, 1 - dt * W.partDragPerSec);
        part.vx *= drag; part.vz *= drag;
        part.vrx *= drag; part.vry *= drag; part.vrz *= drag;
        if (Math.abs(part.vy) < .45) { part.vy = 0; part.landed = true; }
    }
    const hopK = Math.min(1, t / Math.max(.05, W.bodyHopSec));
    const hop = Math.sin(hopK * Math.PI) * W.bodyHopUnits;
    const settle = 1 - Math.exp(-Math.max(0, t - W.bodyHopSec) * W.settlePerSec);
    p.group.position.y = hop - settle * W.sinkUnits;
    const pose = 1 - Math.exp(-t * W.tiltResponsePerSec);
    p.group.rotation.x = W.tiltX * pose;
    p.group.rotation.z = (rig.id % 2 ? 1 : -1) * W.tiltZ * pose;
    if (t < W.durationSec) return;
    rig.destroying = false; fx.group.visible = false;
    for (const b of fx.blasts) b.holder.visible = false;
    for (const f of fx.fires) { f.mesh.visible = false; f.material.opacity = 0; }
    for (const s of fx.smoke) { s.mesh.visible = false; s.material.opacity = 0; }
    for (const s of fx.sparks) s.mesh.visible = false;
    p.group.position.y = -W.sinkUnits; p.group.rotation.x = W.tiltX;
    p.group.rotation.z = (rig.id % 2 ? 1 : -1) * W.tiltZ;
}
const guns = {};
function weaponParts(type) {
    if (guns[type]) return guns[type];
    const w = new Weld();
    // tiang, meja putar bergigi dan jok penembak
    w.cyl('dark', .30, .42, .78, 12, 0, -.48, 0).cyl('steel', .58, .62, .10, 18, 0, -.06, 0).cyl('dark', .5, .5, .12, 18, 0, .04, 0);
    for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6; w.box('steel', .07, .07, .07, Math.cos(a) * .6, .0, Math.sin(a) * .6, 0, -a); }
    for (const s of [1, -1]) w.box('steel', .5, .5, .07, -.05, .26, s * (type === 'machineGun' ? .5 : .26));
    if (type === 'machineGun') {
        // perisai bersudut, dua senapan berselubung lubang, kotak peluru bersabuk
        for (const s of [1, -1]) {
            w.box('armor', .07, .86, .5, .42, .52, s * .52, 0, s * .32, .12).box('dark', .74, .24, .2, .12, .38, s * .22).box('steel', .5, .08, .12, .1, .54, s * .22);
            w.cyl('steel', .055, .055, 2.2, 10, 1.46, .38, s * .22, 0, 0, Math.PI / 2).cyl('dark', .1, .1, 1.05, 10, 1.0, .38, s * .22, 0, 0, Math.PI / 2);
            for (let i = 0; i < 5; i++) w.cyl('steel', .108, .108, .035, 10, .62 + i * .2, .38, s * .22, 0, 0, Math.PI / 2);
            w.cyl('dark', .085, .07, .2, 10, 2.5, .38, s * .22, 0, 0, Math.PI / 2).box('armor', .42, .34, .24, -.02, .34, s * .74).box('hazard', .3, .06, .02, -.02, .4, s * .865).box('steel', .2, .05, .3, .14, .5, s * .5, s * .4);
        }
        w.box('armor', .07, .34, .5, .48, .74, 0, 0, 0, .12).box('glass', .04, .14, .3, .52, .76, 0, 0, 0, .12).box('dark', .1, .06, .6, -.42, .44, 0);
    } else {
        // dua peluncur kotak berisi tabung, kepala rudal merah, penjejak di tengah
        for (const s of [1, -1]) {
            w.box('armor', 1.72, .62, .58, .72, .38, s * .46).box('dark', .06, .54, .5, 1.6, .38, s * .46).box('dark', .1, .56, .52, -.16, .38, s * .46);
            for (const x of [.1, .72, 1.34]) w.box('steel', .08, .68, .64, x, .38, s * .46);
            w.cyl('steel', .24, .24, .5, 14, 1.62, .38, s * .46, 0, 0, Math.PI / 2).cyl('dark', .2, .2, .52, 14, 1.63, .38, s * .46, 0, 0, Math.PI / 2);
            w.cyl('hazard', .03, .15, .42, 12, 1.98, .38, s * .46, 0, 0, -Math.PI / 2).cyl('steel', .15, .15, .2, 12, 1.72, .38, s * .46, 0, 0, Math.PI / 2);
            w.box('hazard', .5, .07, .02, .4, .56, s * .76);
        }
        w.box('dark', .36, .3, .26, .5, .82, 0).cyl('glass', .09, .09, .05, 12, .7, .84, 0, 0, 0, Math.PI / 2).box('steel', .12, .3, .12, .4, .62, 0);
    }
    return guns[type] = w.done();
}
function addDoubleCabAndWeapon(g, type, index, bodyColor) {
    // Pikap bersama sudah berkabin ganda; di sini hanya senjata di baknya.
    // Bahan diklon per mobil: bangkainya digosongkan tanpa menyentuh lalu lintas lain.
    const own = new Map();
    g.traverse(o => { if (o.isMesh) { if (!own.has(o.material)) own.set(o.material, o.material.clone()); o.material = own.get(o.material); } });
    const R = rigMats(bodyColor);
    const M = { armor: R.body, dark: R.ink, steel: R.steel, glass: R.glass, hazard: new THREE.MeshLambertMaterial({
        color: PAL.hazard, emissive: PAL.hazard, emissiveIntensity: EMISSIVE_MAX * .42,
    }) };
    const turret = new THREE.Group();
    turret.position.set(-1.42, 1.88, 0); g.add(turret);
    mount(turret, weaponParts(type), M);
    const z = type === 'machineGun' ? .22 : .46, x = type === 'machineGun' ? 2.65 : 2.58;
    const muzzleOffsets = [{ x, y: .38, z: -z }, { x, y: .38, z }];
    const flashMat = new THREE.MeshBasicMaterial({
        color: PAL.amber, transparent: true, opacity: 0, depthWrite: false,
        toneMapped: false,
    });
    const flash = mk(turret, new THREE.SphereGeometry(.42, 7, 5),
        flashMat, type === 'machineGun' ? 2.65 : 2.58, .38, 0);
    flash.visible = true;
    return { turret, muzzleOffsets, flash, flashMat, index };
}

function muzzleWorld(rig, local, out) {
    const p = rig.pickup, turret = rig.weapon.turret;
    // Apply the live turret yaw before the pickup's Stage-7 authored scale
    // and carrier yaw. This keeps the projectile on the drawn barrel instead
    // of firing from a fixed point in the bed while the turret turns.
    const tc = Math.cos(turret.rotation.y), ts = Math.sin(turret.rotation.y);
    const tx = turret.position.x + local.x * tc + local.z * ts;
    const tz = turret.position.z - local.x * ts + local.z * tc;
    const lx = tx * p.scaleX, ly = (turret.position.y + local.y) * p.scaleY;
    const lz = tz * p.scaleZ, yaw = p.group.rotation.y;
    const cy = Math.cos(yaw), sy = Math.sin(yaw);
    out.set(p.group.position.x + lx * cy + lz * sy,
        p.group.position.y + ly,
        p.group.position.z - lx * sy + lz * cy);
    return out;
}
function riderWorld(rig, out) {
    const p = rig.pickup, o = RIDER_ANCHOR, yaw = p.group.rotation.y;
    const lx = o.x * CAMP_M, lz = o.z * CAMP_M;
    const cy = Math.cos(yaw), sy = Math.sin(yaw);
    out.set(p.group.position.x + lx * cy + lz * sy,
        p.group.position.y + o.y * CAMP_M,
        p.group.position.z - lx * sy + lz * cy);
    return out;
}
function updatePickupVisual(rig, dt) {
    const p = rig.pickup;
    p.group.visible = true;
    if (rig.destroying) { updateVehicleWreck(rig, dt); return; }
    if (!rig.cleared) {
        p.wreckT = 0;
        updateVehicleHitReaction(rig, dt);
        const at = p.group.position;
        if (Math.hypot(at.x - camera.position.x, at.z - camera.position.z) < 420)
            hum('gun-truck-' + rig.id, engPickup, at, .5, .8);
    }
}
function desiredYaw(rig) {
    const dx = camera.position.x - rig.pickup.group.position.x;
    const dz = camera.position.z - rig.pickup.group.position.z;
    return Math.atan2(-dz, dx) - rig.pickup.group.rotation.y;
}
function wrapAngle(a) {
    while (a > Math.PI) a -= Math.PI * 2;
    while (a < -Math.PI) a += Math.PI * 2;
    return a;
}
function riderAlive(rig) { return !!rig.rider && robots.includes(rig.rider); }

// Waktu masuk segmen ke AABB lokal. Kendaraan Stage-7 memanjang pada sumbu
// lokal X; kedua ujung peluru ditransformasi balik dari yaw mobil sebelum tes,
// sehingga kap/kabin/bak yang TERGAMBAR semuanya benar-benar bisa ditembak.
function segmentAabbT(x0, z0, x1, z1, halfX, halfZ) {
    let enter = 0, exit = 1;
    const dx = x1 - x0, dz = z1 - z0;
    if (Math.abs(dx) < 1e-9) {
        if (x0 < -halfX || x0 > halfX) return null;
    } else {
        let a = (-halfX - x0) / dx, b = (halfX - x0) / dx;
        if (a > b) { const swap = a; a = b; b = swap; }
        enter = Math.max(enter, a); exit = Math.min(exit, b);
        if (enter > exit) return null;
    }
    if (Math.abs(dz) < 1e-9) {
        if (z0 < -halfZ || z0 > halfZ) return null;
    } else {
        let a = (-halfZ - z0) / dz, b = (halfZ - z0) / dz;
        if (a > b) { const swap = a; a = b; b = swap; }
        enter = Math.max(enter, a); exit = Math.min(exit, b);
        if (enter > exit) return null;
    }
    return enter;
}

function vehicleSegmentHitT(rig, x0, z0, x1, z1) {
    const p = rig.pickup.group.position, yaw = rig.pickup.group.rotation.y;
    const cy = Math.cos(yaw), sy = Math.sin(yaw);
    const adx = x0 - p.x, adz = z0 - p.z;
    const bdx = x1 - p.x, bdz = z1 - p.z;
    const ax = adx * cy - adz * sy, az = adx * sy + adz * cy;
    const bx = bdx * cy - bdz * sy, bz = bdx * sy + bdz * cy;
    const dims = rig.pickup.dimensionsMeters;
    return segmentAabbT(ax, az, bx, bz,
        dims.length * CAMP_M * .5, dims.width * CAMP_M * .5);
}

// Called before the scenery sweep from both Chapter 1 and Chapter 2. It is a
// bullet blocker AND the damage owner: returning true lets updateBullets remove
// the round, so the shared robot sweep cannot apply the same damage twice.
export function stage11WeaponVehicleBulletHit(group, b) {
    // Player rounds carry `damage`; hostile bolts carry `dmg`. This also keeps
    // synthetic LOS probes from waking/damaging a vehicle.
    if (!b || b.damage == null || !b.mesh?.position) return false;
    const x0 = Number.isFinite(b.px) ? b.px : b.mesh.position.x;
    const z0 = Number.isFinite(b.pz) ? b.pz : b.mesh.position.z;
    const x1 = b.mesh.position.x, z1 = b.mesh.position.z;
    let best = null, bestT = Infinity;
    for (const rig of groupRigs(group)) {
        if (!rig.active || rig.cleared || !riderAlive(rig)) continue;
        const t = vehicleSegmentHitT(rig, x0, z0, x1, z1);
        if (t != null && t < bestT) { best = rig; bestT = t; }
    }
    if (!best) return false;

    const endY = Number.isFinite(b.mesh.position.y) ? b.mesh.position.y : 0;
    const startY = Number.isFinite(b.py) ? b.py : endY;
    const hitX = x0 + (x1 - x0) * bestT;
    const hitZ = z0 + (z1 - z0) * bestT;
    const hitY = startY + (endY - startY) * bestT;
    // Clamp the round to the visible impact. Launcher explosion code in
    // updateBullets consequently detonates ON the vehicle, not beyond it.
    if (typeof b.mesh.position.set === 'function')
        b.mesh.position.set(hitX, hitY, hitZ);
    else {
        b.mesh.position.x = hitX; b.mesh.position.y = hitY;
        b.mesh.position.z = hitZ;
    }
    const sx = x1 - x0, sz = z1 - z0, sl = Math.hypot(sx, sz) || 1;
    const dirX = b.dir?.x ?? sx / sl, dirZ = b.dir?.z ?? sz / sl;

    let dealt = 0;
    if (!b.explosive) {
        const base = b.damage * (player.dmgMul || 1);
        dealt = Math.max(1, base - (best.rider.armor || 0));
        best.rider.hp -= dealt; stats.hits++; startBattleMusic();
        crosshair.classList.add('hit');
        setTimeout(() => crosshair.classList.remove('hit'), 80);
    }
    best.hitCount++; groupState(group).vehicleHits++;
    startVehicleHitReaction(best, hitX, Math.max(2, hitY), hitZ,
        dirX, dirZ, dealt);

    if (!b.explosive && best.rider.hp <= 0) {
        const i = robots.indexOf(best.rider);
        if (i >= 0) {
            spawnDrop(best.rider.mesh.position);
            killRobot(i, { dirx: dirX, dirz: dirZ });
            updateUI();
        }
        startVehicleWreck(best);
    }
    return true;
}

function acquireMGBullet() {
    for (const p of mgPool) if (!enemyBullets.includes(p.bullet)) return p;
    return null;
}
function fireMG(rig) {
    const C = cfg().machineGun, pooled = acquireMGBullet();
    if (!pooled) return false;
    const slot = rig.shotsInBurst % rig.weapon.muzzleOffsets.length;
    muzzleWorld(rig, rig.weapon.muzzleOffsets[slot], muzzlePos);
    const dx = camera.position.x - muzzlePos.x;
    const dz = camera.position.z - muzzlePos.z;
    const d = Math.hypot(dx, dz) || 1, b = pooled.bullet;
    b.dir.set(dx / d, 0, dz / d);
    b.mesh.position.copy(muzzlePos);
    b.mesh.rotation.y = Math.atan2(b.dir.x, b.dir.z);
    b.mesh.visible = true; scene.add(b.mesh);
    // Shared enemy-bullet runtime stores lifetime in 60 Hz frame units (tank
    // and locomotive use CFG.robot.rangedBulletLife). Keep JSON human-readable
    // in seconds, then convert at the projectile boundary.
    b.speed = C.bulletSpeed; b.life = C.bulletLifeSec * 60; b.dmg = C.damage;
    b.monasDmg = 0; b.px = muzzlePos.x; b.py = muzzlePos.y; b.pz = muzzlePos.z;
    b.source = 'stage11-double-cabin-mg'; b.vehicleId = rig.id;
    enemyBullets.push(b);
    rig.weapon.flashMat.opacity = 1;
    rig.shotsFired++; rig.shotsInBurst++; groupState(rig.group).shotsFired++;
    if (rig.audioT <= 0) {
        playSFX(sfxTurretShot, .6, muzzlePos); rig.audioT = C.audioGapSec;
    }
    return true;
}
function fireMissile(rig) {
    const C = cfg().homingMissile;
    const m = missiles.find(x => !x.active); if (!m) return false;
    const slot = rig.missilesFired % rig.weapon.muzzleOffsets.length;
    muzzleWorld(rig, rig.weapon.muzzleOffsets[slot], muzzlePos);
    const dx = camera.position.x - muzzlePos.x;
    const dz = camera.position.z - muzzlePos.z;
    const d = Math.hypot(dx, dz) || 1;
    m.active = true; m.source = rig; m.hp = C.projectileHp; m.life = C.lifeSec;
    m.speed = C.speed; m.dirx = dx / d; m.dirz = dz / d;
    m.mesh.position.copy(muzzlePos); m.mesh.visible = true;
    m.mesh.rotation.y = -Math.atan2(m.dirz, m.dirx);
    rig.missilesFired++; groupState(rig.group).missilesFired++;
    rig.weapon.flashMat.opacity = 1;
    playSFX(sfxMissile, .65, muzzlePos); return true;
}
function hideMissile(m) {
    m.active = false; m.source = null; m.mesh.visible = false;
}
function updateMissiles(dt) {
    const C = cfg().homingMissile;
    for (const m of missiles) if (m.active) {
        const want = Math.atan2(camera.position.z - m.mesh.position.z,
            camera.position.x - m.mesh.position.x);
        let cur = Math.atan2(m.dirz, m.dirx);
        cur += clamp(wrapAngle(want - cur), -C.turnRadPerSec * dt,
            C.turnRadPerSec * dt);
        m.dirx = Math.cos(cur); m.dirz = Math.sin(cur);
        m.px = m.mesh.position.x; m.pz = m.mesh.position.z;
        m.mesh.position.x += m.dirx * m.speed * dt;
        m.mesh.position.z += m.dirz * m.speed * dt;
        m.mesh.position.y += (8 - m.mesh.position.y) * Math.min(1, dt * 2);
        m.mesh.rotation.y = -cur; m.life -= dt;
        const flame = m.mesh.userData.flame;
        if (flame) flame.scale.y = .82 + Math.sin(m.life * 18) * .16;
        let shotDown = false;
        for (let bi = bullets.length - 1; bi >= 0; bi--) {
            const b = bullets[bi];
            if (segPointDist2(b.px, 0, b.pz, b.mesh.position.x, 0,
                b.mesh.position.z, m.mesh.position.x, 0, m.mesh.position.z)
                >= C.hitRadius ** 2) continue;
            m.hp -= b.damage != null ? b.damage : CFG.weapons.bulletDamage;
            stats.hits++; scene.remove(b.mesh); bullets.splice(bi, 1);
            if (m.hp <= 0) {
                explodeAt(new THREE.Vector3(m.mesh.position.x, 6,
                    m.mesh.position.z), 8, 1, sfxRocketExplode);
                hideMissile(m); shotDown = true;
            }
            break;
        }
        if (shotDown) continue;
        if (Math.hypot(m.mesh.position.x - camera.position.x,
            m.mesh.position.z - camera.position.z) < player.radius + 5) {
            queueBoom(m.mesh.position.x, 6, m.mesh.position.z,
                C.blastRadius, true, C.damage, 1, sfxRocketExplode);
            hideMissile(m); addCamShake(2.5);
        } else if (m.life <= 0) hideMissile(m);
    }
}
function clearProjectiles(home) {
    for (const p of mgPool) {
        const i = enemyBullets.indexOf(p.bullet);
        if (i >= 0) enemyBullets.splice(i, 1);
        scene.remove(p.bullet.mesh); p.bullet.mesh.visible = false;
        if (home) home.add(p.bullet.mesh);
    }
    for (const m of missiles) hideMissile(m);
}

export function ensureStage11WeaponVehicles(group, parent, placements) {
    const S = groupState(group);
    if (S.root) return groupRigs(group);
    if (cfg().asset !== 'stage7Pickup')
        throw new Error(`Unsupported Stage 11 weapon vehicle asset: ${cfg().asset}`);
    S.root = parent;
    for (let i = 0; i < placements.length; i++) {
        const placement = placements[i];
        const colors = cfg().bodyColors;
        const id = rigs.length + 1;
        const bodyColor = colors[(id - 1) % colors.length];
        // NOT `group`: that is this function's group-name parameter, and
        // shadowing it tags every rig with a mesh instead of its group.
        const body = buildStage7RoadVehicle('pickup', bodyColor, CAMP_M);
        const pickup = {
            group: body, scaleX: CAMP_M, scaleY: CAMP_M, scaleZ: CAMP_M,
            dimensionsMeters: STAGE7_ROAD_VEHICLE_SPECS.pickup,
            passengers: [], wreckT: 0,
        };
        pickup.group.name = `stage11-double-cabin-${id}`;
        pickup.group.userData.stage11AssetSource = 'stage7-roadVehicles';
        const weapon = addDoubleCabAndWeapon(pickup.group,
            placement.type, id - 1, bodyColor);
        parent.add(pickup.group);
        const wreckFx = buildVehicleWreckFx(parent, id - 1);
        const hitFx = buildVehicleHitFx(parent, id - 1);
        const wreckState = captureWreckState(pickup, weapon);
        batchRig(pickup.group, { key: 'stage11-armed-' + placement.type, margin: 1.8 });
        rigs.push({
            id, group, key: placement.key,
            // Chapter 1 keys its groups by route metre; keeping the alias means
            // its checkpoint code and its tests read the same field they always did.
            meter: placement.meter != null ? placement.meter : placement.key,
            type: placement.type,
            placement: { ...placement }, pickup, weapon, rider: null,
            active: false, cleared: false, engaged: false, inView: false,
            viewT: 0, fireReady: false,
            shotT: 0, cooldownT: 0, burstLeft: 0, shotsInBurst: 0,
            shotsFired: 0, burstsCompleted: 0, audioT: 0,
            missileT: 0, missilesFired: 0,
            destroying: false, destructionT: 0, blastStage: 0, charred: false,
            wreckFx, breakaways: wreckState.breakaways,
            wreckMaterials: wreckState.materials, hitFx,
            hitT: 0, hitHudT: 0, hitAge: 0, hitCount: 0,
            hitDirLocalX: 0, hitDirLocalZ: 0, lastHitDamage: 0,
        });
    }
    if (poolsBuilt) return groupRigs(group);
    poolsBuilt = true;
    const M = cfg().machineGun;
    for (let i = 0; i < M.poolSize; i++) {
        const bullet = {
            // Tank and locomotive MGs both use this shared enemy bolt rather
            // than the deliberately elongated Combat Gunship tracer.
            mesh: makeEnemyBulletMesh(1, 0),
            dir: new THREE.Vector3(), speed: M.bulletSpeed, life: 0,
            dmg: M.damage, monasDmg: 0, px: 0, py: 0, pz: 0,
            source: 'stage11-double-cabin-mg', vehicleId: 0,
        };
        bullet.mesh.visible = false; parent.add(bullet.mesh); mgPool.push({ bullet });
    }
    for (let i = 0; i < cfg().homingMissile.poolSize; i++) {
        const mesh = buildCombatGunshipMissileMesh();
        parent.add(mesh);
        missiles.push({
            mesh, active: false, source: null, hp: 0, life: 0,
            speed: 0, dirx: 0, dirz: 0, px: 0, pz: 0,
        });
    }
    return groupRigs(group);
}

export function resetStage11WeaponVehicles(group) {
    const S = groupState(group);
    clearProjectiles(S.root);
    S.shotsFired = S.missilesFired = S.completedBursts = S.vehiclesCleared
        = S.vehicleHits = 0;
    const M = cfg().machineGun;
    for (const rig of groupRigs(group)) {
        resetVehicleWreck(rig);
        resetVehicleHitReaction(rig); rig.hitCount = 0;
        rig.pickup.group.rotation.set(0, rig.placement.yaw, 0);
        rig.pickup.group.position.set(rig.placement.x, 0, rig.placement.z);
        rig.pickup.group.visible = true; rig.pickup.wreckT = 0;
        rig.active = true; rig.cleared = false; rig.engaged = false; rig.inView = false;
        rig.viewT = 0; rig.fireReady = false;
        rig.shotT = 0; rig.cooldownT = 0; rig.burstLeft = M.roundsPerBurst;
        rig.shotsInBurst = 0; rig.shotsFired = 0; rig.burstsCompleted = 0;
        rig.audioT = 0; rig.missileT = cfg().homingMissile.launchDelaySec;
        rig.missilesFired = 0;
        rig.weapon.turret.rotation.y = 0;
        rig.weapon.flashMat.opacity = 0;
        const V = cfg()[rig.type];
        spawnCampaignRobot(rig.placement.x, rig.placement.z, 11,
            V.robotClass, true);
        const bot = robots[robots.length - 1];
        bot.hp = V.hp; bot.maxHp = V.hp;
        bot.mounted = true; bot.state = 'mounted'; bot.moving = false;
        bot.aiming = true; bot.ranged = false;
        bot.stage11Vehicle = rig;
        bot.encounter = `${rig.group}-vehicle-${rig.key}-${rig.id}`;
        rig.rider = bot; rig.pickup.passengers = [bot];
    }
}

export function stage11WeaponVehicleRobotAI(bot) {
    const rig = bot?.stage11Vehicle;
    if (!rig) return null;
    riderWorld(rig, mountPos);
    bot.mesh.position.copy(mountPos); bot.groundY = mountPos.y;
    bot.state = 'mounted'; bot.moving = false; bot.aiming = true; bot.losOK = true;
    const dx = camera.position.x - bot.mesh.position.x;
    const dz = camera.position.z - bot.mesh.position.z;
    bot.mesh.rotation.y = Math.atan2(dx, dz);
    return {};
}

export function updateStage11WeaponVehicles(group, dt, context = {}) {
    const C = cfg(), M = C.machineGun, S = groupState(group);
    for (const rig of groupRigs(group)) {
        rig.audioT = Math.max(0, rig.audioT - dt);
        rig.weapon.flashMat.opacity *= Math.max(0,
            1 - dt * C.muzzleFlashFadePerSec);
        if (!rig.cleared && !riderAlive(rig)) {
            startVehicleWreck(rig);
        }
        updatePickupVisual(rig, dt);
        if (!rig.active) continue;
        const want = desiredYaw(rig);
        rig.weapon.turret.rotation.y += wrapAngle(want - rig.weapon.turret.rotation.y)
            * Math.min(1, dt * C.aimResponsePerSec);
        const d = Math.hypot(camera.position.x - rig.pickup.group.position.x,
            camera.position.z - rig.pickup.group.position.z);
        rig.inView = !context.inView || context.inView(
            rig.pickup.group.position.x, rig.pickup.group.position.z,
            STAGE11_DOUBLE_CABIN_METERS.height * CAMP_M * .65);
        // Entering the frame starts both the Pasupati-style camera zoom and a
        // readable two-second arming window. Leaving the frame resets it, so a
        // vehicle can never bank an off-camera countdown and fire on re-entry.
        rig.viewT = rig.inView
            ? Math.min(C.engagementDelaySec, rig.viewT + dt) : 0;
        rig.fireReady = rig.viewT >= C.engagementDelaySec;
        rig.engaged = rig.inView && d <= C.activationRangeMeters * CAMP_M
            && (!context.los || context.los(rig.pickup.group.position.x,
                rig.pickup.group.position.z, camera.position.x, camera.position.z));
        if (!rig.engaged || !rig.fireReady) continue;
        if (rig.type === 'machineGun') {
            if (rig.cooldownT > 0) {
                rig.cooldownT -= dt;
                if (rig.cooldownT <= 0) {
                    rig.burstLeft = M.roundsPerBurst; rig.shotsInBurst = 0;
                }
                continue;
            }
            rig.shotT -= dt;
            if (rig.burstLeft > 0 && rig.shotT <= 0 && fireMG(rig)) {
                rig.burstLeft--; rig.shotT = M.roundGapSec;
                if (rig.burstLeft === 0) {
                    rig.cooldownT = M.burstGapSec;
                    rig.burstsCompleted++; S.completedBursts++;
                }
            }
        } else {
            rig.missileT -= dt;
            const ownActive = missiles.some(m => m.active && m.source === rig);
            if (rig.missileT <= 0 && !ownActive && fireMissile(rig))
                rig.missileT = C.homingMissile.fireGapSec;
        }
    }
    updateMissiles(dt);
}

export function cleanupStage11WeaponVehicles(group) {
    clearProjectiles(groupState(group).root);
    for (const rig of groupRigs(group)) {
        resetVehicleHitReaction(rig);
        rig.active = false; rig.engaged = false; rig.inView = false;
        rig.weapon.flashMat.opacity = 0;
        rig.viewT = 0; rig.fireReady = false;
        rig.wreckFx.group.visible = false;
    }
}
export function stage11WeaponVehiclesAllCleared(group) {
    const list = groupRigs(group);
    return list.length > 0 && list.every(r => r.cleared || !riderAlive(r));
}
export function stage11NearestWeaponVehicle(group) {
    let best = null, d2 = Infinity;
    for (const rig of groupRigs(group)) if (!rig.cleared && riderAlive(rig)) {
        const dx = rig.placement.x - camera.position.x;
        const dz = rig.placement.z - camera.position.z;
        const q = dx * dx + dz * dz;
        if (q < d2) { d2 = q; best = rig; }
    }
    return best ? { x: best.placement.x, z: best.placement.z,
        key: best.key, meter: best.meter, type: best.type } : null;
}
export function stage11VisibleWeaponVehicle(group) {
    let best = null, d2 = Infinity;
    for (const rig of groupRigs(group)) if (rig.active && rig.inView && riderAlive(rig)) {
        const dx = rig.placement.x - camera.position.x;
        const dz = rig.placement.z - camera.position.z;
        const q = dx * dx + dz * dz;
        if (q < d2) { d2 = q; best = rig; }
    }
    return best ? { id: best.id, key: best.key, meter: best.meter,
        type: best.type } : null;
}
// Live weapon vehicles standing at one route metre. The fabricator checkpoint
// at that metre reads this as part of its own gate condition, so a metre that
// carries vehicles cannot be opened by destroying the machines alone.
export function stage11WeaponVehiclesAliveAt(group, key) {
    let n = 0;
    for (const rig of groupRigs(group))
        if (rig.key === key && !rig.cleared && riderAlive(rig)) n++;
    return n;
}
export function stage11WeaponVehicleGroupCleared(group, key) {
    const list = groupRigs(group).filter(r => r.key === key);
    // Keep the combat camera wide through the authored blast sequence, then
    // release it while the last smoke puffs finish fading.
    return list.length > 0 && list.every(r => r.cleared
        && (!r.destroying || r.destructionT >= cfg().wreck.cameraHoldSec));
}
export const stage11WeaponVehiclesDebug = group => {
    const M = cfg().machineGun, H = cfg().homingMissile;
    const S = groupState(group), rigs = groupRigs(group);
    return {
        group, groups: [...groups.keys()], sharedModule: true,
        built: !!S.root, count: rigs.length,
        active: rigs.filter(r => r.active).length,
        cleared: S.vehiclesCleared,
        assetSource: 'stage7-roadVehicles', assetType: 'pickup',
        typeCounts: {
            machineGun: rigs.filter(r => r.type === 'machineGun').length,
            homingMissile: rigs.filter(r => r.type === 'homingMissile').length,
        },
        configOwned: true,
        activationRangeMeters: cfg().activationRangeMeters,
        engagementDelaySec: cfg().engagementDelaySec,
        asset: cfg().asset,
        hitReaction: {
            ...cfg().hitReaction,
            prebuiltPerVehicle: true, pointLights: 0,
            hits: S.vehicleHits,
            sparksPerVehicle: rigs[0]?.hitFx.sparks.length || 0,
            footprint: {
                source: 'stage7-pickup-dimensions', oriented: true,
                lengthUnits: STAGE11_DOUBLE_CABIN_METERS.length * CAMP_M,
                widthUnits: STAGE11_DOUBLE_CABIN_METERS.width * CAMP_M,
            },
        },
        wreck: {
            ...cfg().wreck,
            prebuiltPerVehicle: true, pointLights: 0,
            active: rigs.filter(r => r.destroying).length,
            blastsPerVehicle: rigs[0]?.wreckFx.blasts.length || 0,
            firesPerVehicle: rigs[0]?.wreckFx.fires.length || 0,
            smokePerVehicle: rigs[0]?.wreckFx.smoke.length || 0,
            sparksPerVehicle: rigs[0]?.wreckFx.sparks.length || 0,
            breakawaysPerVehicle: rigs[0]?.breakaways.length || 0,
        },
        checkpoints: cfg().checkpoints.map(c => ({
            meter: c.meter,
            weapons: c.vehicles.map(v => v.weapon),
            vehicles: c.vehicles.map(v => ({ ...v })),
        })),
        machineGun: {
            hp: M.hp, robotClass: M.robotClass,
            roundsPerBurst: M.roundsPerBurst, damage: M.damage,
            roundGapSec: M.roundGapSec, burstGapSec: M.burstGapSec,
            bulletSpeed: M.bulletSpeed, bulletLifeSec: M.bulletLifeSec,
            audioGapSec: M.audioGapSec,
            visualSource: 'shared-tank-train-bolt', aimMode: 'live-per-round',
            poolSize: mgPool.length,
            activeProjectiles: mgPool.filter(p => enemyBullets.includes(p.bullet)).length,
            shotsFired: S.shotsFired, completedBursts: S.completedBursts,
        },
        homingMissile: {
            hp: H.hp, robotClass: H.robotClass,
            poolSize: missiles.length, damage: H.damage,
            projectileHp: H.projectileHp, speed: H.speed,
            turnRadPerSec: H.turnRadPerSec, lifeSec: H.lifeSec,
            launchDelaySec: H.launchDelaySec, fireGapSec: H.fireGapSec,
            blastRadius: H.blastRadius, hitRadius: H.hitRadius,
            visualSource: 'combatGunship', steering: 'homing', prebuilt: true,
            active: missiles.filter(m => m.active).length, fired: S.missilesFired,
            missiles: missiles.map(m => ({
                active: m.active, x: m.mesh.position.x, z: m.mesh.position.z,
                dirx: m.dirx, dirz: m.dirz, hp: m.hp, life: m.life,
            })),
        },
        rigs: rigs.map(r => ({
            id: r.id, key: r.key, meter: r.meter, type: r.type,
            x: r.placement.x, z: r.placement.z, yaw: r.placement.yaw,
            lateral: r.placement.lateral, active: r.active,
            cleared: r.cleared, engaged: r.engaged, inView: r.inView,
            destroying: r.destroying, destructionT: r.destructionT,
            blastStage: r.blastStage, charred: r.charred,
            wreckFxVisible: r.wreckFx.group.visible,
            visibleFires: r.wreckFx.group.visible
                ? r.wreckFx.fires.filter(x => x.mesh.visible).length : 0,
            visibleSmoke: r.wreckFx.group.visible
                ? r.wreckFx.smoke.filter(x => x.mesh.visible).length : 0,
            visibleSparks: r.wreckFx.group.visible
                ? r.wreckFx.sparks.filter(x => x.mesh.visible).length : 0,
            breakaways: r.breakaways.length,
            landedParts: r.breakaways.filter(x => x.landed).length,
            breakawayPoseSum: r.breakaways.reduce((n, x) => n
                + Math.abs(x.o.position.x - x.px)
                + Math.abs(x.o.position.y - x.py)
                + Math.abs(x.o.position.z - x.pz)
                + Math.abs(x.o.rotation.x - x.rx)
                + Math.abs(x.o.rotation.y - x.ry)
                + Math.abs(x.o.rotation.z - x.rz), 0),
            bodyY: r.pickup.group.position.y,
            bodyPitch: r.pickup.group.rotation.x,
            bodyRoll: r.pickup.group.rotation.z,
            hitT: r.hitT, hitHudT: r.hitHudT, hitCount: r.hitCount,
            lastHitDamage: r.lastHitDamage,
            hitFxVisible: r.hitFx.group.visible,
            hitFlashVisible: r.hitFx.flash.visible,
            hitRingVisible: r.hitFx.ring.visible,
            hitSparksVisible: r.hitFx.sparks.filter(s => s.mesh.visible).length,
            hitHpBarVisible: r.hitFx.hpBar.visible,
            hitHpFraction: riderAlive(r)
                ? clamp(r.rider.hp / Math.max(1, r.rider.maxHp), 0, 1) : 0,
            viewT: r.viewT, fireReady: r.fireReady,
            riderAlive: riderAlive(r), doubleCabin: true,
            assetSource: r.pickup.group.userData.stage11AssetSource,
            assetType: r.pickup.group.userData.stage7VehicleType,
            hp: riderAlive(r) ? r.rider.hp : 0,
            maxHp: r.rider?.maxHp || cfg()[r.type].hp,
            configuredHp: cfg()[r.type].hp,
            robotClass: cfg()[r.type].robotClass,
            shotsFired: r.shotsFired, shotsInBurst: r.shotsInBurst,
            burstsCompleted: r.burstsCompleted, cooldownT: r.cooldownT,
            missilesFired: r.missilesFired,
        })),
    };
};
