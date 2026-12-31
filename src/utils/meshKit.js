// pembentuk mesh prosedural: hull (loft penampang bertakik), prism (siluet
// diekstrusi dengan bevel), lathe (bubut), tube, dan limb. normal dihaluskan
// sampai batas lipatan, jadi pelat tetap tegas dan lekuk tetap mulus.

const TAU = Math.PI * 2, D2R = Math.PI / 180;
const v3 = (x, y, z) => new THREE.Vector3(x, y, z);
const _a = v3(0, 0, 0), _b = v3(0, 0, 0), _n = v3(0, 0, 0);

export function tri(out, a, b, c, hint) {
    _n.crossVectors(_a.subVectors(b, a), _b.subVectors(c, a));
    if (_n.lengthSq() < 1e-10) return;
    if (_n.dot(hint) < 0) out.push(a, c, b); else out.push(a, b, c);
}
export function quad(out, a, b, c, d, hint) { tri(out, a, b, c, hint); tri(out, a, c, d, hint); }

export function finish(t, crease) {
    const nf = t.length / 3, fn = [], at = new Map(), keys = [];
    for (let f = 0; f < nf; f++) {
        const a = t[f * 3], n = v3(0, 0, 0).crossVectors(_a.subVectors(t[f * 3 + 1], a), _b.subVectors(t[f * 3 + 2], a));
        n.u = n.clone().normalize();
        fn.push(n);
        for (let k = 0; k < 3; k++) {
            const p = t[f * 3 + k], key = Math.round(p.x * 500) + ',' + Math.round(p.y * 500) + ',' + Math.round(p.z * 500);
            keys.push(key);
            const l = at.get(key);
            if (l) l.push(f); else at.set(key, [f]);
        }
    }
    const lim = Math.cos(crease * D2R), pos = [], nor = [], col = [], idx = [], seen = new Map();
    for (let i = 0; i < t.length; i++) {
        const me = fn[i / 3 | 0].u;
        _n.set(0, 0, 0);
        for (const f of at.get(keys[i])) if (fn[f].u.dot(me) >= lim) _n.add(fn[f]);
        _n.normalize();
        const id = keys[i] + '|' + Math.round(_n.x * 60) + ',' + Math.round(_n.y * 60) + ',' + Math.round(_n.z * 60);
        let q = seen.get(id);
        if (q === undefined) {
            q = pos.length / 3; seen.set(id, q);
            pos.push(t[i].x, t[i].y, t[i].z); nor.push(_n.x, _n.y, _n.z);
            const s = Math.min(1, Math.max(0, (_n.y + 0.9) / 1.45)), k = 0.42 + 0.58 * s * s * (3 - 2 * s);
            col.push(k, k, k);
        }
        idx.push(q);
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
    g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
    g.setIndex(idx);
    return g;
}

export function place(g, geo, mat, pos, rot) {
    const m = new THREE.Mesh(geo, mat);
    m.rotation.order = 'YXZ';
    if (pos) m.position.copy(pos);
    if (rot) m.rotation.set(rot.x * D2R, rot.y * D2R, rot.z * D2R);
    g.add(m);
    return m;
}

const onAxis = (ax, a, b, t) => ax === 'x' ? v3(t, a, b) : ax === 'z' ? v3(a, b, t) : v3(a, t, b);
const mid4 = (a, b, c, d) => a.clone().add(b).add(c).add(d).multiplyScalar(0.25);

// secs: [t, ha, hb, takik, oa, ob] sepanjang sumbu
export function hull(g, mat, secs, pos, rot, axis = 'y', crease = 32) {
    const rings = [], mids = [];
    for (const s of secs) {
        const ha = s[1], hb = s[2], c = Math.min(ha, hb) * (s[3] ?? 0.3), oa = s[4] || 0, ob = s[5] || 0;
        rings.push([[ha, -hb + c], [ha, hb - c], [ha - c, hb], [-ha + c, hb], [-ha, hb - c], [-ha, -hb + c], [-ha + c, -hb], [ha - c, -hb]]
            .map(p => onAxis(axis, p[0] + oa, p[1] + ob, s[0])));
        mids.push(onAxis(axis, oa, ob, s[0]));
    }
    const t = [], last = rings.length - 1;
    for (let i = 0; i < last; i++) {
        const m = mids[i].clone().add(mids[i + 1]).multiplyScalar(0.5);
        for (let k = 0; k < 8; k++) {
            const j = (k + 1) % 8, a = rings[i][k], b = rings[i][j], c = rings[i + 1][j], d = rings[i + 1][k];
            quad(t, a, b, c, d, mid4(a, b, c, d).sub(m));
        }
    }
    const dir = mids[last].clone().sub(mids[0]).normalize(), back = dir.clone().negate();
    for (let k = 1; k < 7; k++) {
        tri(t, rings[0][0], rings[0][k], rings[0][k + 1], back);
        tri(t, rings[last][0], rings[last][k], rings[last][k + 1], dir);
    }
    return place(g, finish(t, crease), mat, pos, rot);
}

// siluet 2d diekstrusi. z: (x,y) | x: (z,y) profil samping | y: (x,z) pelat atas
export function prism(g, mat, pts, depth, pos, rot, bevel = 0.08, axis = 'z') {
    let poly = pts.map(p => ({ x: p.x, y: p.y })), area = 0;
    const n = poly.length;
    for (let i = 0; i < n; i++) { const p = poly[i], q = poly[(i + 1) % n]; area += p.x * q.y - q.x * p.y; }
    if (area < 0) poly.reverse();
    const en = poly.map((p, i) => {
        const q = poly[(i + 1) % n], l = Math.hypot(q.x - p.x, q.y - p.y) || 1;
        return { x: (q.y - p.y) / l, y: -(q.x - p.x) / l };
    });
    const at = (p, w) => axis === 'x' ? v3(w, p.y, p.x) : axis === 'y' ? v3(p.x, w, p.y) : v3(p.x, p.y, w);
    const h = depth * 0.5, t = [], up = at({ x: 0, y: 0 }, 1), dn = up.clone().negate();
    const inner = poly.map((p, i) => {
        const e = en[(i + n - 1) % n];
        let mx = en[i].x + e.x, my = en[i].y + e.y;
        const l = Math.hypot(mx, my) || 1; mx /= l; my /= l;
        const k = bevel / Math.max(0.35, mx * en[i].x + my * en[i].y);
        return { x: p.x - mx * k, y: p.y - my * k };
    });
    const hb = Math.max(0, h - bevel);
    for (let i = 0; i < n; i++) {
        const j = (i + 1) % n, o = at(en[i], 0);
        quad(t, at(poly[i], -hb), at(poly[j], -hb), at(poly[j], hb), at(poly[i], hb), o);
        quad(t, at(poly[i], hb), at(poly[j], hb), at(inner[j], h), at(inner[i], h), o.clone().add(up));
        quad(t, at(poly[i], -hb), at(poly[j], -hb), at(inner[j], -h), at(inner[i], -h), o.clone().add(dn));
    }
    for (const f of THREE.ShapeUtils.triangulateShape(inner.map(p => new THREE.Vector2(p.x, p.y)), [])) {
        tri(t, at(inner[f[0]], h), at(inner[f[1]], h), at(inner[f[2]], h), up);
        tri(t, at(inner[f[0]], -h), at(inner[f[1]], -h), at(inner[f[2]], -h), dn);
    }
    return place(g, finish(t, 20), mat, pos, rot);
}

// balok bersudut tumpul; geometri dipakai ulang per ukuran
const slabs = new Map();
export function slab(g, mat, w, h, d, x, y, z, r = 0.12, bevel = 0.04, rot) {
    const key = [w, h, d, r, bevel].join();
    let geo = slabs.get(key);
    if (!geo) {
        const a = w / 2, b = d / 2, k = r * 0.3, pts = [];
        for (const [sx, sz, f] of [[1, 1, 0], [-1, 1, 1], [-1, -1, 0], [1, -1, 1]]) {
            const c = [[sx * a, sz * (b - r)], [sx * (a - k), sz * (b - k)], [sx * (a - r), sz * b]];
            for (const p of f ? c.reverse() : c) pts.push({ x: p[0], y: p[1] });
        }
        geo = prism(new THREE.Group(), mat, pts, h, null, null, Math.min(bevel, h * 0.45), 'y').geometry;
        slabs.set(key, geo);
    }
    return place(g, geo, mat, v3(x, y, z), rot);
}

// prof: [r, y] dari bawah ke atas menyusuri kulit luar; r=0 menutup ujung
export function lathe(g, mat, prof, seg = 12, pos, rot, crease = 50) {
    const t = [];
    for (let i = 0; i < prof.length - 1; i++) {
        const [r0, y0] = prof[i], [r1, y1] = prof[i + 1];
        for (let k = 0; k < seg; k++) {
            const a0 = TAU * k / seg, a1 = TAU * (k + 1) / seg;
            const c0 = Math.cos(a0), s0 = Math.sin(a0), c1 = Math.cos(a1), s1 = Math.sin(a1);
            quad(t, v3(c0 * r0, y0, s0 * r0), v3(c1 * r0, y0, s1 * r0), v3(c1 * r1, y1, s1 * r1), v3(c0 * r1, y1, s0 * r1),
                v3((c0 + c1) * 0.5 * (y1 - y0), r0 - r1, (s0 + s1) * 0.5 * (y1 - y0)));
        }
    }
    return place(g, finish(t, crease), mat, pos, rot);
}

function sweep(g, mat, pts, radii, seg) {
    const L = pts.length, rings = pts.map((p, i) => {
        const d = pts[Math.min(i + 1, L - 1)].clone().sub(pts[Math.max(i - 1, 0)]).normalize();
        const u = d.clone().cross(Math.abs(d.y) < 0.9 ? v3(0, 1, 0) : v3(1, 0, 0)).normalize(), w = u.clone().cross(d);
        return Array.from({ length: seg }, (_, k) => {
            const an = TAU * k / seg;
            return p.clone().addScaledVector(u, Math.cos(an) * radii[i]).addScaledVector(w, Math.sin(an) * radii[i]);
        });
    });
    const t = [];
    for (let i = 0; i < L - 1; i++) {
        const m = pts[i].clone().add(pts[i + 1]).multiplyScalar(0.5);
        for (let k = 0; k < seg; k++) {
            const j = (k + 1) % seg, a = rings[i][k], b = rings[i][j], c = rings[i + 1][j], d = rings[i + 1][k];
            quad(t, a, b, c, d, mid4(a, b, c, d).sub(m));
        }
    }
    const h0 = pts[0].clone().sub(pts[1]), h1 = pts[L - 1].clone().sub(pts[L - 2]);
    for (let k = 1; k < seg - 1; k++) {
        tri(t, rings[0][0], rings[0][k], rings[0][k + 1], h0);
        tri(t, rings[L - 1][0], rings[L - 1][k], rings[L - 1][k + 1], h1);
    }
    return place(g, finish(t, 65), mat);
}

export const tube = (g, mat, pts, r, seg = 6) => sweep(g, mat, pts, pts.map(() => r), seg);

// anggota badan meruncing dari a ke b dengan otot di sepertiga atas
export function limb(g, mat, a, b, r0, r1, seg = 8) {
    const at = (k) => a.clone().lerp(b, k);
    return sweep(g, mat, [at(-0.06), at(0.06), at(0.35), b.clone()], [r0 * 0.6, r0 * 0.96, r0 * 1.08, r1], seg);
}

// semua mesh anak langsung satu simpul dilebur jadi dua: badan dan yang menyala.
// warna bahan dipanggang ke titik; simpul sendi tetap terpisah.
let _m = null, _q = null;
export function weldJoints(root, solid, glow) {
    const nodes = [];
    root.traverse(o => { if (!o.isMesh) nodes.push(o); });
    for (const n of nodes) {
        const kids = n.children.filter(o => o.isMesh && !o.children.length && !o.isInstancedMesh && !o.isSkinnedMesh);
        for (const hot of [false, true]) {
            const set = kids.filter(o => {
                const e = o.material.emissive;
                return !!(e && Math.max(e.r, e.g, e.b) * (o.material.emissiveIntensity ?? 1) > 0.3) === hot;
            });
            if (!set.length) continue;
            const pos = [], nor = [], col = [], idx = [];
            for (const o of set) {
                o.updateMatrix();
                const g = o.geometry, p = g.attributes.position, N = g.attributes.normal, C = g.attributes.color, base = pos.length / 3;
                const c = hot ? o.material.emissive : o.material.color, e = o.matrix.elements;
                _m = _m || new THREE.Matrix4(); _q = _q || new THREE.Matrix3();
                _q.getNormalMatrix(_m.copy(o.matrix));
                const flip = o.matrix.determinant() < 0;
                for (let i = 0; i < p.count; i++) {
                    _a.fromBufferAttribute(p, i).applyMatrix4(o.matrix); pos.push(_a.x, _a.y, _a.z);
                    _a.fromBufferAttribute(N, i).applyMatrix3(_q).normalize(); nor.push(_a.x, _a.y, _a.z);
                    const s = Math.min(1, Math.max(0, (_a.y + 0.9) / 1.45)), k = C ? C.getX(i) : 0.42 + 0.58 * s * s * (3 - 2 * s);
                    const w = hot ? 1 : k;
                    col.push(c.r * w, c.g * w, c.b * w);
                }
                const ix = g.index, nI = ix ? ix.count : p.count;
                for (let i = 0; i < nI; i += 3) {
                    const x = base + (ix ? ix.getX(i) : i), y = base + (ix ? ix.getX(i + 1) : i + 1), z = base + (ix ? ix.getX(i + 2) : i + 2);
                    if (flip) idx.push(x, z, y); else idx.push(x, y, z);
                }
                n.remove(o);
            }
            const g = new THREE.BufferGeometry();
            g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
            g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
            g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
            g.setIndex(idx);
            n.add(new THREE.Mesh(g, hot ? glow : solid));
        }
    }
    return root;
}
