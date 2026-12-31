// panggung adegan 3d kecil di balik gambar ascii. bahan dan cahayanya dihitung
// satu shader ringan. adegan "x" disusun oleh x() lalu digerakkan oleh xGo(t, k).
// satuan: manusia dan robot setinggi 12 unit; kota memakai 1 unit = 1 m.
import {
    TAU, V, V2, Rng, add, fposmod, hashStr, hull, lathe, lerp, limb, mix, mul, neg, prism, rgb, setU, spin, sub, weldJoints,
} from './kit.js';
import { buildRobotMesh } from '../entities/robots.js';
import { GibranModel } from '../entities/gibranModel.js';

const CLAY_V = `
varying vec3 wp; varying vec3 wn; varying float vid; varying vec3 vcolr;
attribute vec3 color;
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void main() {
    mat4 M = modelMatrix;
    #ifdef USE_INSTANCING
    M = modelMatrix * instanceMatrix;
    #endif
    vec4 w = M * vec4(position, 1.);
    wp = w.xyz;
    mat3 R = mat3(M);
    wn = normalize(R * (normal / vec3(dot(R[0], R[0]), dot(R[1], R[1]), dot(R[2], R[2]))));
    vid = h1(M[3].xz);
    vcolr = color;
    gl_Position = projectionMatrix * viewMatrix * w;
}`;
const CLAY_F = `
precision highp float;
uniform vec3 tint; uniform float gain; uniform float vcol; uniform float glow; uniform vec3 keyDir; uniform vec3 keyCol;
uniform vec3 rimCol; uniform float amb; uniform vec3 lampPos; uniform vec3 lampCol; uniform float lampR; uniform vec2 fog;
uniform vec2 clip; uniform vec2 win; uniform float lit; uniform float wave; uniform vec3 winA; uniform vec3 winB;
uniform float burn; uniform float pool; uniform float now;
varying vec3 wp; varying vec3 wn; varying float vid; varying vec3 vcolr;
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float pw(float a, float b) { return a > 0. ? pow(max(a, 1e-5), b) : 0.; }
void main() {
    if (clip.y != 0. && (wp.y - clip.x) * clip.y > 0.) discard;
    vec3 v = cameraPosition - wp;
    float dist = length(v);
    v /= max(dist, 1e-4);
    vec3 n = normalize(wn);
    if (dot(n, v) < 0.) n = -n;
    vec3 base = tint * gain * mix(vec3(1.), vcolr, vcol);
    vec3 l = lampPos - wp;
    float ld = length(l);
    float lamp = pw(clamp(1. - ld / max(lampR, 1e-4), 0., 1.), 1.6) * (.35 + .65 * max(0., dot(n, l / max(ld, .001))));
    float nv = max(0., dot(n, v));
    vec3 c = base * (keyCol * max(0., dot(n, keyDir)) + amb * (.3 + .7 * nv));
    c += (.35 + .65 * min(vec3(1.), base)) * (rimCol * pw(clamp(1. - nv, 0., 1.), 2.2) + lampCol * lamp);
    if (win.x > 0. && abs(n.y) < .5) {
        vec2 g = vec2(abs(n.x) > abs(n.z) ? wp.z : wp.x, wp.y) / win;
        vec2 f = fract(g);
        float r = h1(floor(g) + vid * 91.);
        float reach = smoothstep(0., 24., wave - length(wp.xz) - r * 40.);
        float on = step(r, lit) * reach * step(.24, f.x) * step(.3, f.y);
        on *= .75 + .25 * sin(now * (.6 + 3. * r) + r * 40.);
        c += mix(winA, winB, step(.72, h1(floor(g) * 1.7 + 5.))) * on;
        c += vec3(1., .36, .08) * burn * exp(-wp.y * .035) * (.35 + .65 * h1(floor(vec2(g.x, g.y - now * 1.3)))) * step(.62, vid);
    }
    c += winB * .7 * (1. - smoothstep(0., 7., abs(length(wp.xz) - wave))) * step(1., win.x);
    c = mix(c, base, glow);
    c *= 1. - smoothstep(fog.x, fog.y, dist);
    if (pool > 0.) c *= pw(clamp(1. - length(wp.xz) / max(pool, 1e-4), 0., 1.), 1.5);
    gl_FragColor = vec4(clamp(c, 0., 1.), 1.);
}`;
const CLAY_U = {
    tint: [1, 1, 1], gain: 1, vcol: 1, glow: 0, keyDir: [0.4, 0.7, 0.6], keyCol: [1, 1, 1], rimCol: [0.3, 0.3, 0.3], amb: 0.1,
    lampPos: [0, 0, 0], lampCol: [0, 0, 0], lampR: 20, fog: [1000, 2000], clip: [0, 0], win: [0, 0], lit: 0, wave: 1e6,
    winA: [1, 0.69, 0.23], winB: [0.18, 0.72, 0.65], burn: 0, pool: 0, now: 0,
};

