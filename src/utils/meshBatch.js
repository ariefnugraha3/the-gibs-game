// THREE global (CDN r128); modul TIDAK meng-import THREE (aturan proyek).
// PENGGABUNG MESH STATIS (2026-07-26, permintaan user: perabot padat tapi berat).
//
// Perabot kampanye TIDAK PERNAH bergerak, tapi tiap prop dibangun sebagai grup
// berisi 2-40 mesh kecil dengan geometry+material SENDIRI-SENDIRI. Sesudah
// pemadatan perabot (169/148/96 entri tabel) itu jadi 4.632 mesh — tiap mesh
// biaya: satu update matriks + satu uji frustum + satu draw call per frame.
//
// `addMergedStatic` mengubur biaya itu: semua mesh dikelompokkan menurut
// PENAMPILAN material (tipe+warna+emissive+opacity+map+blending — BUKAN uuid,
// karena tiap builder membuat material baru untuk warna yang sama), lalu
// geometry tiap kelompok DIPANGGANG ke koordinat dunia dan disambung jadi SATU
// BufferGeometry. Hasilnya satu mesh per warna per stage (belasan, bukan ribuan)
// dengan piksel yang PERSIS SAMA — posisi, ukuran, warna, bayangan tak berubah.
//
// Yang TIDAK boleh lewat sini: apa pun yang bergerak/berubah visibilitas sendiri
// (pintu geser, mesin pabrik yang bisa dihancurkan, marker berdenyut, papan EXIT
// yang berganti warna, peti & barel yang bisa pecah). Perabot saja.
//
// CATATAN HARNESS: stub THREE di tools/smoke.mjs tak punya BufferAttribute/atribut
// geometry, jadi `canMerge()` gagal dan fungsi ini JATUH KEMBALI ke `parent.add`
// biasa — perilaku headless identik dengan sebelum optimasi (tes layout tetap sah).

import { gfxReady } from '../core/gfx.js';
import { packable, packMaterial, lookRow } from '../core/looktable.js';

// Bisa menggabung? (butuh BufferGeometry + BufferAttribute betulan)
export function canMerge() {
    return typeof THREE !== 'undefined'
        && typeof THREE.BufferGeometry === 'function'
        && typeof THREE.BufferAttribute === 'function';
}

// Kunci kelompok = PENAMPILAN material (dua material identik dari builder berbeda
// harus jatuh ke kelompok yang sama supaya benar-benar tergabung; beda sedikit pun
// — peta normal, specular, sisi — harus terpisah supaya render tak berubah).
const texTag = (m) => {
    const u = m.userData;
    return u && (u.tex !== undefined || u.top !== undefined || u.kind !== undefined || u.surf || u.ride) ? [u.tex, u.top, u.kind, u.surf, u.ride].join() : '';
};
export function materialKey(m) {
    const hex = (c) => (c && typeof c.getHex === 'function') ? c.getHex() : 0;
    const tex = (t) => t ? (t.uuid || 'tex') : '-';
    return [
        m.type || 'mat', hex(m.color), hex(m.emissive),
        m.emissiveIntensity != null ? m.emissiveIntensity : 1,
        m.transparent ? 1 : 0, m.opacity != null ? m.opacity : 1,
        m.side || 0, tex(m.map), tex(m.normalMap), tex(m.emissiveMap), tex(m.alphaMap),
        m.toneMapped === false ? 0 : 1, m.depthWrite === false ? 0 : 1,
        m.blending != null ? m.blending : 1, m.shininess != null ? m.shininess : '-',
        hex(m.specular), m.flatShading ? 1 : 0, m.vertexColors ? 1 : 0, m.wireframe ? 1 : 0, texTag(m),
    ].join('|');
}

// Material boleh digabung? Material TEMBUS PANDANG TIDAK: three menyortir
// transparansi PER-OBJEK, jadi menyatukan banyak kaca jadi satu mesh bisa
// membuat urutan tumpang-tindihnya salah. Biarkan kaca berdiri sendiri.
export function isBatchableMaterial(m) {
    return !!m && !Array.isArray(m) && m.transparent !== true;
}

