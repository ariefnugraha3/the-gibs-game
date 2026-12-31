// gedung bertingkat bersama: lobi kaca, kolom, pembatas lantai, balkon, tembok
// tepi atap, dan isi atap. satu gedung = daftar balok (peran, ukuran, posisi)
// sehingga bisa dipasang sebagai mesh biasa atau diisikan ke satu InstancedMesh.
// THREE global (CDN r128). murni dekor: tanpa blocker, nav, atau lampu.

import { gfxReady } from '../core/gfx.js';
import { PAL, skin } from '../world/palette.js';

export const FLOOR = 21, BAY = 17;   // sama dengan pembagi jendela di core/gfx.js

const hash = (n) => { const s = Math.sin(n * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s); };
export const towerRnd = (seed) => { let k = 0; return () => hash(seed * 91.7 + (++k) * 13.37); };

// p(peran, lebar, tinggi, dalam, x, yBawah, z)
function rim(p, w, d, y, x, z, h = 4.4, t = 1.8) {
    for (const s of [-1, 1]) {
        p('trim', w + 1.6, h, t, x, y, z + s * (d / 2 - t / 2 + 0.8));
        p('trim', t, h, d - t * 2 + 1.6, x + s * (w / 2 - t / 2 + 0.8), y, z);
    }
    p('deck', w - 1.4, 0.7, d - 1.4, x, y, z);
}

function acUnit(p, x, y, z, s = 1) {
    p('metal', 6.4 * s, 4.2 * s, 5 * s, x, y + 0.8, z);
    p('dark', 4 * s, 0.4, 3.8 * s, x, y + 0.8 + 4.2 * s, z);
}

function roofKit(p, r, w, d, y, x, z, full) {
    const bw = Math.min(20, w * 0.36), bd = Math.min(18, d * 0.38), sx = r() < 0.5 ? -1 : 1, sz = r() < 0.5 ? -1 : 1;
    const bx = x + sx * (w / 2 - bw / 2 - 5), bz = z + sz * (d / 2 - bd / 2 - 5);
    p('plain', bw, 11, bd, bx, y, bz);
    p('trim', bw + 2, 1.4, bd + 2, bx, y + 11, bz);
    p('dark', 5, 8, 0.5, bx, y, bz - sz * (bd / 2 + 0.2));
    if (!full) return;
    const n = Math.max(1, Math.min(4, Math.floor((w - bw - 14) / 9)));
    for (let i = 0; i < n; i++) acUnit(p, x - sx * (w / 2 - 8 - i * 9), y + 0.7, z + sz * (d / 2 - 8));
    p('tank', 8, 9, 8, x - sx * (w / 2 - 10), y + 3, z - sz * (d / 2 - 10));
    p('metal', 9, 2.4, 9, x - sx * (w / 2 - 10), y + 0.7, z - sz * (d / 2 - 10));
    p('metal', w * 0.42, 1, 1, x, y + 1.4, z - sz * (d / 2 - 5));
}

// muka jalan lantai dasar: kaca mundur di antara kolom, tangga masuk, kanopi
function lobby(p, w, d, h, front, lod) {
    p('shop', w - 5, h, d - 5, 0, 0, 0);
    const nx = Math.max(2, Math.round(w / 19)), nz = Math.max(2, Math.round(d / 19));
    for (let i = 0; i <= nx; i++) for (const s of [-1, 1]) p('trim', 3.4, h, 3.4, -w / 2 + 1.7 + (w - 3.4) * i / nx, 0, s * (d / 2 - 1.7));
    if (lod) for (let i = 1; i < nz; i++) for (const s of [-1, 1]) p('trim', 3.4, h, 3.4, s * (w / 2 - 1.7), 0, -d / 2 + 1.7 + (d - 3.4) * i / nz);
    p('trim', w - 3, 2.2, d - 3, 0, 0, 0);
    if (!lod) return;
    p('trim', w * 0.34, 1.6, 9, 0, h * 0.66, front * (d / 2 + 4));
    p('trim', w * 0.38, 1.2, 8, 0, 0, front * (d / 2 + 3.5));
}