// titik yang hanyut lalu berputar ulang di dalam kotak: bintang, bara, hujan data, mobil
const DRIFT_V = `
attribute vec3 aP; attribute vec4 aS;
uniform vec3 tint; uniform vec3 tintB; uniform vec3 box; uniform vec3 vel; uniform vec3 sway; uniform vec2 dotSize;
uniform float power; uniform float twinkle; uniform float now;
varying float a; varying vec3 col;
void main() {
    vec4 s = aS;
    vec3 p = aP + vel * now * (.55 + .9 * s.x) + sway * sin(now * (.5 + s.y) + s.z * 6.283);
    p = mod(p + box * .5, box) - box * .5;
    vec3 e = abs(p) / (box * .5 + .001);
    a = 1. - smoothstep(.82, 1., max(e.x, max(e.y, e.z)));
    a *= mix(1., .5 + .5 * sin(now * (1. + 4. * s.y) + s.z * 40.), twinkle);
    col = mix(tint, tintB, step(.6, s.w)) * power;
    vec3 right = vec3(viewMatrix[0].x, viewMatrix[1].x, viewMatrix[2].x);
    vec3 up = vec3(viewMatrix[0].y, viewMatrix[1].y, viewMatrix[2].y);
    if (dotSize.y > dotSize.x * 1.5) {
        up = normalize(vel);
        right = normalize(cross(up, vec3(viewMatrix[0].z, viewMatrix[1].z, viewMatrix[2].z)) + vec3(.0001));
    }
    float k = .6 + .8 * s.y;
    vec3 at = p + right * position.x * dotSize.x * k + up * position.y * dotSize.y * k;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(at, 1.);
}`;
const DRIFT_F = `
precision highp float;
varying float a; varying vec3 col;
void main() { gl_FragColor = vec4(clamp(col * a, 0., 1.), 1.); }`;
const DRIFT_U = {
    tint: [1, 1, 1], tintB: [1, 1, 1], box: [100, 100, 100], vel: [0, 0, 0], sway: [0, 0, 0], dotSize: [1, 1], power: 1, twinkle: 0.4, now: 0,
};

// kerucut lampu sorot, jejak uap, dan jalur data
const BEAM_V = `
varying vec2 vUv;
void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }`;
const BEAM_F = `
precision highp float;
uniform vec3 tint; uniform float power; uniform float flow; uniform float now;
varying vec2 vUv;
void main() {
    float v = flow > 0. ? (1. - vUv.y) * .5 : vUv.y * .5;
    float k = flow > 0. ? .22 + smoothstep(.7, 1., fract(v * flow - now * .45)) : pow(max(1. - v, 1e-5), 1.4);
    gl_FragColor = vec4(clamp(tint * power * k, 0., 1.), 1.);
}`;
const BEAM_U = { tint: [1, 1, 1], power: 0.4, flow: 0, now: 0 };

const CLAY = { vertexShader: CLAY_V, fragmentShader: CLAY_F, defs: CLAY_U, side: 2 };
const GLOWY = { side: 2, transparent: true, blending: 2, depthWrite: false };
const DRIFT = { vertexShader: DRIFT_V, fragmentShader: DRIFT_F, defs: DRIFT_U, ...GLOWY };
const BEAM = { vertexShader: BEAM_V, fragmentShader: BEAM_F, defs: BEAM_U, ...GLOWY };

export const TEAL = V(0.18, 0.72, 0.65);
export const AMBER = V(1, 0.69, 0.23);
export const EMBER = V(1, 0.42, 0.12);
export const RED = V(1, 0.2, 0.14);
export const PALE = V(0.85, 0.82, 0.77);
// android sipil: kulit pucat dan mata teal, sebelum dijadikan prajurit
export const CIVIL = { eye: TEAL, gain: 1.25, tint: V(0.92, 0.95, 0.98), vcol: 0.4 };

// garis luar pulau dalam bujur dan lintang
const ISLES = [
    [95.3, 5.6, 97.5, 5.2, 98.3, 4.2, 100.3, 2.6, 101.5, 1.8, 103.0, 0.6, 103.8, -1.0, 104.6, -1.9, 105.9, -2.8, 106.0, -3.6, 105.8, -5.8, 104.6, -5.9, 103.4, -4.9, 102.2, -3.7, 101.0, -2.5, 100.3, -0.9, 99.1, 0.3, 98.6, 1.8, 97.3, 3.2, 95.6, 4.6],
    [105.2, -6.8, 106.1, -5.9, 107.0, -5.95, 108.3, -6.3, 108.6, -6.8, 110.4, -6.9, 110.9, -6.4, 111.6, -6.7, 112.7, -6.9, 113.0, -7.6, 114.4, -7.7, 114.5, -8.7, 113.2, -8.3, 111.0, -8.3, 109.3, -7.75, 107.8, -7.7, 106.5, -7.4],
    [109.0, 1.5, 109.6, 2.0, 110.3, 1.7, 111.4, 2.4, 113.0, 3.2, 114.0, 4.5, 115.3, 5.4, 116.8, 6.9, 119.2, 5.2, 117.7, 4.1, 117.9, 2.5, 119.0, 0.9, 117.6, 0.3, 116.6, -1.5, 116.3, -3.0, 114.7, -4.1, 113.0, -3.2, 111.7, -3.4, 110.2, -2.9, 110.0, -1.3, 109.1, -0.2],
    [119.8, 0.5, 121.0, 1.3, 123.3, 0.9, 124.6, 1.6, 125.1, 1.5, 124.3, 0.4, 123.0, 0.5, 120.9, 0.5, 120.1, -0.8, 121.3, -0.9, 123.2, -0.8, 123.3, -1.1, 121.6, -1.9, 122.3, -3.2, 122.8, -4.3, 121.5, -4.7, 120.9, -2.8, 120.3, -3.0, 120.4, -5.5, 119.5, -5.5, 119.5, -3.5, 118.8, -2.7, 119.3, -1.3],
    [131.0, -0.8, 132.5, -0.4, 134.1, -0.8, 134.3, -2.3, 135.0, -3.3, 137.0, -1.8, 139.0, -2.0, 141.0, -2.6, 141.0, -9.1, 139.9, -8.1, 138.5, -8.3, 138.8, -7.0, 138.0, -5.5, 135.5, -4.5, 133.0, -4.1, 132.7, -2.9, 133.7, -2.4, 132.2, -2.2],
    [114.5, -8.1, 115.7, -8.2, 115.2, -8.9], [116.0, -8.2, 119.1, -8.2, 119.0, -8.95, 116.0, -8.95], [119.9, -8.2, 122.9, -8.1, 122.8, -8.8, 119.9, -8.9], [123.5, -10.4, 125.2, -8.7, 127.2, -8.3, 125.0, -9.6], [119.0, -9.4, 120.8, -10.0, 120.2, -10.5, 119.0, -9.9],
    [127.4, 1.2, 128.0, 1.9, 128.6, 1.2, 127.9, 0.2, 128.3, -0.9, 127.5, -0.6], [128.0, -2.8, 130.7, -3.0, 130.5, -3.6, 128.0, -3.5],
];

