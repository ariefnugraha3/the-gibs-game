// daftar gambar per frame. renderer three menelusuri seluruh anak scene tiap
// frame (matriks, frustum, bayangan); di sini daftar anaknya ditukar sementara
// dengan yang terlihat saja, lalu dikembalikan begitu frame selesai digambar.
// yang bayangannya masih jatuh ke layar tetap ikut. murni visual.

const pl = new Float64Array(24);
const sun = { x: 0, y: -1, z: 0, ground: 0, on: false };
const MAX_SWEEP = 240, MIN_KIDS = 8;
const undo = [], pool = [];
let used = 0, culled = 0, kept = 0, sunRef = null, off = false;
let _pm = null, _inv = null, _rel = null, _v = null, _q = null;

export const setViewSun = (l) => { sunRef = l; };
export const setViewCull = (on) => { off = !on; };
export const viewDebug = () => ({ culled, kept, lists: used });

function seen(x, y, z, r) {
    let L = 0;
    if (sun.on) L = Math.min(MAX_SWEEP, Math.max(0, (y + r - sun.ground) / -sun.y));
    for (let i = 0; i < 24; i += 4) {
        const d = pl[i] * x + pl[i + 1] * y + pl[i + 2] * z + pl[i + 3];
        if (d >= -r) continue;
        const k = pl[i] * sun.x + pl[i + 1] * sun.y + pl[i + 2] * sun.z;
        if (k <= 0 || d + k * L < -r) return false;
    }
    return true;
}