// satu tingkat badan: dinding berjendela + tiang sudut + pilaster + garis lantai
function shaft(p, w, d, y, floors, glass, lod, x = 0, z = 0) {
    const h = floors * FLOOR;
    p(glass ? 'glass' : 'wall', w, h, d, x, y, z);
    for (const a of [-1, 1]) for (const b of [-1, 1]) p('trim', 3.6, h, 3.6, x + a * (w / 2 - 1.2), y, z + b * (d / 2 - 1.2));
    const step = glass ? 1 : lod ? 2 : 3;
    for (let k = step; k < floors; k += step) p('trim', w + 1.8, glass ? 3 : 1.4, d + 1.8, x, y + k * FLOOR - 0.7, z);
    if (!lod) return h;
    const nx = Math.max(1, Math.round(w / BAY)), nz = Math.max(1, Math.round(d / BAY)), every = glass ? 1 : 2;
    for (let i = every; i < nx; i += every) for (const s of [-1, 1]) p('trim', 1.5, h, 1.3, x - w / 2 + w * i / nx, y, z + s * (d / 2 + 0.3));
    for (let i = every; i < nz; i += every) for (const s of [-1, 1]) p('trim', 1.3, h, 1.5, x + s * (w / 2 + 0.3), y, z - d / 2 + d * i / nz);
    return h;
}

function balconies(p, r, w, d, y, floors) {
    const nx = Math.max(1, Math.round(w / BAY)), bw = w / nx;
    for (let i = 0; i < nx; i++) {
        if (nx > 2 && i % 2 === 1) continue;
        const cx = -w / 2 + bw * (i + 0.5);
        for (let k = 0; k < floors; k++) for (const s of [-1, 1]) {
            const yy = y + k * FLOOR + 2.4;
            p('trim', bw * 0.92, 1.1, 5.4, cx, yy, s * (d / 2 + 2.7));
            p('rail', bw * 0.92, 5, 0.6, cx, yy + 1.1, s * (d / 2 + 5));
            if (r() < 0.35) p('metal', 4.4, 3.2, 2.2, cx + bw * 0.2, yy + 1.1, s * (d / 2 + 1.6));
        }
    }
}

// spek: {w, d, h, style: office|glass|flat, seed, front: +1/-1 (sisi jalan), lod}
// mengembalikan daftar {r, w, h, d, x, y (tengah), z} dan tinggi dinding `top`
export function towerParts(o) {
    const out = [], r = towerRnd(o.seed || 1), lod = o.lod === undefined ? 1 : o.lod;
    const p = (role, w, h, d, x, y, z) => out.push({ r: role, w, h, d, x, y: y + h / 2, z });
    const style = o.style || 'office', front = o.front || 1, base = 22;
    const floors = Math.max(1, Math.round((o.h - base - 2.6) / FLOOR));
    lobby(p, o.w, o.d, base, front, lod);
    p('trim', o.w + 3, 2.6, o.d + 3, 0, base, 0);
    let y = base + 2.6;
    const split = style !== 'flat' && floors >= 5 && Math.min(o.w, o.d) > 38;
    const low = split ? Math.ceil(floors * (0.4 + r() * 0.25)) : floors;
    y += shaft(p, o.w, o.d, y, low, style === 'glass', lod);
    if (style === 'flat' && lod) balconies(p, r, o.w, o.d, base + 2.6, low);
    if (split) {
        const k = 0.72 + r() * 0.1, w2 = o.w * k, d2 = o.d * k, ox = (o.w - w2) * 0.5 * (r() < 0.5 ? -1 : 1) * 0.8;
        rim(p, o.w, o.d, y, 0, 0, 3.6);
        const y2 = y;
        y += shaft(p, w2, d2, y2, floors - low, style === 'glass', lod, ox, 0);
        rim(p, w2, d2, y, ox, 0);
        roofKit(p, r, w2, d2, y, ox, 0, lod);
        if (lod) { p('metal', 1, 26, 1, ox, y + 0.7, 0); p('beacon', 1.8, 1.8, 1.8, ox, y + 26.7, 0); }
    } else {
        rim(p, o.w, o.d, y, 0, 0);
        roofKit(p, r, o.w, o.d, y, 0, 0, lod);
    }
    out.top = y;
    return out;
}