const vec = (a) => Array.isArray(a) ? (a.length === 2 ? V2(a[0], a[1]) : V(a[0], a[1], a[2])) : a;
const camel = (s) => s.replace(/_(\w)/g, (_, c) => c.toUpperCase());

function white(g) {
    if (!g.attributes.color) {
        const n = g.attributes.position.count;
        g.setAttribute('color', new THREE.BufferAttribute(new Float32Array(n * 3).fill(1), 3));
    }
    return g;
}

export class AsciiStage {
    constructor() {
        this.scene = new THREE.Scene();
        this.scene.background = new THREE.Color(0);
        this.root = new THREE.Group();
        this.scene.add(this.root);
        this.cam = new THREE.PerspectiveCamera(45, 1, 0.5, 1600);
        this.scene.add(this.cam);
        this.label = ''; this.labelAt = V(); this.labelCol = rgb('#2fb8a6');
        this.feed = {}; this.name = ''; this.mats = []; this.light = {}; this.n = {}; this.rng = new Rng(1);
    }

    build(name, seed = 0) {
        this.clear();
        this.n = {}; this.label = ''; this.name = camel(name);
        this.rng = new Rng(seed || hashStr(name));
        this.light = { keyDir: V(0.45, 0.65, 0.6), keyCol: PALE, rimCol: mul(PALE, 0.35), amb: 0.12, fog: V2(900, 1500) };
        this[this.name]();
        this.light.keyDir = this.light.keyDir.clone().normalize();
        for (const m of this.mats) for (const k in this.light) if (!m.own.includes(k)) setU(m, k, this.light[k]);
        return this;
    }

    // t = detik sejak adegan mulai, k = kemajuannya 0..1 yang sudah dihaluskan
    update(t, k) {
        for (const m of this.mats) m.uniforms.now.value = t;
        this[this.name + 'Go'](t, k);
    }

    clear() {
        this.root.traverse(o => { if (o.isMesh) { o.geometry.dispose(); if (o.dispose) o.dispose(); } });
        for (const m of this.mats) m.dispose();
        this.mats = [];
        this.root.clear();
    }

    // --- alat bantu

    mat(kind, o) {
        const { defs, ...rest } = kind, uniforms = {};
        for (const k in defs) uniforms[k] = { value: vec(o[k] ?? defs[k]) };
        const m = new THREE.ShaderMaterial({ ...rest, uniforms });
        m.own = Object.keys(o);
        this.mats.push(m);
        return m;
    }

    clay(tint, o = {}) { return this.mat(CLAY, { tint, ...o }); }
    all(key, v) { for (const m of this.mats) setU(m, key, v); }

    look(from, at, fov) {
        this.cam.fov = fov;
        this.cam.position.copy(from);
        this.cam.lookAt(at);
        this.cam.updateProjectionMatrix();
    }

    node(host, pos) {
        const n = new THREE.Group();
        n.rotation.order = 'YXZ';
        if (pos) n.position.copy(pos);
        host.add(n);
        return n;
    }

    put(host, geo, mat, pos, rot) {
        const m = new THREE.Mesh(white(geo), mat);
        m.rotation.order = 'YXZ';
        if (pos) m.position.copy(pos);
        if (rot) m.rotation.set(rot.x * Math.PI / 180, rot.y * Math.PI / 180, rot.z * Math.PI / 180);
        host.add(m);
        return m;
    }