// Nasib satu objek dalam penggabungan:
//   'merge'     = geometry-nya dipanggang & disatukan jadi satu Mesh,
//   'mergeLine' = LineSegments (mis. garis tepi amber krat) disatukan jadi SATU
//                 LineSegments — hanya LineSegments (menggambar pasangan titik);
//                 Line/LineLoop biasa TIDAK boleh disambung (polyline-nya akan
//                 tersambung silang),
//   'keep'  = TIDAK digabung tapi WAJIB tetap dipasang di posisi dunianya —
//             LineSegments (garis tepi krat!), PointLight (lampu jalan; kalau
//             hilang jumlah light berubah -> shader rekompilasi), sprite,
//             InstancedMesh (satu geometry dipakai banyak instance), kaca
//             transparan, mesh ber-material array/tanpa normal,
//   'skip'  = Group/Object3D pembungkus: strukturnya tak perlu dipertahankan.
export function classifyForBatch(o) {
    if (!o) return 'skip';
    if (o.isMesh && !o.isInstancedMesh && !o.isSkinnedMesh) {
        const a = o.geometry && o.geometry.attributes;
        const ok = !!(a && a.position && a.position.array && a.normal && a.normal.array)
            && isBatchableMaterial(o.material);
        return ok ? 'merge' : 'keep';
    }
    if (o.isLineSegments) {
        const a = o.geometry && o.geometry.attributes;
        const ok = !!(a && a.position && a.position.array) && isBatchableMaterial(o.material);
        return ok ? 'mergeLine' : 'keep';
    }
    if (o.isMesh || o.isInstancedMesh || o.isLight || o.isSprite || o.isPoints || o.isLine) return 'keep';
    return 'skip';
}

// Geometry dunia: salin atribut yang dipakai lalu panggang matriksnya. Index
// dipertahankan supaya titik bersama hanya disimpan sekali (memori ~1/3).
function bakeGeometry(mesh, mat = mesh.matrixWorld) {
    const src = mesh.geometry, g = new THREE.BufferGeometry();
    for (const n of ['position', 'normal', 'uv']) if (src.attributes[n] && src.attributes[n].array) g.setAttribute(n, src.attributes[n].clone());
    if (src.index) g.setIndex(src.index);
    g.applyMatrix4(mat);
    return g;
}
function bakeLines(mesh, mat = mesh.matrixWorld) {
    const src = mesh.geometry, g = src.index ? src.toNonIndexed() : src.clone();
    g.applyMatrix4(mat);
    return g;
}

// SATU DRAW CALL UNTUK SEMUA WARNA: material buram tanpa peta memakai satu
// material tabel; tiap titik membawa nomor baris bahannya (core/looktable.js).
// Kelompoknya hanya dipisah menurut sisi dan flag bayangan.
const packs = [null, null, null];
const packKey = (o, on) => on && gfxReady() && packable(o.material)
    ? `pack${o.material.side || 0}${o.castShadow ? 1 : 0}${o.receiveShadow ? 1 : 0}` : null;
const newBucket = (o, key) => ({
    mat: key ? (packs[o.material.side || 0] = packs[o.material.side || 0] || packMaterial(o.material.side || 0)) : o.material,
    pack: !!key, geos: [], cast: false, receive: false,
});
function addGeo(b, o, mat) {
    let g = bakeGeometry(o, mat);
    if (b.pack) {
        if (o.material.flatShading) { if (g.index) g = g.toNonIndexed(); g.computeVertexNormals(); }
        g.userData = { row: lookRow(o.material) };
    }
    b.geos.push(g);
    b.cast = b.cast || o.castShadow;
    b.receive = b.receive || o.receiveShadow;
}
// urutan gambar di dalam satu mesh: yang tinggi (dekat kamera) dulu, lantai lebar
// terakhir, supaya piksel yang tertutup tidak ikut dihitung
function frontFirst(geos) {
    const rank = (g) => {
        g.computeBoundingBox();
        const b = g.boundingBox, flat = Math.min(b.max.x - b.min.x, b.max.z - b.min.z) > 60 && b.max.y - b.min.y < 8;
        return (flat ? -1e5 : 0) + b.max.y;
    };
    return geos.map(g => [rank(g), g]).sort((a, b) => b[0] - a[0]).map(e => e[1]);
}