// bola batas sebuah grup terhadap titik asalnya; r tak hingga = jangan dipangkas
function measure(o) {
    const v = { n: o.children.length, x: 0, y: 0, z: 0, far: Infinity, r: Infinity, q: [], s: [] };
    const rec = o.userData.rigBatchRec;
    if (rec) {
        const b = rec.geo.boundingSphere;
        if (rec.cull && b) { v.r = v.far = b.center.length() + b.radius; v.spin = true; }
        return v;
    }
    o.updateWorldMatrix(true, true);
    _inv.copy(o.matrixWorld).invert();
    let x0 = Infinity, y0 = Infinity, z0 = Infinity, x1 = -Infinity, y1 = -Infinity, z1 = -Infinity, ok = true;
    o.traverse(c => {
        if (!ok) return;
        if (c.isPoints || c.isInstancedMesh || c.isSkinnedMesh || (c.isLight && c.layers.mask === 1)) { ok = false; return; }
        if (!c.isMesh && !c.isLine && !c.isSprite) return;
        if (!c.frustumCulled) { ok = false; return; }
        const g = c.geometry;
        if (!g.boundingSphere) g.computeBoundingSphere();
        _rel.multiplyMatrices(_inv, c.matrixWorld);
        _v.copy(g.boundingSphere.center).applyMatrix4(_rel);
        const r = g.boundingSphere.radius * _rel.getMaxScaleOnAxis();
        x0 = Math.min(x0, _v.x - r); y0 = Math.min(y0, _v.y - r); z0 = Math.min(z0, _v.z - r);
        x1 = Math.max(x1, _v.x + r); y1 = Math.max(y1, _v.y + r); z1 = Math.max(z1, _v.z + r);
    });
    if (!ok || !(x1 >= x0)) return v;
    const q = o.quaternion, s = o.scale;
    _v.set((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
    const len = _v.length();
    v.r = Math.hypot(x1 - x0, y1 - y0, z1 - z0) / 2 * 1.08 + 3;
    v.far = len + v.r;
    _v.multiply(s).applyQuaternion(q);
    v.x = _v.x; v.y = _v.y; v.z = _v.z;
    v.r *= Math.max(Math.abs(s.x), Math.abs(s.y), Math.abs(s.z));
    v.q = [q.x, q.y, q.z, q.w]; v.s = [s.x, s.y, s.z];
    return v;
}

function groupSeen(o, ox, oy, oz) {
    let v = o._vs;
    if (!v || v.n !== o.children.length) v = o._vs = measure(o);
    if (v.r === Infinity) return true;
    const p = o.position, s = o.scale, q = o.quaternion;
    if (!v.spin && v.s[0] === s.x && v.s[1] === s.y && v.s[2] === s.z
        && v.q[0] === q.x && v.q[1] === q.y && v.q[2] === q.z && v.q[3] === q.w)
        return seen(p.x + ox + v.x, p.y + oy + v.y, p.z + oz + v.z, v.r);
    return seen(p.x + ox, p.y + oy, p.z + oz, v.far * Math.max(Math.abs(s.x), Math.abs(s.y), Math.abs(s.z)));
}

// ----- sebaran ribuan benda (pohon, semak): hanya yang terlihat disalin ke
// awal buffer instans, jadi satu draw call tetap satu draw call -----
export function markScatter(mesh) {
    if (mesh && mesh.isInstancedMesh && mesh.instanceMatrix && mesh.instanceMatrix.array && mesh.parent) {
        mesh.userData.scatter = true;
        mesh.parent.userData.scatterBox = true;
    }
    return mesh;
}

function scatterSeen(m, ox, oy, oz) {
    let s = m.userData.scatter;
    if (s === true) {
        const n = m.count, a = m.instanceMatrix.array, g = m.geometry;
        if (!g.boundingSphere) g.computeBoundingSphere();
        const c = g.boundingSphere, b = new Float32Array(n * 4);
        for (let i = 0; i < n; i++) {
            _rel.fromArray(a, i * 16);
            _v.copy(c.center).applyMatrix4(_rel);
            b[i * 4] = _v.x; b[i * 4 + 1] = _v.y; b[i * 4 + 2] = _v.z; b[i * 4 + 3] = c.radius * _rel.getMaxScaleOnAxis();
        }
        s = m.userData.scatter = { n, b, all: a.slice(0, n * 16), key: -1, col: m.instanceColor ? m.instanceColor.array.slice(0, n * 3) : null, on: new Uint32Array(n) };
        m.frustumCulled = false;
        m.instanceMatrix.usage = 35048;
        if (m.instanceColor) m.instanceColor.usage = 35048;
    }
    let k = 0, key = 7;
    for (let i = 0; i < s.n; i++) {
        const j = i * 4;
        if (seen(s.b[j] + ox, s.b[j + 1] + oy, s.b[j + 2] + oz, s.b[j + 3])) { s.on[k++] = i; key = (Math.imul(key, 31) + i) | 0; }
    }
    if (key !== s.key) {
        s.key = key;
        const a = m.instanceMatrix.array;
        for (let i = 0; i < k; i++) { const f = s.on[i] * 16; for (let j = 0; j < 16; j++) a[i * 16 + j] = s.all[f + j]; }
        m.instanceMatrix.updateRange.count = Math.max(1, k) * 16;
        m.instanceMatrix.needsUpdate = true;
        if (s.col) {
            const c = m.instanceColor.array;
            for (let i = 0; i < k; i++) { const f = s.on[i] * 3; c[i * 3] = s.col[f]; c[i * 3 + 1] = s.col[f + 1]; c[i * 3 + 2] = s.col[f + 2]; }
            m.instanceColor.updateRange.count = Math.max(1, k) * 3;
            m.instanceColor.needsUpdate = true;
        }
        m.count = k;
    }
    return k > 0;
}

const NONE = [];
function visit(node) {
    // matriks wadah sendiri dulu; bila berubah, anak yang terpangkas ditandai
    // supaya dihitung ulang saat muncul lagi
    const ch = node.children;
    node.children = NONE; node.updateMatrixWorld(false); node.children = ch;
    const e = node.matrixWorld.elements;
    let mw = node._mw;
    if (!mw) { mw = node._mw = new Float64Array(17); mw[16] = 1; }
    for (let i = 0; i < 16; i++) if (mw[i] !== e[i]) { for (let j = 0; j < 16; j++) mw[j] = e[j]; mw[16]++; break; }
    const ver = mw[16], ox = e[12], oy = e[13], oz = e[14];
    const flat = e[0] === 1 && e[5] === 1 && e[10] === 1 && !e[1] && !e[2] && !e[4] && !e[6] && !e[8] && !e[9];
    const out = pool[used] || (pool[used] = []);
    used++;
    let n = 0;
    for (let i = 0, l = ch.length; i < l; i++) {
        const c = ch[i];
        if (!c.visible) continue;
        if (c._cv !== ver) { c._cv = ver; c.matrixWorldNeedsUpdate = true; }
        if (flat) {
            const u = c.userData;
            if (u.rigRoot || u.weld) { if (!groupSeen(c, ox, oy, oz)) { culled++; continue; } }
            else if (u.scatter) { if (!scatterSeen(c, ox, oy, oz)) { culled++; continue; } }
            else if ((c.children.length >= MIN_KIDS || u.scatterBox) && !c.isCamera && !c.isMesh) visit(c);
            else if (!c.matrixAutoUpdate && c.isMesh && !c.isInstancedMesh && c.frustumCulled && c.children.length === 0) {
                const g = c.geometry, m = c.matrix.elements;
                if (m[0] === 1 && m[5] === 1 && m[10] === 1 && !m[1] && !m[2]) {
                    if (!g.boundingSphere) g.computeBoundingSphere();
                    const b = g.boundingSphere, p = b.center;
                    if (!seen(p.x + m[12] + ox, p.y + m[13] + oy, p.z + m[14] + oz, b.radius)) { culled++; continue; }
                }
            }
        }
        out[n++] = c;
    }
    out.length = n; kept += n;
    undo.push(node, ch);
    node.children = out;
}

export function beginView(scene, cam) {
    if (off || typeof THREE.Matrix4 !== 'function') return;
    if (!_pm) {
        _pm = new THREE.Matrix4(); _inv = new THREE.Matrix4(); _rel = new THREE.Matrix4();
        _v = new THREE.Vector3(); _q = new THREE.Quaternion();
    }
    cam.updateMatrixWorld();
    const e = _pm.multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse).elements;
    for (let i = 0; i < 6; i++) {
        const a = i >> 1, s = i & 1 ? -1 : 1, k = i * 4;
        const x = e[3] + s * e[a], y = e[7] + s * e[4 + a], z = e[11] + s * e[8 + a], w = e[15] + s * e[12 + a];
        const q = 1 / Math.hypot(x, y, z);
        pl[k] = x * q; pl[k + 1] = y * q; pl[k + 2] = z * q; pl[k + 3] = w * q;
    }
    sun.on = false;
    if (sunRef && sunRef.castShadow) {
        const a = sunRef.position, b = sunRef.target.position;
        const dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z, q = 1 / (Math.hypot(dx, dy, dz) || 1);
        sun.x = dx * q; sun.y = dy * q; sun.z = dz * q;
        sun.on = sun.y < -0.05;
    }
    used = culled = kept = 0;
    visit(scene);
}

export function endView() {
    for (let i = undo.length - 2; i >= 0; i -= 2) undo[i].children = undo[i + 1];
    undo.length = 0;
}
export const setViewGround = (y) => { sun.ground = y; };