// ruko: deret petak bertingkat, tiap petak pintu gulung, kanopi, dan papan polos
export function shopParts(o) {
    const out = [], r = towerRnd(o.seed || 1), f = o.front || 1;
    const p = (role, w, h, d, x, y, z) => out.push({ r: role, w, h, d, x, y: y + h / 2, z });
    const n = Math.max(1, Math.round(o.w / 20)), u = o.w / n, G = 15;
    const floors = Math.max(1, Math.round((o.h - G) / FLOOR)), H = G + floors * FLOOR;
    p('plain', o.w, G, o.d - 2, 0, 0, -f);
    p('wall', o.w, H - G, o.d, 0, G, 0);
    for (let k = 1; k <= floors; k++) if (k < floors) p('trim', o.w + 1, 1.2, o.d + 1, 0, G + k * FLOOR - 0.6, 0);
    for (let i = 0; i <= n; i++) p('trim', 2, H + 5, o.d + 2.4, -o.w / 2 + u * i, 0, 0);
    for (let i = 0; i < n; i++) {
        const cx = -o.w / 2 + u * (i + 0.5), z = f * (o.d / 2);
        const open = r() < 0.3;
        p(open ? 'shop' : 'shutter', u - 4.5, 10.4, 0.8, cx, 0.4, z - f * 0.7);
        p('dark', u - 4, 1.6, 1.6, cx, 10.8, z - f * 0.4);
        p('awning' + (i % 2), u - 2.4, 0.9, 8, cx, 12.6, z + f * 4);
        p('awning' + (i % 2), u - 2.4, 2, 0.5, cx, 11, z + f * 8);
        p('sign' + (i % 2), u - 5, 4.6, 1, cx, 15.4, z + f * 0.7);
        if (r() < 0.6) acUnit(p, cx + u * 0.2, H - FLOOR * 0.96, z + f * 1.4, 0.62);
    }
    p('trim', o.w + 1.4, 5.4, 1.8, 0, H, f * (o.d / 2 - 0.4));
    p('trim', o.w + 1.4, 3, 1.8, 0, H, -f * (o.d / 2 - 0.4));
    p('deck', o.w - 0.6, 0.7, o.d - 1, 0, H, 0);
    for (let i = 0; i < n; i++) {
        const cx = -o.w / 2 + u * (i + 0.5), t = r();
        if (t < 0.45) { p('metal', 7, 3, 7, cx, H + 0.7, -f * o.d * 0.2); p('tank', 6.6, 7.4, 6.6, cx, H + 3.7, -f * o.d * 0.2); }
        else if (t < 0.8) { p('plain', u * 0.6, 9, o.d * 0.3, cx, H, -f * o.d * 0.24); p('roof', u * 0.72, 1, o.d * 0.38, cx, H + 9, -f * o.d * 0.24); }
        else acUnit(p, cx, H + 0.7, f * o.d * 0.1);
    }
    out.top = H;
    return out;
}