    box(host, size, mat, pos, rot) { return this.put(host, new THREE.BoxGeometry(size.x, size.y, size.z), mat, pos, rot); }
    ball(host, r, mat, pos, seg = 16) { return this.put(host, new THREE.SphereGeometry(r, seg, Math.max(3, seg >> 1)), mat, pos); }
    torus(host, r, w, mat, pos) { return this.put(host, new THREE.TorusGeometry(r, w, 6, 40).rotateX(Math.PI / 2), mat, pos); }

    // pangkal di titik nol, memanjang ke +y
    beam(host, r0, r1, h, tint, power, flow = 0) {
        const g = new THREE.CylinderGeometry(r1, r0, h, 12, 1, true).translate(0, h * 0.5, 0);
        return this.put(this.node(host), g, this.mat(BEAM, { tint, power, flow }));
    }

    drift(host, count, o, pos) {
        const g = new THREE.InstancedBufferGeometry(), P = new Float32Array(count * 3), S = new Float32Array(count * 4);
        g.setAttribute('position', new THREE.BufferAttribute(new Float32Array([-0.5, -0.5, 0, 0.5, -0.5, 0, 0.5, 0.5, 0, -0.5, 0.5, 0]), 3));
        g.setIndex([0, 1, 2, 0, 2, 3]);
        for (let i = 0; i < count; i++) {
            P[i * 3] = (this.rng.randf() - 0.5) * o.box.x; P[i * 3 + 1] = (this.rng.randf() - 0.5) * o.box.y; P[i * 3 + 2] = (this.rng.randf() - 0.5) * o.box.z;
            for (let j = 0; j < 4; j++) S[i * 4 + j] = this.rng.randf();
        }
        g.setAttribute('aP', new THREE.InstancedBufferAttribute(P, 3));
        g.setAttribute('aS', new THREE.InstancedBufferAttribute(S, 4));
        g.instanceCount = count;
        const m = new THREE.Mesh(g, this.mat(DRIFT, { tintB: o.tint, ...o }));
        m.frustumCulled = false; m.userData.drift = true;
        if (pos) m.position.copy(pos);
        host.add(m);
        return m;
    }

    instanced(geo, mat, n) {
        const m = new THREE.InstancedMesh(white(geo), mat, n);
        m.frustumCulled = false;
        this.root.add(m);
        return m;
    }

    // gedung kotak dalam satu gambar: tiap entri [pusat, lebar, tinggi, dalam]
    blocks(list, mat) {
        const m = this.instanced(new THREE.BoxGeometry(1, 1, 1), mat, list.length), M = new THREE.Matrix4();
        list.forEach((e, i) => m.setMatrixAt(i, M.makeScale(e[1], e[2], e[3]).setPosition(e[0].x, e[0].y + e[2] * 0.5, e[0].z)));
        return m;
    }

    // robot kelas c/b/a dari model game, dicat ulang untuk adegan ini
    robot(host, cls, pos, yaw, o = {}) {
        const r = buildRobotMesh(cls, true);
        host.add(r.group);
        r.group.rotation.order = 'YXZ';
        r.group.position.copy(pos);
        r.group.rotation.y = yaw;
        return { group: r.group, rig: r.rig, paint: this.paint(r.group, o) };
    }

    paint(g, o = {}) {
        const solid = this.clay(o.tint ?? V(1, 1, 1), { gain: o.gain ?? 2.7, vcol: o.vcol ?? 1, amb: o.amb ?? this.light.amb, fog: o.fog ?? this.light.fog });
        const glow = this.clay(o.eye ?? V(1, 1, 1), { glow: 1, vcol: o.eye ? 0 : 1, gain: 1.25 });
        weldJoints(g, solid, glow);
        return [solid, glow];
    }

    monas(host, stone, flame) {
        const g = this.node(host);
        hull(g, stone, [[0, 24, 24, 0.05], [3, 23, 23, 0.05], [3.1, 9, 9, 0.05], [9, 10, 10, 0.05], [13, 16, 16, 0.05], [17, 23, 23, 0.05], [19.5, 23, 23, 0.05]]);
        hull(g, stone, [[19.5, 7, 7, 0.05], [26, 4.6, 4.6, 0.05], [60, 3.1, 3.1, 0.05], [113, 2, 2, 0.05]]);
        hull(g, stone, [[112, 2.1, 2.1, 0.05], [115, 6.2, 6.2, 0.05], [118.5, 6.2, 6.2, 0.05]]);
        lathe(g, flame, [[0, 118], [3.2, 119], [4.6, 122.5], [3.4, 127], [1.4, 131.5], [0, 135]], 10);
        return g;
    }

    stride(rig, ph, amp) {
        for (const e of [['L', ph], ['R', ph + Math.PI]]) {
            const th = e[1];
            rig['thigh' + e[0]].rotation.x = -Math.sin(th) * amp;
            rig['shin' + e[0]].rotation.x = amp * (0.25 + 1.15 * Math.pow(Math.max(0, Math.cos(th - 0.15)), 1.5));
            rig['ankle' + e[0]].rotation.x = -0.25 * amp * Math.max(0, Math.cos(th - 0.15));
        }
        rig.inner.position.y = -0.28 * amp * Math.abs(Math.sin(ph));
        rig.inner.rotation.z = -0.05 * Math.cos(ph);
    }