// Sambung daftar geometry (sudah terpanggang) jadi satu.
function concatGeometries(geos, pack = false) {
    let n = 0;
    if (pack) geos = frontFirst(geos);
    const look = pack ? new Uint16Array(geos.reduce((s, g) => s + g.attributes.position.count, 0) * 2) : null;
    let ni = 0;
    for (const g of geos) { n += g.attributes.position.count; ni += g.index ? g.index.count : g.attributes.position.count; }
    const pos = new Float32Array(n * 3), nor = new Float32Array(n * 3);
    const idx = n > 65535 ? new Uint32Array(ni) : new Uint16Array(ni);
    const withUV = pack || geos.every(g => g.attributes.uv && g.attributes.uv.array);
    const uv = withUV ? new Float32Array(n * 2) : null;
    let o3 = 0, o2 = 0, oi = 0;
    for (const g of geos) {
        const c = g.attributes.position.count;
        pos.set(g.attributes.position.array, o3);
        nor.set(g.attributes.normal.array, o3);
        if (uv && g.attributes.uv && g.attributes.uv.array) uv.set(g.attributes.uv.array, o2);
        if (look) for (let i = 0; i < c; i++) look[o2 + i * 2] = g.userData.row;
        const at = o3 / 3, ix = g.index && g.index.array, m = ix ? ix.length : c;
        for (let i = 0; i < m; i++) idx[oi++] = (ix ? ix[i] : i) + at;
        o3 += c * 3; o2 += c * 2;
        g.dispose();
    }
    const out = new THREE.BufferGeometry();
    out.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    out.setAttribute('normal', new THREE.BufferAttribute(nor, 3));
    if (uv) out.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
    if (look) out.setAttribute('look', new THREE.BufferAttribute(look, 2));
    out.setIndex(new THREE.BufferAttribute(idx, 1));
    out.computeBoundingSphere();
    return out;
}

// Sambung geometry GARIS (hanya atribut position).
function concatLineGeometries(geos) {
    let n = 0;
    for (const g of geos) n += g.attributes.position.count;
    const pos = new Float32Array(n * 3);
    let o3 = 0;
    for (const g of geos) {
        pos.set(g.attributes.position.array, o3);
        o3 += g.attributes.position.count * 3;
        g.dispose();
    }
    const out = new THREE.BufferGeometry();
    out.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    out.computeBoundingSphere();
    return out;
}

// Tambahkan `objects` (grup/mesh prop STATIS yang posisinya sudah final) ke
// `parent` dalam bentuk sesedikit mungkin mesh. Mengembalikan daftar mesh yang
// benar-benar masuk scene (untuk tes/statistik).
export function addMergedStatic(parent, objects) {
    if (!objects || !objects.length) return [];
    if (!canMerge()) {                       // harness headless: perilaku lama
        for (const o of objects) parent.add(o);
        return objects.slice();
    }
    const buckets = new Map();               // key -> {mat, geos, cast, receive}
    const lineBuckets = new Map();           // key -> {mat, geos}  (LineSegments)
    const loose = [];                        // yang tak digabung tapi tetap dipakai
    for (const root of objects) {
        root.updateMatrixWorld(true);
        root.traverse(o => {
            const how = classifyForBatch(o);
            if (how === 'merge') {
                const pk = packKey(o, true), key = pk || materialKey(o.material);
                let b = buckets.get(key);
                if (!b) buckets.set(key, b = newBucket(o, pk));
                addGeo(b, o);
            } else if (how === 'mergeLine') {
                const key = materialKey(o.material);
                let b = lineBuckets.get(key);
                if (!b) { b = { mat: o.material, geos: [] }; lineBuckets.set(key, b); }
                b.geos.push(bakeLines(o));
            } else if (how === 'keep') loose.push(o);
        });
    }
    const out = [];
    for (const b of buckets.values()) {
        const mesh = new THREE.Mesh(concatGeometries(b.geos, b.pack), b.mat);
        mesh.castShadow = b.cast;
        mesh.receiveShadow = b.receive;
        mesh.matrixAutoUpdate = false;       // statis: jangan hitung ulang matriks tiap frame
        mesh.updateMatrix();
        parent.add(mesh);
        out.push(mesh);
    }
    for (const b of lineBuckets.values()) {
        const seg = new THREE.LineSegments(concatLineGeometries(b.geos), b.mat);
        seg.matrixAutoUpdate = false;
        seg.updateMatrix();
        parent.add(seg);
        out.push(seg);
    }
    // Sisa yang tak layak gabung tetap dipasang di posisi DUNIA-nya (attach
    // mempertahankan transform saat berpindah induk).
    for (const o of loose) {
        if (typeof parent.attach === 'function') parent.attach(o); else parent.add(o);
        o.matrixAutoUpdate = false;
        o.updateMatrix();
        out.push(o);
    }
    return out;
}

