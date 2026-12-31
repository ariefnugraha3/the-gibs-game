// tabel bahan: warna, pijar, kilap dan lapis tekstur tiap material disimpan di
// satu tekstur kecil. geometri statis dari banyak material bisa disatukan jadi
// satu draw call; tiap titik cukup membawa nomor barisnya.
import { surfaceOf, layersOf } from './gfx.js';

const PER = 32, W = PER * 4;
export const lookTex = { value: null };
const rows = new WeakMap(), mats = [], hot = [];
let data = null, cap = 0, turn = 0;

function grow(n) {
    let rowsN = cap ? cap / PER : 16;
    while (rowsN * PER < n) rowsN *= 2;
    const d = new Float32Array(W * rowsN * 4);
    if (data) d.set(data);
    data = d; cap = rowsN * PER;
    if (lookTex.value) lookTex.value.dispose();
    const t = new THREE.DataTexture(d, W, rowsN, THREE.RGBAFormat, THREE.FloatType);
    t.needsUpdate = true;
    lookTex.value = t;
}

// tiga texel per bahan: warna+opasitas, pijar+(kilap,logam), lapis+aus+kotor
export function writeLook(out, k, m) {
    const basic = m.isMeshBasicMaterial, c = m.color, e = m.emissive;
    const ei = m.emissiveIntensity === undefined ? 1 : m.emissiveIntensity;
    const bk = (m.toneMapped === false ? 1.15 : 0.6) * (m.transparent ? 1 : m.opacity);
    let ch = false;
    const put = (i, v) => { v = Math.fround(v); if (out[i] !== v) { out[i] = v; ch = true; } };
    put(k, basic ? 0 : c.r); put(k + 1, basic ? 0 : c.g); put(k + 2, basic ? 0 : c.b); put(k + 3, m.transparent ? m.opacity : 1);
    put(k + 4, basic ? c.r * bk : e ? e.r * ei : 0);
    put(k + 5, basic ? c.g * bk : e ? e.g * ei : 0);
    put(k + 6, basic ? c.b * bk : e ? e.b * ei : 0);
    return ch;
}
const fixed = new WeakMap();
export function writeSurf(out, k, m) {
    let v = fixed.get(m);
    if (!v) {
        const q = surfaceOf(m), l = layersOf(m);
        v = [Math.min(0.98, q[0]) + Math.min(9, Math.round(q[1] * 10)), l[0], l[1], q[2], q[3]];
        fixed.set(m, v);
    }
    out[k + 7] = m.isMeshBasicMaterial ? 0.2 : v[0];
    for (let i = 0; i < 4; i++) out[k + 8 + i] = v[i + 1];
}

export function lookRow(m) {
    let i = rows.get(m);
    if (i !== undefined) return i;
    i = mats.length;
    if (i >= cap) grow(i + 1);
    mats.push(m); rows.set(m, i);
    writeSurf(data, i * 16, m); writeLook(data, i * 16, m);
    data[i * 16 + 12] = m.userData.ride || 0;
    lookTex.value.needsUpdate = true;
    return i;
}

// material yang pernah berubah dicek tiap frame, sisanya bergiliran
const SLICE = 24;
export function syncLooks() {
    if (!data) return;
    let ch = false;
    for (let i = 0; i < hot.length; i++) if (writeLook(data, hot[i] * 16, mats[hot[i]])) ch = true;
    turn = (turn + 1) % SLICE;
    for (let i = turn; i < mats.length; i += SLICE) if (writeLook(data, i * 16, mats[i])) { ch = true; hot.push(i); }
    if (ch) lookTex.value.needsUpdate = true;
}

export function packable(m, any = false) {
    if (!m || Array.isArray(m) || m.map || m.normalMap || m.emissiveMap || m.alphaMap || m.vertexColors) return false;
    if ((m.transparent && !any) || m.wireframe || m.depthTest === false || m.depthWrite === false) return false;
    if (m.polygonOffset || m.fog === false || m.alphaTest > 0 || m.side === 1) return false;
    if (m.blending !== undefined && m.blending !== THREE.NormalBlending) return false;
    return !!(m.isMeshLambertMaterial || m.isMeshPhongMaterial || m.isMeshStandardMaterial || m.isMeshBasicMaterial);
}

export function packMaterial(side) {
    const m = new THREE.MeshLambertMaterial({ color: 0xffffff, side });
    m.userData.pack = 1;
    return m;
}
export const lookDebug = () => ({ rows: mats.length, cap, hot: hot.length });