    // Warga atau teknisi: sendi lengan dan kepala dikembalikan.
    person(host, pos, yaw, coat) {
        const g = this.node(host, pos);
        g.rotation.y = yaw;
        const cloth = this.clay(coat);
        const dark = this.clay(V(0.46, 0.48, 0.52));
        const skin = this.clay(V(0.98, 0.76, 0.58), { amb: 0.3 });
        for (const s of [-1, 1]) {
            limb(g, dark, V(s * 0.75, 6, 0), V(s * 0.85, 0.5, 0), 0.85, 0.5);
            this.box(g, V(0.9, 0.6, 2), dark, V(s * 0.88, 0.3, 0.4));
        }
        hull(g, cloth, [[4.2, 1.7, 1.1], [6, 1.45, 0.95], [8.6, 1.9, 1.05], [9.7, 1.5, 0.8], [10.1, 0.6, 0.5]]);
        const head = this.node(g, V(0, 10.2, 0.1));
        this.ball(head, 1.1, skin, V(0, 1.1, 0), 12);
        lathe(head, this.clay(AMBER, { gain: 1.05, amb: 0.25 }), [[0, 1.5], [1.75, 1.5], [1.7, 1.75], [1.3, 1.85], [1.15, 2.5], [0.6, 2.95], [0, 3.05]], 12);
        const arms = [];
        for (const s of [-1, 1]) {
            const sh = this.node(g, V(s * 2, 9.2, 0));
            limb(sh, cloth, V(), V(0, -2.6, 0), 0.6, 0.5);
            const el = this.node(sh, V(0, -2.6, 0));
            limb(el, cloth, V(), V(0, -2.3, 0), 0.5, 0.38);
            this.ball(el, 0.45, skin, V(0, -2.6, 0), 8);
            arms.push([sh, el]);
        }
        return { group: g, head: head, arms: arms };
    }

    skyline(n, near, far, tall) {
        const out = [];
        while (out.length < n) {
            const a = this.rng.randf() * TAU;
            const r = lerp(near, far, Math.sqrt(this.rng.randf()));
            const p = V(Math.cos(a) * r, 0, Math.sin(a) * r);
            // lorong jalan dan garis pandang ke tugu tetap kosong
            if (Math.abs(p.x) < 24 && p.z > 0 || Math.abs(p.z) < 14 || p.z > 120) {
                continue;
            }
            const h = lerp(14, tall, Math.pow(this.rng.randf(), 2.2)) * lerp(0.75, 1.25, r / far);
            out.push([p, this.rng.randfRange(15, 30), h, this.rng.randfRange(15, 30)]);
            if (this.rng.randf() < 0.3) {
                out.push([add(p, V(0, h, 0)), 6, h * 0.16, 6]);
            }
        }
        return out;
    }

    // Benda yang bergeser melewati kamera lalu muncul lagi di ujung: [simpul, z awal].
    // travel bertambah = benda menjauh ke -z, jadi tokoh yang menghadap +z terlihat maju
    pass(list, travel, near, span) {
        for (const e of list) {
            e[0].position.z = near - fposmod(add(e[1], travel), span);
        }
    }

    // Titik-titik lengkung antara dua tempat; dinyalakan berurutan.
    arc(a, b, high, n, tint, r = 1) {
        const out = [];
        for (let i = 0; i < n; i++) {
            const u = i / (n - 1);
            const m = this.clay(tint, { glow: 1, vcol: 0, gain: 0 });
            this.ball(this.root, r, m, add(mix(a, b, u), V(0, high * 4 * u * (1 - u), 0)), 6);
            out.push(m);
        }
        return out;
    }

    trace(dots, head, t) {
        for (let i = 0; i < dots.length; i++) {
            const on = (i / dots.length < head ? 1 : 0);
            setU(dots[i], 'gain', on * (0.7 + 0.8 * Math.pow(0.5 + 0.5 * Math.sin(i * 0.7 - t * 8), 4)));
        }
    }

    feather(host, mat, w, l) {
        return prism(host, mat, [V2(-w * 0.35, 0), V2(w * 0.35, 0), V2(w * 0.5, -l * 0.62), V2(w * 0.12, -l), V2(-w * 0.3, -l * 0.86), V2(-w * 0.5, -l * 0.5)], 0.5, V(), V(), 0.12);
    }

    // Condong dari pinggul, bukan dari telapak kaki.
    lean(h, a, dy = 0) {
        h.up.rotation.x = a;
        h.up.position.copy(V(0, 6 + dy - 6 * Math.cos(a), -6 * Math.sin(a)));
    }

    // Lari atau jalan: ph fase langkah, amp panjang langkah.
    run(h, ph, amp) {
        for (let i = 0; i < 2; i++) {
            const th = ph + Math.PI * i;
            spin(h.legs[i][0], V(-Math.sin(th) * amp, 0, 0));
            h.legs[i][1].rotation.x = amp * (0.25 + 1.25 * Math.pow(Math.max(0, Math.cos(th - 0.15)), 1.5));
            if (h.arms) {
                spin(h.arms[i][0], V(Math.sin(th) * amp * 0.95 + 0.1, 0, (i ? 0.14 : -0.14)));
                h.arms[i][1].rotation.x = -1.15 * Math.min(1, amp * 1.3) - 0.2;
            }
        }
        this.lean(h, amp * 0.22, -0.45 * amp * Math.abs(Math.sin(ph)));
        h.g.position.y = 0.5 * amp * Math.abs(Math.cos(ph));
    }