// ===== GABUNG SADAR-BAYANGAN (2026-08-12, optimasi Stage 6 HQ) =====
// `addMergedStatic` mengelompokkan HANYA menurut material lalu meng-OR-kan
// `castShadow` seluruh kelompok: satu pencetak bayangan membuat SEMUA anggota
// bucket itu ikut digambar ke shadow map. Di interior padat efeknya besar —
// ribuan panel dinding, pernik meja dan muka rak server yang menempel rata pada
// benda yang sudah mencetak bayangannya sendiri tetap dibayar satu shadow pass
// penuh. Di HQ Stage 6 itu 82.076 dari 116.402 segitiga; setelah kelompoknya
// dipisah menurut flag, tinggal 15.896.
//
// Kuncinya = material + castShadow + receiveShadow, jadi `castShadow:false`
// benar-benar berarti tidak masuk shadow map. Harganya jumlah kelompok naik
// (~2x, satu per kombinasi flag) — itu SENGAJA: draw call statis jauh lebih
// murah daripada menggambar ulang geometrinya ke depth map tiap frame.
//
// CATATAN PENGUKURAN: versi awal fungsi ini juga memecah kelompok PER PETAK
// RUANG supaya bisa di-frustum-cull. Diukur di HQ: petak 140 unit memangkas
// segitiga tergambar 116k -> 39k tetapi menaikkan draw call 45 -> 137. Segitiga
// bukan hambatannya (biaya nyata interior ini ada di fragment shader: belasan
// PointLight per piksel), jadi pemecahan ruang DIBUANG dan hanya pemisahan
// bayangan yang dipertahankan. Jangan menambahkannya kembali tanpa pengukuran
// baru yang menunjukkan geometri benar-benar jadi hambatan.
export function addMergedStaticShadowAware(parent, objects) {
    if (!objects || !objects.length) return [];
    if (!canMerge()) {                       // harness headless: perilaku lama
        for (const o of objects) parent.add(o);
        return objects.slice();
    }
    const buckets = new Map();
    const loose = [];
    for (const root of objects) {
        root.updateMatrixWorld(true);
        root.traverse(o => {
            const how = classifyForBatch(o);
            // `mergeLine` ikut jalur `keep`: tetap dipasang apa adanya. Menjatuhkannya
            // diam-diam adalah cara paling mudah menghilangkan geometri tanpa sadar.
            if (how !== 'merge') { if (how !== 'skip') loose.push(o); return; }
            const pk = packKey(o, true), key = pk || (o.castShadow ? 1 : 0) + '' + (o.receiveShadow ? 1 : 0)
                + '|' + materialKey(o.material);
            let b = buckets.get(key);
            if (!b) buckets.set(key, b = newBucket(o, pk));
            addGeo(b, o);
        });
    }
    const out = [];
    for (const b of buckets.values()) {
        const mesh = new THREE.Mesh(concatGeometries(b.geos, b.pack), b.mat);
        mesh.castShadow = b.cast;
        mesh.receiveShadow = b.receive;
        mesh.matrixAutoUpdate = false;
        mesh.updateMatrix();
        parent.add(mesh);
        out.push(mesh);
    }
    for (const o of loose) {
        if (typeof parent.attach === 'function') parent.attach(o); else parent.add(o);
        o.matrixAutoUpdate = false;
        o.updateMatrix();
        out.push(o);
    }
    return out;
}