// bahan tiap peran. `wall` warna dinding; `map` tekstur jendela lama bila tanpa webgl2
const shared = {};
const keep = (k, make) => shared[k] || (shared[k] = make());
const lam = (color, extra) => new THREE.MeshLambertMaterial({ color, ...extra });
const mixHex = (a, b, k) => [16, 8, 0].reduce((s, q) => s | (Math.round(((a >> q) & 255) * (1 - k) + ((b >> q) & 255) * k) << q), 0);
export function towerMats(wall, { map, awning = [PAL.hazard, PAL.panel], lit = 0.3 } = {}) {
    const M = {
        wall: gfxReady() || !map ? skin(lam(wall), 'facade', [0.3, 0, lit, 0.6]) : lam(wall, { map }),
        plain: skin(lam(wall), 'plaster', [0.26, 0, 0.3, 0.6]),
        trim: skin(lam(mixHex(wall, PAL.white, 0.34)), 'concrete', [0.28, 0, 0.4, 0.55]),
        glass: keep('glass', () => skin(lam(PAL.screenBg), 'window', [0.92, 0.1, 0, 0.2])),
        shop: keep('shop', () => skin(lam(PAL.screenBg, { emissive: 0xffd9a0, emissiveIntensity: 0.34 }), 'window', [0.9, 0.1, 0, 0.2])),
        deck: keep('deck', () => skin(lam(mixHex(PAL.gunmetal, PAL.concrete, 0.45)), 'concrete', [0.26, 0, 0.1, 0.8])),
        metal: keep('metal', () => skin(lam(PAL.steel), 'steel', [0.5, 0.5, 0.4, 0.6])),
        dark: keep('dark', () => skin(lam(PAL.ink), 'paint', [0.4, 0.2, 0.2, 0.5])),
        shutter: keep('shutter', () => skin(lam(mixHex(PAL.steel, PAL.white, 0.25)), 'corrugated', [0.45, 0.4, 0.3, 0.7])),
        rail: keep('rail', () => skin(lam(PAL.gunmetal), 'panel', [0.45, 0.3, 0.3, 0.5])),
        tank: keep('tank', () => skin(lam(mixHex(PAL.amber, PAL.hazard, 0.45)), 'paint', [0.5, 0, 0.3, 0.6])),
        roof: keep('roof', () => skin(lam(PAL.hazard), 'roof')),
        beacon: keep('beacon', () => skin(lam(PAL.hazard, { emissive: PAL.hazard, emissiveIntensity: 0.9 }), -1)),
    };
    awning.forEach((c, i) => {
        M['awning' + i] = keep('awn' + c, () => skin(lam(c), 'corrugated', [0.34, 0.1, 0.3, 0.6]));
        M['sign' + i] = keep('sign' + c, () => skin(lam(mixHex(c, PAL.white, 0.5)), 'paint', [0.4, 0, 0.3, 0.5]));
    });
    return M;
}

const CAST = { wall: 1, glass: 1, plain: 1, tank: 1, shop: 1 };
export function raiseParts(g, parts, M) {
    for (const q of parts) {
        const geo = q.r === 'tank' ? new THREE.CylinderGeometry(q.w / 2, q.w / 2, q.h, 12) : new THREE.BoxGeometry(q.w, q.h, q.d);
        const m = new THREE.Mesh(geo, M[q.r]);
        m.position.set(q.x, q.y, q.z);
        m.castShadow = !!CAST[q.r]; m.receiveShadow = true;
        g.add(m);
    }
    return parts.top;
}

// daftar {x,z,w,d,h,ry,rz,color} -> balok-balok bagiannya, untuk satu InstancedMesh.
// `near(b)` false = cukup satu balok polos (gedung yang tidak pernah terlihat kamera)
const TONE = { trim: [PAL.white, 0.2], deck: [PAL.gunmetal, 0.6], metal: [PAL.steel, 0.8], dark: [PAL.ink, 0.9], tank: [PAL.hazard, 0.5], shop: [PAL.ink, 0.6], beacon: [PAL.hazard, 1] };
export function towerBoxes(list, near) {
    const out = [];
    list.forEach((b, i) => {
        if (near && !near(b)) { out.push(b); return; }
        const parts = towerParts({ w: b.w, d: b.d, h: b.h, seed: i + 1, lod: 0 });
        for (const q of parts) {
            const t = TONE[q.r];
            out.push({ ...b, w: q.w, h: q.h, d: q.d, part: [q.x, q.y - b.h / 2, q.z], pivot: b.h / 2, color: t ? mixHex(b.color, t[0], t[1]) : b.color });
        }
    });
    return out;
}