    scarf(h, t, wind = 1) {
        for (const e of h.tails) {
            const j = e[2];
            const w = add(t * 5.2 * wind - j * 0.95, mul(e[1], 1.4));
            spin(e[0], V(0, add(mul(h.sway[0], Math.sin(w)), (j === 0 ? h.sway[1] : 0)), add(0.12 * Math.sin(w * 0.8), (j === 0 ? h.sway[2] : 0.05))));
        }
    }

    bird(host, gold, plate, dark) {
        this.n.core = this.clay(TEAL, { glow: 1, vcol: 0, gain: 1.3 });
        this.n.pale = this.clay(PALE);
        const b = this.node(host);
        this.n.bird = b;
        hull(b, gold, [[-13, 2, 1.6], [-8, 4.6, 3.6], [0, 6.6, 4.8], [6, 6.2, 4.4], [10, 3.4, 3], [13, 2.6, 2.6]]);
        // perisai dada
        prism(b, this.n.pale, [V2(-4.2, 6.2), V2(4.2, 6.2), V2(4.6, 0.6), V2(0, -6.4), V2(-4.6, 0.6)], 1.6, V(0, 0, 4.9), V(-4, 0, 0), 0.6);
        prism(b, this.n.core, [V2(0, 3), V2(2.6, 1.4), V2(2.6, -1.4), V2(0, -3), V2(-2.6, -1.4), V2(-2.6, 1.4)], 0.7, V(0, 1.2, 6.1), V(-4, 0, 0), 0.2);
        for (let i = 0; i < 3; i++) {
            for (const s of [-1, 1]) {
                prism(b, dark, [V2(0, 0), V2(s * 2.6, 0.8), V2(s * 2.2, -1.4), V2(0, -2.2)], 0.8, V(0, -6.6 - i * 2, 3.6 - i * 0.8), V(), 0.2);
            }
        }
        const hd = this.node(b, V(0, 13.5, 0.6));
        this.n.head = hd;
        hull(hd, this.n.pale, [[-1.6, 2.3, 2.3], [1.4, 2.7, 3, 0.3, 0, 0.4], [4, 2.3, 2.6, 0.3, 0, 0.6], [5.4, 1, 1.2]]);
        prism(hd, plate, [V2(2.4, 3.4), V2(5.4, 3), V2(7.4, 1.6), V2(7.6, -0.6), V2(6.4, 0.5), V2(2.6, 0.7)], 1.7, V(), V(), 0.4, 'x');
        for (const s of [-1, 1]) {
            this.box(hd, V(0.9, 0.7, 1.7), this.n.core, V(s * 2.2, 2.7, 1.9));
        }
        for (let i = 0; i < 5; i++) {
            prism(hd, gold, [V2(-0.6, 0), V2(0.6, 0), V2(0.25, 4.6 - Math.abs(i - 2) * 0.7), V2(-0.25, 4)], 0.4, V(0, 4.6, -0.4 - i * 0.5), V(-18 - i * 13, 0, 0), 0.1);
        }
        const tail = this.node(b, V(0, -11, -1));
        this.n.tail = [];
        for (let i = 0; i < 9; i++) {
            const f = this.node(tail);
            this.feather(f, (i % 2 === 0 ? gold : plate), 2.6, 19 - Math.abs(i - 4) * 1.2);
            this.n.tail.push(f);
        }
        for (const s of [-1, 1]) {
            limb(b, dark, V(s * 2.6, -9, 1.2), V(s * 4.2, -14, 3), 1.2, 0.8);
            for (let c = 0; c < 3; c++) {
                limb(b, plate, V(s * 4.2, -14, 3), V(s * 4.2 + (c - 1) * 1.5, -17.4, 4.6), 0.55, 0.1, 5);
            }
        }
        this.n.wings = [];
        for (const s of [-1, 1]) {
            const sh = this.node(b, V(s * 5.4, 7, -0.6));
            sh.scale.x = s;
            limb(sh, gold, V(), V(12, 0, 0), 2.2, 1.6);
            const el = this.node(sh, V(12, 0, 0));
            limb(el, gold, V(), V(14, 0, 0), 1.6, 1.1);
            const wr = this.node(el, V(14, 0, 0));
            this.ball(el, 1.9, this.n.core, V(0, 0, 0.6), 10);
            const fe = [];
            for (let i = 0; i < 7; i++) {
                const f = this.node(sh, V(0.8 + i * 1.8, -0.6, -0.5 - 0.05 * i));
                this.feather(f, (i % 2 ? plate : gold), 1.75, 13 + i * 0.7);
                fe.push([f, -0.02 * i, 0.1]);
            }
            for (let i = 0; i < 8; i++) {
                const f = this.node(el, V(0.6 + i * 1.8, -0.5, -0.6 - 0.05 * i));
                this.feather(f, (i % 2 ? gold : plate), 1.75, 18 + i * 0.9);
                fe.push([f, 0.06 + 0.035 * i, 0.3]);
            }
            for (let i = 0; i < 9; i++) {
                const f = this.node(wr, V(-0.4, 0, -1 - 0.05 * i));
                this.feather(f, (i % 2 ? plate : gold), 2.1, 27 - Math.abs(i - 4) * 1.1);
                fe.push([f, 0.32 + 0.17 * i, 1]);
            }
            for (let i = 0; i < 9; i++) {
                const f = this.node((i < 4 ? sh : el), V(1.4 + (i < 4 ? i : i - 4) * 2.7, 0.2, 0.9));
                this.feather(f, this.n.pale, 2, 6);
                fe.push([f, 0.05, 0.1]);
            }
            this.n.wings.push([sh, el, wr, fe, s]);
        }
    }

