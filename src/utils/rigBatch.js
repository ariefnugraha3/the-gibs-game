// penggabung rig bergerak: seluruh bagian kaku sebuah rig digambar sebagai satu
// SkinnedMesh. tiap mesh asli tetap di scene graph (pivot, tes, gore, visibilitas
// dan warna materialnya tetap berlaku) tetapi tidak digambar sendiri.
// tekstur tulang memuat matriks per tulang + warna/emisif per material.

import { surfaceOf, gfxReady } from '../core/gfx.js';

const HIDDEN_LAYER = 30;
const geoCache = new Map();
let shared = null;
const live = new Set();
const cull = { x: 0, z: 0, r: Infinity };
export const setRigCull = (x, z, r) => { cull.x = x; cull.z = z; cull.r = r; };

function sharedMats() {
    if (shared) return shared;
    const mk = (transparent, side) => {
        const m = new THREE.MeshLambertMaterial({ color: 0xffffff, transparent, side });
        m.skinning = true;
        m.defines = { GFX_RIG: '' };
        m.userData.surf = [0.5, 0.4, 0.75, 0.5];
        m.dispose = () => { };
        return m;
    };
    shared = {
        solid: mk(false, THREE.FrontSide), fade: mk(true, THREE.FrontSide),
        solid2: mk(false, THREE.DoubleSide), fade2: mk(true, THREE.DoubleSide),
    };
    return shared;
}

export function canBatchRig() {
    return typeof THREE !== 'undefined' && typeof THREE.SkinnedMesh === 'function'
        && typeof THREE.Skeleton === 'function' && gfxReady();
}

function eligible(o, opts) {
    if (!o.isMesh || o.isInstancedMesh || o.isSkinnedMesh || o.userData.noBatch || o.userData.batched) return false;
    const m = o.material;
    if (!m || Array.isArray(m) || m.map || m.normalMap || m.emissiveMap || m.alphaMap || m.vertexColors) return false;
    if (m.transparent || m.wireframe || m.depthTest === false || m.depthWrite === false) return false;
    if (m.blending !== undefined && m.blending !== THREE.NormalBlending) return false;
    if (!(m.isMeshLambertMaterial || m.isMeshPhongMaterial || m.isMeshStandardMaterial || m.isMeshBasicMaterial)) return false;
    if (!o.geometry || !o.geometry.attributes || !o.geometry.attributes.position || !o.geometry.attributes.normal) return false;
    return !(opts.skip && opts.skip(o));
}

// mesh -> geometri gabungan. skinIndex.x = tulang, skinIndex.y = slot tampilan.
function mergeParts(parts, bone, look, bake) {
    let n = 0, ni = 0;
    const src = parts.map(o => {
        let g = o.geometry;
        if (o.material.flatShading && g.index) { g = g.toNonIndexed(); g.computeVertexNormals(); }
        n += g.attributes.position.count;
        ni += g.index ? g.index.count : g.attributes.position.count;
        return g;
    });
    const pos = new Float32Array(n * 3), nor = new Float32Array(n * 3), uv = new Float32Array(n * 2);
    const si = new Uint16Array(n * 4), sw = new Uint8Array(n * 4);
    const idx = n > 65535 ? new Uint32Array(ni) : new Uint16Array(ni);
    const P = new THREE.Vector3(), Q = new THREE.Vector3(), nm = new THREE.Matrix3();
    let v = 0, k = 0;
    src.forEach((g, b) => {
        const o = parts[b];
        const p = g.attributes.position, q = g.attributes.normal, t = g.attributes.uv, c = p.count;
        if (bake) nm.getNormalMatrix(o.matrix);
        for (let i = 0; i < c; i++) {
            P.set(p.getX(i), p.getY(i), p.getZ(i)); Q.set(q.getX(i), q.getY(i), q.getZ(i));
            if (bake) { P.applyMatrix4(o.matrix); Q.applyMatrix3(nm).normalize(); }
            const j = (v + i) * 3;
            pos[j] = P.x; pos[j + 1] = P.y; pos[j + 2] = P.z;
            nor[j] = Q.x; nor[j + 1] = Q.y; nor[j + 2] = Q.z;
            if (t) { uv[(v + i) * 2] = t.getX(i); uv[(v + i) * 2 + 1] = t.getY(i); }
            si[(v + i) * 4] = bone[b]; si[(v + i) * 4 + 1] = look[b]; sw[(v + i) * 4] = 255;
        }
        const flip = bake && o.matrix.determinant() < 0;
        const m = g.index ? g.index.count : c;
        for (let i = 0; i < m; i++) {
            const r = flip ? i - i % 3 + (2 - i % 3) : i;
            idx[k++] = (g.index ? g.index.getX(r) : r) + v;
        }
        v += c;
        if (g !== o.geometry) g.dispose();
    });
    const out = new THREE.BufferGeometry();
    out.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    out.setAttribute('normal', new THREE.BufferAttribute(nor, 3));
    out.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
    out.setAttribute('skinIndex', new THREE.BufferAttribute(si, 4));
    out.setAttribute('skinWeight', new THREE.BufferAttribute(sw, 4, true));
    out.setIndex(new THREE.BufferAttribute(idx, 1));
    return out;
}

