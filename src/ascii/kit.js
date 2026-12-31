// alat hitung kecil untuk menyusun adegan ascii: vektor bernilai (bukan rujukan),
// acak berbenih, dan pembentuk mesh bersama.
export { hull, prism, lathe, tube, limb, place, weldJoints } from '../utils/meshKit.js';

export const TAU = Math.PI * 2;
export const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z);
export const V2 = (x = 0, y = 0) => new THREE.Vector2(x, y);
export const rgb = (hex) => { const c = parseInt(hex.slice(1), 16); return V((c >> 16) / 255, (c >> 8 & 255) / 255, (c & 255) / 255); };
const isV = (a) => typeof a === 'object';

export const add = (a, b) => Array.isArray(a) ? a.concat(b) : isV(a) ? a.clone().add(b) : a + b;
export const sub = (a, b) => isV(a) ? a.clone().sub(b) : a - b;
export const mul = (a, b) => isV(a) ? (isV(b) ? a.clone().multiply(b) : a.clone().multiplyScalar(b)) : isV(b) ? b.clone().multiplyScalar(a) : a * b;
export const div = (a, b) => isV(a) ? a.clone().divideScalar(b) : a / b;
export const mod = (a, b) => a % b;
export const neg = (a) => isV(a) ? a.clone().negate() : -a;
export const norm = (a) => a.clone().normalize();
export const cross = (a, b) => a.clone().cross(b);
export const mix = (a, b, t) => isV(a) ? a.clone().lerp(b, t) : a + (b - a) * t;

export const lerp = (a, b, t) => a + (b - a) * t;
export const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
export const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
export const fposmod = (a, b) => ((a % b) + b) % b;
export const rad = (d) => d * Math.PI / 180;
export const deg = (r) => r * 180 / Math.PI;
export const lerpAngle = (a, b, t) => { let d = fposmod(b - a + Math.PI, TAU) - Math.PI; return a + d * t; };
export const has = (l, x) => Array.isArray(l) ? l.includes(x) : x in l;
export const fmt = (s, ...v) => s.replace(/%[ds]/g, () => String(v.flat().shift())).replace('%%', '%');
export const isA = (o, n) => n === 'MultiMeshInstance3D' ? !!(o.isInstancedMesh || o.userData.drift) : !!o.isMesh;

export const spin = (o, v) => o.rotation.set(v.x, v.y, v.z);
export const spinDeg = (o, v) => o.rotation.set(rad(v.x), rad(v.y), rad(v.z));
export const quat = (a, b) => new THREE.Quaternion().setFromUnitVectors(a, b);
export function worldPos(o) { o.updateWorldMatrix(true, false); return V().setFromMatrixPosition(o.matrixWorld); }
export function worldAxis(o, ax) {
    o.updateWorldMatrix(true, false);
    return V().setFromMatrixColumn(o.matrixWorld, ax === 'x' ? 0 : ax === 'y' ? 1 : 2);
}
export function setU(m, k, v) { const u = m.uniforms[k]; if (u) u.value = v; }

export class Rng {
    constructor(seed) { this.s = (seed >>> 0) || 1; }
    randf() {
        this.s = (this.s + 0x6D2B79F5) >>> 0;
        let t = this.s;
        t = Math.imul(t ^ t >>> 15, t | 1);
        t ^= t + Math.imul(t ^ t >>> 7, t | 61);
        return ((t ^ t >>> 14) >>> 0) / 4294967296;
    }
    randfRange(a, b) { return a + (b - a) * this.randf(); }
    randiRange(a, b) { return a + Math.floor((b - a + 1) * this.randf()); }
}
export const hashStr = (s) => { let h = 5381; for (const c of s) h = Math.imul(h, 33) + c.charCodeAt(0) | 0; return h >>> 0; };