    birdPose(t, open) {
        const flap = Math.sin(t * 1.35) * open;
        for (const w of this.n.wings) {
            spin(w[0], V(0, mul(mul(neg(w[4]), lerp(0.9, 0.12, open)), 1), mul(w[4], (lerp(-1.05, 0.72, open) + flap * 0.13))));
            w[1].rotation.z = lerp(-0.5, -0.3, open) - 0.12 * Math.sin(t * 1.35 - 0.7) * open;
            w[2].rotation.z = lerp(-0.8, 0.12, open) - 0.15 * Math.sin(t * 1.35 - 1.2) * open;
            for (const f of w[3]) {
                f[0].rotation.z = sub(mul(f[1], lerp(0.12, 1, open)), mul(mul(mul(0.05, f[2]), Math.sin(t * 1.35 - 1.6)), open));
            }
        }
        for (let i = 0; i < 9; i++) {
            this.n.tail[i].rotation.z = (i - 4) * lerp(0.03, 0.2, open);
        }
        this.n.bird.position.y = 2 * Math.sin(t * 1.35 - 1.9) * open - 2;
    }

    geo(lon, lat, y = 0) { return V((lon - 118) * 7, y, -(lat + 2) * 7); }

    // peta nusantara dari kotak-kotak kecil
    map(mat, step = 0.52) {
        const out = [];
        for (const isle of ISLES) {
            let x0 = 999, y0 = 999, x1 = -999, y1 = -999;
            for (let i = 0; i < isle.length; i += 2) {
                x0 = Math.min(x0, isle[i]); x1 = Math.max(x1, isle[i]); y0 = Math.min(y0, isle[i + 1]); y1 = Math.max(y1, isle[i + 1]);
            }
            const inside = (x, y) => {
                let c = false;
                for (let i = 0, j = isle.length - 2; i < isle.length; j = i, i += 2)
                    if ((isle[i + 1] > y) !== (isle[j + 1] > y) && x < (isle[j] - isle[i]) * (y - isle[i + 1]) / (isle[j + 1] - isle[i + 1]) + isle[i]) c = !c;
                return c;
            };
            for (let i = 0; i < ((x1 - x0) / step | 0) + 2; i++) for (let j = 0; j < ((y1 - y0) / step | 0) + 2; j++) {
                const x = (Math.floor(x0 / step) + i) * step, y = (Math.floor(y0 / step) + j) * step;
                if (inside(x, y)) out.push([this.geo(x, y), step * 5.6, this.rng.randfRange(0.8, 2.6), step * 5.6]);
            }
        }
        return this.blocks(out, mat);
    }

