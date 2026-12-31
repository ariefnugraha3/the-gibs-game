// geometri kecil bersama untuk rig: kotak meruncing, pelat, cakram, talon.
// setiap muka punya uv 0..1 supaya bevel semu di core/gfx.js bekerja.

// kotak h tinggi; alas wb x db, puncak wt x dt, puncak digeser (ox, oz)
export function taper(wb, db, wt, dt, h, ox = 0, oz = 0) {
    const g = new THREE.BoxGeometry(1, h, 1);
    const p = g.attributes && g.attributes.position;
    if (!p || !p.setXYZ) return g;
    for (let i = 0; i < p.count; i++) {
        const top = p.getY(i) > 0;
        p.setXYZ(i, p.getX(i) * (top ? wt : wb) + (top ? ox : 0), p.getY(i), p.getZ(i) * (top ? dt : db) + (top ? oz : 0));
    }
    g.computeVertexNormals();
    return g;
}

// kotak dengan sudut-sudut vertikal dipotong (denah segi delapan)
export function chamfer(w, h, d, c, topK = 1) {
    const x = w / 2, z = d / 2, y = h / 2;
    const ring = [[x - c, -z], [x, -z + c], [x, z - c], [x - c, z], [-x + c, z], [-x, z - c], [-x, -z + c], [-x + c, -z]];
    const pos = [], nor = [], uv = [], idx = [];
    const quad = (a, b, e, f) => {
        const n = pos.length / 3;
        pos.push(...a, ...b, ...e, ...f);
        const ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2], vx = f[0] - a[0], vy = f[1] - a[1], vz = f[2] - a[2];
        let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
        const l = Math.hypot(nx, ny, nz) || 1; nx /= l; ny /= l; nz /= l;
        for (let i = 0; i < 4; i++) nor.push(nx, ny, nz);
        uv.push(0, 0, 1, 0, 1, 1, 0, 1);
        idx.push(n, n + 1, n + 2, n, n + 2, n + 3);
    };
    for (let i = 0; i < 8; i++) {
        const a = ring[i], b = ring[(i + 1) % 8];
        quad([b[0], -y, b[1]], [a[0], -y, a[1]], [a[0] * topK, y, a[1] * topK], [b[0] * topK, y, b[1] * topK]);
    }
    const cap = (yy, k, up) => {
        const n = pos.length / 3;
        for (const q of ring) { pos.push(q[0] * k, yy, q[1] * k); nor.push(0, up ? 1 : -1, 0); uv.push(q[0] / w + 0.5, q[1] / d + 0.5); }
        for (let i = 1; i < 7; i++) up ? idx.push(n, n + i + 1, n + i) : idx.push(n, n + i, n + i + 1);
    };
    cap(y, topK, true); cap(-y, 1, false);
    const g = new THREE.BufferGeometry();
    if (!g.setAttribute) return new THREE.BoxGeometry(w, h, d);
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.setIndex(idx);
    return g;
}

export const box = (w, h, d) => new THREE.BoxGeometry(w, h, d);
export const tube = (r0, r1, h, n = 8) => new THREE.CylinderGeometry(r0, r1, h, n);
