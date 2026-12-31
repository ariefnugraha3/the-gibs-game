// ROBOT KELUAR DARI MESINNYA. Robot berdiri utuh di ruang cetak, pintu mesin
// terbuka, lalu ia berlari keluar dengan langkah aslinya sampai titik yang sama
// dan dalam waktu yang sama dengan lontaran lama. Dipakai semua stage bermesin.
import { robots } from '../core/state.js';
import { clamp } from '../utils/math.js';
import { openMachineDoor } from './spawnMachine.js';

const DECK = 1.75, BOOT = 0.26;   // tinggi lantai cetak; bagian waktu untuk menunggu pintu

export const EXIT_SEC = 0.9;       // untuk stage yang tak menyetel birthSec sendiri

// at = { x, z, y, yaw } letak mesin di dunia; target = { x, z, y? };
// wait = detik menunggu giliran di dalam (robot belum terlihat)
export function beginMachineExit(z, rig, at, target, sec, wait = 0) {
    const fx = Math.sin(at.yaw), fz = Math.cos(at.yaw), dx = target.x - at.x, dz = target.z - at.z;
    const side = clamp((dx * fz - dz * fx) / 13, -1, 1), half = rig.D / 2;
    const local = (l, f) => [at.x + fx * f + fz * l, at.z + fz * f - fx * l];
    const a = local(side * 1.2, -rig.D * 0.06), b = local(side * 1.9, half + 2.5);
    const gap = Math.hypot(target.x - b[0], target.z - b[1]), c = [b[0] + fx * gap * 0.4, b[1] + fz * gap * 0.4];
    const path = [[...a, 0]];
    let door = 0;
    const add = (x, zz) => { const p = path[path.length - 1]; path.push([x, zz, p[2] + Math.hypot(x - p[0], zz - p[1])]); };
    add(b[0], b[1]); door = path[1][2];
    for (let i = 1; i <= 8; i++) {
        const u = i / 8, v = 1 - u;
        add(v * v * b[0] + 2 * v * u * c[0] + u * u * target.x, v * v * b[1] + 2 * v * u * c[1] + u * u * target.z);
    }
    const base = z.scl || 1;
    z.state = 'idle'; z.machineBirth = true; z.birthRun = false; z.moving = false; z.aiming = false; z.invuln = true;
    z.mesh.scale.setScalar(base);
    z.mesh.rotation.y = at.yaw;
    const y = (at.y || 0) + DECK;
    z.baseY = z.groundY = y; z.mesh.position.set(a[0], y, a[1]);
    if (wait > 0) z.mesh.visible = false; else openMachineDoor(rig);
    return { z, rig, path, door, t: -wait, sec: Math.max(0.1, sec), s: 0, y0: at.y || 0, y1: target.y ?? (at.y || 0), speed: z.speed, target };
}

function release(b) {
    const z = b.z;
    z.mesh.visible = true;
    z.machineBirth = false; z.birthRun = false; z.invuln = false; z.speed = b.speed;
}

// Mengembalikan 'run' selama robot masih berlari keluar, 'done' saat ia bebas
// mengejar, 'dead' bila ia hancur di tengah jalan.
export function stepMachineExit(b, dt) {
    const z = b.z;
    if (robots.indexOf(z) < 0 || z.hp <= 0) { release(b); return 'dead'; }
    b.t += dt;
    if (b.t < 0) return 'run';
    z.mesh.visible = true;
    const k = Math.min(1, b.t / b.sec), u = clamp((k - BOOT) / (1 - BOOT), 0, 1);
    const all = b.path[b.path.length - 1][2], ramp = 0.3;
    // menambah laju lalu berlari tetap: ia tiba sambil berlari, bukan berhenti
    const s = all * (u < ramp ? u * u / (2 * ramp) : u - ramp / 2) / (1 - ramp / 2), ds = s - b.s;
    b.s = s;
    if (s < b.door) openMachineDoor(b.rig);
    let i = 1;
    while (i < b.path.length - 1 && b.path[i][2] < s) i++;
    const p = b.path[i - 1], q = b.path[i], f = clamp((s - p[2]) / (q[2] - p[2] || 1), 0, 1);
    const out = clamp((s - b.door * 0.62) / (b.door * 0.5), 0, 1);
    const y = b.y0 + DECK * (1 - out) + (b.y1 - b.y0) * clamp((s - b.door) / (all - b.door || 1), 0, 1);
    z.mesh.position.set(p[0] + (q[0] - p[0]) * f, y, p[1] + (q[1] - p[1]) * f);
    z.baseY = z.groundY = y;
    if (s > b.door * 0.55) z.invuln = false;
    if (ds > 1e-4) {
        z.birthRun = true;
        z.mesh.rotation.y = Math.atan2(q[0] - p[0], q[1] - p[1]);
        if (dt > 0) z.speed = Math.max(0.12, ds / dt / 60);
    }
    if (k < 1) return 'run';
    release(b);
    z.mesh.position.set(b.target.x, b.y1, b.target.z);
    z.baseY = z.groundY = b.y1;
    z.state = 'chasing'; z.moving = false; z.aiming = false;
    return 'done';
}