const surfPack = new WeakMap();
function packSurf(m) {
    let v = surfPack.get(m);
    if (v === undefined) {
        const q = surfaceOf(m);
        v = Math.min(0.98, q[0]) + Math.min(9, Math.round(q[1] * 10));
        surfPack.set(m, v);
    }
    return v;
}

let _inv = null, _m = null, _box = null, _b2 = null;
const hiddenUpTo = (o, root) => { for (let q = o; q && q !== root; q = q.parent) if (!q.visible) return true; return false; };

// opts:
//   key    geometri dibagi antar rig identik
//   rigid  mesh diam terhadap induk grupnya: transform dipanggang, tulang = grup
//   ghost  (hanya bersama rigid) mesh asli dilepas dari `children` supaya renderer
//          tidak menelusurinya; `expose()` memasangnya kembali sebelum rig dibongkar
//   skip(mesh), margin, cull, cast, receive, far
export function batchRig(root, opts = {}) {
    if (!canBatchRig() || !root) return null;
    if (!_inv) { _inv = new THREE.Matrix4(); _m = new THREE.Matrix4(); _box = new THREE.Box3(); _b2 = new THREE.Box3(); }
    const parts = [];
    const walk = (o) => {
        if (o !== root && o.userData.rigRoot) return;
        if (eligible(o, opts)) parts.push(o);
        for (const c of o.children) walk(c);
    };
    walk(root);
    if (parts.length < 2) return null;
    root.updateWorldMatrix(true, true);
    const rigid = !!opts.rigid;
    const looks = [], bones = [], boneOf = [], lookOf = [];
    for (const p of parts) {
        const node = rigid ? p.parent : p;
        let b = bones.indexOf(node); if (b < 0) { b = bones.length; bones.push(node); }
        let l = rigid ? looks.indexOf(p.material) : -1; if (l < 0) { l = looks.length; looks.push(p.material); }
        boneOf.push(b); lookOf.push(l);
    }
    let geo = opts.key ? geoCache.get(opts.key) : null;
    if (!geo || geo.userData.parts !== parts.length) {
        geo = mergeParts(parts, boneOf, lookOf, rigid);
        geo.userData = { parts: parts.length, shared: !!opts.key };
        _inv.copy(root.matrixWorld).invert();
        _box.makeEmpty();
        for (const p of parts) {
            if (!p.geometry.boundingBox) p.geometry.computeBoundingBox();
            _b2.copy(p.geometry.boundingBox).applyMatrix4(_m.multiplyMatrices(_inv, p.matrixWorld));
            _box.union(_b2);
        }
        geo.boundingSphere = _box.getBoundingSphere(new THREE.Sphere());
        geo.boundingSphere.radius *= opts.margin || 1.35;
        if (opts.key) geoCache.set(opts.key, geo);
    }
    const N = bones.length, M = looks.length;
    let S = 4;
    while (S * S < N * 4 + M * 2) S *= 2;
    const data = new Float32Array(S * S * 4);
    const tex = new THREE.DataTexture(data, S, S, THREE.RGBAFormat, THREE.FloatType);
    tex.needsUpdate = true;
    const mats = sharedMats();
    const dbl = parts.some(p => p.material.side === THREE.DoubleSide);
    const mesh = new THREE.SkinnedMesh(geo, dbl ? mats.solid2 : mats.solid);
    mesh.name = 'rig-batch';
    mesh.userData.rigBatch = true;
    mesh.castShadow = opts.cast !== false;
    mesh.receiveShadow = opts.receive !== false;
    mesh.frustumCulled = opts.cull !== false;
    mesh.matrixAutoUpdate = false;
    const skel = new THREE.Skeleton(bones, bones.map(() => new THREE.Matrix4()));
    skel.boneTexture = tex;
    skel.boneTextureSize = S;
    skel.boneMatrices = data;
    let dirty = false;
    const put = (i, v) => { v = Math.fround(v); if (data[i] !== v) { data[i] = v; dirty = true; } };
    skel.update = function () {
        const w = root.matrixWorld.elements;
        if (!opts.far && Math.abs(w[12] - cull.x) + Math.abs(w[14] - cull.z) > cull.r) return;
        dirty = false;
        _inv.copy(root.matrixWorld).invert();
        for (let i = 0; i < N; i++) {
            const o = bones[i], a = i * 16;
            if (hiddenUpTo(o, root)) { if (data[a + 15] !== 0) { data.fill(0, a, a + 16); dirty = true; } continue; }
            const e = o === root ? null : _m.multiplyMatrices(_inv, o.matrixWorld).elements;
            for (let j = 0; j < 16; j++) {
                const v = e ? Math.fround(e[j]) : (j % 5 === 0 ? 1 : 0), d = data[a + j] - v;
                if (d > 2e-5 || d < -2e-5) { data[a + j] = v; dirty = true; }
            }
        }
        let alpha = 1;
        for (let i = 0; i < M; i++) {
            const m = rigid ? looks[i] : parts[i].material, c = (S * S - 2 * (i + 1)) * 4;
            const basic = m.isMeshBasicMaterial, col = m.color, em = m.emissive;
            const ei = m.emissiveIntensity === undefined ? 1 : m.emissiveIntensity;
            const op = m.transparent ? m.opacity : 1;
            if (op < alpha) alpha = op;
            const bk = (m.toneMapped === false ? 1.15 : 0.6) * (m.transparent ? 1 : m.opacity);
            put(c, basic ? 0 : col.r); put(c + 1, basic ? 0 : col.g); put(c + 2, basic ? 0 : col.b); put(c + 3, op);
            put(c + 4, basic ? col.r * bk : em ? em.r * ei : 0);
            put(c + 5, basic ? col.g * bk : em ? em.g * ei : 0);
            put(c + 6, basic ? col.b * bk : em ? em.b * ei : 0);
            put(c + 7, basic ? 0.2 : packSurf(m));
        }
        const mt = alpha < 0.999 ? (dbl ? mats.fade2 : mats.fade) : (dbl ? mats.solid2 : mats.solid);
        if (mesh.material !== mt) mesh.material = mt;
        if (dirty) tex.needsUpdate = true;
    };
    mesh.bindMode = 'detached';
    mesh.skeleton = skel;
    mesh.bindMatrix.identity(); mesh.bindMatrixInverse.identity();
    mesh.updateMatrixWorld = function (force) {
        THREE.Object3D.prototype.updateMatrixWorld.call(this, force);
    };
    const ghost = rigid && opts.ghost;
    for (const p of parts) {
        p.layers.set(HIDDEN_LAYER);
        p.userData.batched = true;
        if (ghost) { const k = p.parent.children.indexOf(p); if (k >= 0) p.parent.children.splice(k, 1); }
    }
    root.add(mesh);
    root.userData.rigRoot = true;
    // rig di luar jangkauan pandang: cukup perbarui akarnya
    if (!opts.far) {
        const kids = [];
        root.updateMatrixWorld = function (force) {
            const p = this.position, w = this.matrixWorld.elements;
            const away = Math.min(Math.abs(p.x - cull.x) + Math.abs(p.z - cull.z),
                Math.abs(w[12] - cull.x) + Math.abs(w[14] - cull.z)) > cull.r;
            const base = THREE.Object3D.prototype.updateMatrixWorld;
            if (away && !force) {
                const ch = this.children;
                this.children = kids; this._stale = true;
                base.call(this, false);
                this.children = ch;
                return;
            }
            base.call(this, force || !!this._stale);
            this._stale = false;
        };
    }
    let exposed = !ghost;
    const rec = {
        mesh, parts, tex, geo,
        expose() {
            if (exposed) return;
            exposed = true;
            for (const p of parts) if (p.parent && !p.parent.children.includes(p)) p.parent.children.push(p);
        },
        release() {
            if (!live.has(rec)) return;
            live.delete(rec);
            tex.dispose();
            if (!geo.userData.shared) geo.dispose();
            if (mesh.parent) mesh.parent.remove(mesh);
        },
    };
    live.add(rec);
    root.userData.rigBatchRec = rec;
    (root.userData.rigRecs = root.userData.rigRecs || []).push(rec);
    return rec;
}

export function exposeRig(root) {
    const l = root && root.userData && root.userData.rigRecs;
    if (l) for (const r of l) r.expose();
}

// lepaskan tekstur tulang semua rig gabungan di bawah `root`
export function releaseRigs(root) {
    if (!root || !live.size) return;
    root.traverse(o => { const l = o.userData && o.userData.rigRecs; if (l) for (const r of l) r.release(); });
}

export const rigBatchDebug = () => ({ live: live.size, parts: [...live].reduce((n, r) => n + r.parts.length, 0) });