    // menaruh lengan dua ruas (panjang sama) dari a ke b dalam ruang dunia
    reach(up, lo, a, b, l, bend) {
        const d = b.clone().sub(a).clampLength(0, l * 1.98), u = d.clone().normalize();
        const mid = a.clone().addScaledVector(d, 0.5)
            .addScaledVector(bend.clone().addScaledVector(u, -bend.dot(u)).normalize(), Math.sqrt(Math.max(0, l * l - d.lengthSq() * 0.25)));
        const set = (n, at, dir) => {
            n.parent.updateWorldMatrix(true, false);
            const M = new THREE.Matrix4().compose(at, new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), dir.normalize()), V(1, 1, 1));
            M.premultiply(new THREE.Matrix4().copy(n.parent.matrixWorld).invert()).decompose(n.position, n.quaternion, n.scale);
        };
        set(up, a, mid.clone().sub(a));
        set(lo, mid, a.clone().add(d).sub(mid));
    }

    ridge(z, base, amp, seedX, mat) {
        const h = (x) => {
            const u = x * 0.011 + seedX;
            return base + amp * (0.55 * Math.sin(u * 1.7) + 0.32 * Math.sin(u * 4.3 + 1) + 0.17 * Math.abs(Math.sin(u * 11)) + 0.1 * Math.sin(u * 23));
        };
        const pos = [], nor = [];
        for (let i = 0; i < 90; i++) {
            const x0 = -460 + 920 * i / 90, x1 = -460 + 920 * (i + 1) / 90;
            const a = V(x0, h(x0), z), b = V(x1, h(x1), z), c = V(x1, -90, z + 60), d = V(x0, -90, z + 60);
            const n = b.clone().sub(a).cross(d.clone().sub(a)).normalize().negate();
            for (const v of [a, b, c, a, c, d]) { pos.push(v.x, v.y, v.z); nor.push(n.x, n.y, n.z); }
        }
        const g = new THREE.BufferGeometry();
        g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(pos), 3));
        g.setAttribute('normal', new THREE.BufferAttribute(new Float32Array(nor), 3));
        this.put(this.root, g, mat);
    }

    // "armed" memegang senapan; tanpa itu bahu dan siku bisa diayun untuk berlari
    gibran(host, armed = true) {
        const g = this.node(host), h = new GibranModel(), legs = [], arms = [];
        let gun = null;
        for (const s of [-1, 1]) {
            const hip = this.node(g, V(s * 0.75, 6, 0));
            spin(hip, V(s < 0 ? -0.12 : 0.1, 0, s * 0.09));
            h.thigh(this.node(hip, V(s * 0.18, -0.05, 0)), s);
            const knee = this.node(hip, V(0, -2.6, 0));
            knee.rotation.x = 0.1;
            h.shin(this.node(knee, V(s * 0.18, -0.18, 0)), s);
            h.boot(this.node(knee, V(s * 0.18, -2.32, 0)));
            legs.push([hip, knee]);
        }
        const up = this.node(g), body = this.node(up, V(0, 5.4, 0));
        body.scale.set(0.9, 0.98, 0.94);
        h.upper(body);
        const head = this.node(up, V(0, 9.9, 0));
        head.scale.setScalar(0.96);
        h.head(head);
        if (armed) {
            gun = this.node(up, V(0.2, 7.6, 2));
            spin(gun, V(0.62, -0.95, 0));
            h.wpnRifle(gun);
        }
        for (const [tag, a, b, bend] of [['L', V(-1.55, 9.1, 0.35), V(-1.3, 6.9, 2.9), V(-1, -0.5, -0.2)], ['R', V(1.6, 9.1, 0.15), V(0.7, 7.7, 1.6), V(1, -0.6, -0.5)]]) {
            const sd = tag === 'L' ? -1 : 1;
            if (!armed) {
                const sh = this.node(up, a), el = this.node(sh, V(0, -2.1, 0));
                for (const [n0, build] of [[sh, (n) => h.armUp(n, sd)], [el, (n) => h.armLo(n)]]) {
                    const n = this.node(n0, V(0, -1.05, 0));
                    n.rotation.x = Math.PI;
                    n.scale.y = 2.1;
                    build(n);
                }
                h.elbow(this.node(el));
                const hand = this.node(el, V(0, -2.1, 0));
                h.hand(hand);
                arms.push([sh, el, hand]);
                continue;
            }
            const mid = a.clone().add(b).multiplyScalar(0.5).addScaledVector(bend.normalize(), 1.25);
            for (const [p, q, build] of [[a, mid, (n) => h.armUp(n, sd)], [mid, b, (n) => h.armLo(n)]]) {
                const n = this.node(up, p.clone().add(q).multiplyScalar(0.5)), d = q.clone().sub(p);
                n.scale.y = d.length();
                n.quaternion.setFromUnitVectors(V(0, 1, 0), d.normalize());
                build(n);
            }
            h.elbow(this.node(up, mid));
            h.hand(this.node(up, b));
        }
        this.paint(g, { gain: 1.9, amb: 0.42 });
        // ujung syal amber berkibar
        const tails = [];
        for (let i = 0; i < 2; i++) {
            let link = this.node(up, V(-0.5 + i * 0.9, 9.5, -1.1));
            const cloth = this.clay(AMBER, { vcol: 0, gain: 1.05 });
            for (let j = 0; j < 5; j++) {
                const w = 0.55 - j * 0.06;
                prism(link, cloth, [V2(0, -w), V2(0, w), V2(1.25, w * 0.9), V2(1.25, -w * 0.9)], 0.16, null, null, 0.03);
                tails.push([link, i, j]);
                link = this.node(link, V(1.2, 0, 0));
            }
        }
        return { g, up, head, tails, gun, legs, arms: arms.length ? arms : null, sway: [0.34, 0.5, -0.35] };
    }

    // satu rangka jadi acuan pose untuk satu barisan; tiap ruas tubuhnya satu gambar berulang
    legion(cls, spots, o = {}) {
        const lead = this.robot(this.root, cls, V(), 0, o), parts = [];
        lead.group.visible = false;
        lead.group.traverse(n => { if (n.isMesh) parts.push(n); });
        return {
            rig: lead.rig, group: lead.group, paint: lead.paint, spots, turn: 0,
            parts: parts.map(n => [n, this.instanced(n.geometry, n.material, spots.length)]),
        };
    }

    march(l, shift = V()) {
        l.group.updateMatrixWorld(true);
        const base = new THREE.Matrix4().copy(l.group.matrixWorld).invert(), M = new THREE.Matrix4();
        if (l.turn) base.premultiply(new THREE.Matrix4().makeRotationY(l.turn));
        for (const [n, out] of l.parts) {
            M.multiplyMatrices(base, n.matrixWorld);
            const e = M.elements, x = e[12] + shift.x, y = e[13] + shift.y, z = e[14] + shift.z;
            for (let i = 0; i < l.spots.length; i++) {
                const s = l.spots[i];
                M.setPosition(x + s.x, y + s.y, z + s.z);
                out.setMatrixAt(i, M);
            }
            out.instanceMatrix.needsUpdate = true;
        }
    }
}