// ===== GABUNG DI DALAM SATU OBJEK (mempertahankan transform & material sendiri) =====
// Dipakai untuk prop yang TIDAK boleh melebur dengan prop lain karena masih
// dialamatkan saat main — mis. mobil stage 4 yang MEMUDAR saat menutup pandangan
// (`registerOccluder` membaca `obj.position` dan me-nyetel opacity material objek
// itu). Geometry dipanggang ke ruang LOKAL objek, jadi:
//   - `position`/`rotation`/`scale` tetap di grup hasil (occluder & blocker aman),
//   - material tetap INSTANS MILIK OBJEK ITU (fade tetap per-objek),
//   - kaca transparan & PointLight anak TIDAK digabung, hanya dipindahkan.
// Mengembalikan grup baru (pakai INI saat `scene.add`, bukan objek aslinya).
// `opts.pack:false` = pertahankan satu mesh per material (rig yang nanti digabung batchRig).
export function mergeObjectInPlace(obj, opts = {}) {
    if (!canMerge() || !obj) return obj;
    obj.updateMatrixWorld(true);
    const inv = new THREE.Matrix4().copy(obj.matrixWorld).invert();
    const rel = new THREE.Matrix4();
    const buckets = new Map();
    const lineBuckets = new Map();
    const keep = [];
    obj.traverse(o => {
        if (o === obj) return;
        const how = classifyForBatch(o);
        if (how === 'mergeLine') {
            const key = materialKey(o.material);
            let b = lineBuckets.get(key);
            if (!b) { b = { mat: o.material, geos: [] }; lineBuckets.set(key, b); }
            const src = o.geometry;
            const g = src.index ? src.toNonIndexed() : src.clone();
            g.applyMatrix4(rel.multiplyMatrices(inv, o.matrixWorld));
            b.geos.push(g);
        } else if (how === 'merge') {
            const pk = packKey(o, opts.pack !== false), key = pk || materialKey(o.material);
            let b = buckets.get(key);
            if (!b) buckets.set(key, b = newBucket(o, pk));
            addGeo(b, o, rel.multiplyMatrices(inv, o.matrixWorld));
        } else if (how === 'keep') keep.push(o);
    });
    if (!buckets.size && !lineBuckets.size) return obj;
    const out = new THREE.Group();
    out.position.copy(obj.position);
    out.quaternion.copy(obj.quaternion);
    out.scale.copy(obj.scale);
    out.visible = obj.visible;
    out.name = obj.name;
    out.userData = obj.userData;
    if (out.userData) out.userData.weld = true;
    for (const b of buckets.values()) {
        const mesh = new THREE.Mesh(concatGeometries(b.geos, b.pack), b.mat);
        mesh.castShadow = b.cast;
        mesh.receiveShadow = b.receive;
        mesh.matrixAutoUpdate = false;
        mesh.updateMatrix();
        out.add(mesh);
    }
    for (const b of lineBuckets.values()) {
        const seg = new THREE.LineSegments(concatLineGeometries(b.geos), b.mat);
        seg.matrixAutoUpdate = false;
        seg.updateMatrix();
        out.add(seg);
    }
    for (const o of keep) {                  // kaca/lampu: pindah dgn transform relatif sama
        rel.multiplyMatrices(inv, o.matrixWorld).decompose(o.position, o.quaternion, o.scale);
        out.add(o);
    }
    return out;
}

// benda kecil yang identik (amunisi, uang, medkit): digabung sekali, lalu tiap
// salinan memakai geometri yang sama. tanpa webgl2 dibangun utuh seperti biasa.
const stamps = new Map();
export function stamp(key, build) {
    if (!canMerge() || !gfxReady()) return build();
    let t = stamps.get(key);
    if (!t) stamps.set(key, t = mergeObjectInPlace(build()));
    const g = new THREE.Group();
    for (const c of t.children) {
        const m = new THREE.Mesh(c.geometry, c.material);
        m.castShadow = c.castShadow; m.receiveShadow = c.receiveShadow;
        m.matrixAutoUpdate = false;
        g.add(m);
    }
    return g;
}
