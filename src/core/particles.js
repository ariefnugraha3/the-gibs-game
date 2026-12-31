// partikel api, asap, percikan, debu: satu draw call, gerak dihitung di gpu.
// cpu hanya menulis saat partikel lahir. tanpa cahaya nyata dan tanpa tekstur baru.
import { gfxReady, gfxNoise } from './gfx.js';

const MAX = 1100, ST = 20;
const FIRE = 0, SMOKE = 1, SPARK = 2, DUST = 3, GLOW = 4;

let mesh = null, motes = null, buf = null, ibuf = null, head = 0, lo = MAX, hi = -1, clock = 0, lastDeath = 0;
const U = { uT: { value: 0 }, uNz: { value: null }, uAsp: { value: 1.7 } };
const MU = {
    uT: { value: 0 }, uF: { value: null }, uBox: { value: null }, uV: { value: null }, uC: { value: null }, uS: { value: null },
};

const VERT = `
attribute vec3 aP; attribute vec3 aV; attribute vec4 aL; attribute vec4 aK; attribute vec4 aC; attribute vec2 aX;
uniform float uT;
varying vec2 vUv; varying vec4 vC; varying vec4 vK;
void main() {
    float t = uT - aL.x, k = t / aL.y;
    vUv = position.xy; vC = aC; vK = vec4(aK.x, clamp(k, 0., 1.), aK.y, 1.);
    if (t < 0. || k >= 1.) { gl_Position = vec4(2., 2., 2., 1.); return; }
    float d = max(aK.w, .001), e = (1. - exp(-d * t)) / d;
    vec3 p = aP + aV * e; p.y += .5 * aK.z * t * t;
    vec3 v = aV * exp(-d * t); v.y += aK.z * t;
    float s = mix(aL.z, aL.w, 1. - (1. - k) * (1. - k));
    if (aK.x == 2.) p.y = max(p.y, aX.x + .3);
    else vK.w = smoothstep(-.2, .7, (p.y - aX.x) / max(s, .1));
    vec4 m = viewMatrix * vec4(p, 1.);
    vec2 q = position.xy;
    if (aK.x == 2.) {
        vec2 dir = (viewMatrix * vec4(v, 0.)).xy; float l = length(dir);
        dir = l > .01 ? dir / l : vec2(0., 1.);
        float len = min(s * 9., s + l * .035);
        m.xy += dir * q.y * len + vec2(-dir.y, dir.x) * q.x * s * .5;
    } else {
        float a = aK.y * 6.283 + aX.y * t; float c = cos(a), n = sin(a);
        m.xy += mat2(c, n, -n, c) * q * s;
        m.z += s * .35;
    }
    gl_Position = projectionMatrix * m;
}`;

const FRAG = `
precision highp float;
uniform sampler2D uNz;
varying vec2 vUv; varying vec4 vC; varying vec4 vK;
void main() {
    float r = length(vUv), k = vK.y;
    if (r > 1.) discard;
    if (vK.x == 2.) {
        float c = (1. - abs(vUv.x)) * smoothstep(1., -.6, -vUv.y) * (1. - smoothstep(.5, 1., abs(vUv.y)));
        gl_FragColor = vec4(vC.rgb * vC.a * c * (1. - k * k) * 5., 0.); return;
    }
    if (vK.x == 4.) {
        float g = pow(1. - r, 2.4);
        gl_FragColor = vec4(vC.rgb * g * vC.a * (1. - k) * (1. - k) * 3., 0.); return;
    }
    vec2 o = vec2(vK.z * 7.31, vK.z * 3.17);
    float n = texture2D(uNz, vUv * .17 + o + vec2(0., k * .05)).r * .62 + texture2D(uNz, vUv * .42 - o * 1.7 - vec2(0., k * .1)).r * .38;
    float body = 1. - r * r;
    if (vK.x == 0.) {
        float h = body * 1.25 + (n - .5) * 1.5 - k * 1.55;
        float a = smoothstep(.0, .35, h);
        float w = clamp(h * 1.15 - k * .35, 0., 1.);
        vec3 c = mix(vec3(.10, .025, .012), vec3(2.3, .52, .07), smoothstep(.05, .45, w));
        c = mix(c, vec3(4.6, 2.5, .85), smoothstep(.45, .95, w));
        float cover = mix(.35, .92, smoothstep(.25, .8, k));
        gl_FragColor = vec4(c * vC.rgb * a * vC.a * vK.w, a * cover * vC.a * vK.w); return;
    }
    float h = body * 1.1 + (n - .5) * 1.35 - .12;
    float a = smoothstep(.0, .75, h) * smoothstep(0., .12, k) * pow(1. - k, 1.3) * vC.a * vK.w;
    float lit = .72 + (n - .5) * .9 + (vUv.y * .5 - vUv.x * .25) * .5;
    vec3 c = vC.rgb * max(lit, .15);
    if (vK.x == 1.) c += vec3(1.1, .32, .05) * smoothstep(.35, .0, k) * smoothstep(.4, .9, n) * .8;
    gl_FragColor = vec4(c * a, a);
}`;

const MVERT = `
attribute vec4 aR;
uniform float uT; uniform vec3 uF; uniform vec3 uBox; uniform vec3 uV; uniform vec2 uS;
varying vec2 vUv; varying float vA;
void main() {
    vUv = position.xy;
    vec3 sw = vec3(sin(uT * .7 + aR.w * 40.), sin(uT * .9 + aR.w * 71.), cos(uT * .6 + aR.w * 53.)) * 2.4;
    vec3 q = fract(aR.xyz + (uV * uT * (.6 + aR.w * .8) + sw) / uBox - uF / uBox) - .5;
    vec3 p = uF + q * uBox; p.y = uF.y + (q.y + .5) * uBox.y;
    vec3 f = 1. - smoothstep(vec3(.34), vec3(.5), abs(q));
    float tw = .55 + .45 * sin(uT * (1.5 + aR.w * 3.) + aR.w * 90.);
    vA = f.x * f.y * f.z * mix(1., tw, uS.y);
    vec4 m = viewMatrix * vec4(p, 1.);
    m.xy += position.xy * uS.x * (.5 + aR.w);
    gl_Position = projectionMatrix * m;
}`;
const MFRAG = `
precision highp float;
uniform vec4 uC; varying vec2 vUv; varying float vA;
void main() {
    float g = 1. - length(vUv); if (g <= 0.) discard;
    gl_FragColor = vec4(uC.rgb * g * g * vA * uC.a, 0.);
}`;

function quad(count) {
    const g = new THREE.InstancedBufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(new Float32Array([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0]), 3));
    g.setIndex([0, 1, 2, 0, 2, 3]);
    g.instanceCount = count;
    return g;
}
const blend = {
    transparent: true, depthWrite: false, toneMapped: false, blending: 5, blendEquation: 100,
    blendSrc: 201, blendDst: 205, premultipliedAlpha: false,
};

export const particlesReady = () => !!mesh;

export function initParticles(scene) {
    if (mesh || !gfxReady()) return;
    U.uNz = gfxNoise();
    const g = quad(MAX);
    buf = new Float32Array(MAX * ST);
    for (let i = 0; i < MAX; i++) { buf[i * ST + 6] = -99; buf[i * ST + 7] = 0.01; }
    ibuf = new THREE.InstancedInterleavedBuffer(buf, ST, 1);
    ibuf.setUsage(THREE.DynamicDrawUsage);
    const at = (n, s, o) => g.setAttribute(n, new THREE.InterleavedBufferAttribute(ibuf, s, o));
    at('aP', 3, 0); at('aV', 3, 3); at('aL', 4, 6); at('aK', 4, 10); at('aC', 4, 14); at('aX', 2, 18);
    mesh = new THREE.Mesh(g, new THREE.ShaderMaterial({ uniforms: U, vertexShader: VERT, fragmentShader: FRAG, ...blend }));
    mesh.frustumCulled = false; mesh.renderOrder = 6; mesh.name = 'fx-particles';
    scene.add(mesh);

    MU.uF.value = new THREE.Vector3(); MU.uBox.value = new THREE.Vector3(420, 70, 420);
    MU.uV.value = new THREE.Vector3(); MU.uC.value = new THREE.Vector4(); MU.uS.value = new THREE.Vector2(1, 1);
    const mg = quad(260), r = new Float32Array(260 * 4);
    for (let i = 0; i < r.length; i++) r[i] = Math.abs(Math.sin(i * 127.1 + 311.7) * 43758.5453) % 1;
    mg.setAttribute('aR', new THREE.InstancedBufferAttribute(r, 4));
    motes = new THREE.Mesh(mg, new THREE.ShaderMaterial({ uniforms: MU, vertexShader: MVERT, fragmentShader: MFRAG, ...blend }));
    motes.frustumCulled = false; motes.renderOrder = 5; motes.name = 'fx-motes';
    scene.add(motes);
}

function emit(kind, x, y, z, vx, vy, vz, life, s0, s1, grav, drag, r, g, b, a, floor, spin = 0, delay = 0) {
    const i = head; head = (head + 1) % MAX;
    const o = i * ST;
    buf[o] = x; buf[o + 1] = y; buf[o + 2] = z; buf[o + 3] = vx; buf[o + 4] = vy; buf[o + 5] = vz;
    buf[o + 6] = clock + delay; buf[o + 7] = life; buf[o + 8] = s0; buf[o + 9] = s1;
    buf[o + 10] = kind; buf[o + 11] = Math.random(); buf[o + 12] = grav; buf[o + 13] = drag;
    buf[o + 14] = r; buf[o + 15] = g; buf[o + 16] = b; buf[o + 17] = a;
    buf[o + 18] = floor; buf[o + 19] = spin;
    if (i < lo) lo = i; if (i > hi) hi = i;
    if (clock + delay + life > lastDeath) lastDeath = clock + delay + life;
}

const R = (a, b) => a + Math.random() * (b - a);

// ledakan lengkap; s = 1 kira-kira granat 6 m
export function fxExplosion(x, y, z, s = 1, floor = y - 5) {
    if (!mesh) return;
    emit(GLOW, x, y + 2, z, 0, 0, 0, 0.22, 34 * s, 52 * s, 0, 1, 1, 0.72, 0.36, 1, floor);
    for (let i = 0; i < 13; i++) {
        const a = R(0, 6.283), v = R(8, 62) * s;
        emit(FIRE, x + Math.cos(a) * 2 * s, y + R(-1, 4) * s, z + Math.sin(a) * 2 * s, Math.cos(a) * v, R(6, 46) * s, Math.sin(a) * v,
            R(0.42, 0.85), R(4, 8) * s, R(12, 21) * s, 16, 3.4, 1, R(0.8, 1.05), 1, 1, floor, R(-1.4, 1.4), R(0, 0.07));
    }
    for (let i = 0; i < 9; i++) {
        const a = R(0, 6.283), v = R(6, 30) * s, c = R(0.028, 0.062);
        emit(SMOKE, x, y + R(1, 7) * s, z, Math.cos(a) * v, R(14, 38) * s, Math.sin(a) * v,
            R(1.3, 2.5), R(6, 10) * s, R(22, 36) * s, 4, 1.7, c * 1.1, c, c * 0.95, 0.8, floor, R(-0.6, 0.6), R(0.1, 0.32));
    }
    for (let i = 0; i < 7; i++) {
        const a = i / 7 * 6.283 + R(-0.3, 0.3), v = R(70, 120) * s;
        emit(DUST, x + Math.cos(a) * 5 * s, floor + 2 * s, z + Math.sin(a) * 5 * s, Math.cos(a) * v, R(1, 7), Math.sin(a) * v,
            R(0.7, 1.3), 5 * s, R(15, 23) * s, 3, 3.6, 0.17, 0.145, 0.115, 0.5, floor, R(-0.8, 0.8));
    }
    for (let i = 0; i < 26; i++) {
        const a = R(0, 6.283), v = R(50, 190) * s;
        emit(SPARK, x, y, z, Math.cos(a) * v, R(30, 130) * s, Math.sin(a) * v, R(0.4, 1.15), R(0.5, 0.95), 0.25, -150, 1.1,
            1, R(0.42, 0.75), 0.16, 1, floor);
    }
}

export function fxSparks(x, y, z, n = 6, floor = y - 8, dx = 0, dz = 0, power = 1, r = 1, g = 0.62, b = 0.22) {
    if (!mesh) return;
    for (let i = 0; i < n; i++) {
        const a = R(0, 6.283), v = R(14, 60) * power;
        emit(SPARK, x, y, z, Math.cos(a) * v + dx * 50, R(12, 62) * power, Math.sin(a) * v + dz * 50, R(0.18, 0.5), R(0.32, 0.6), 0.15, -150, 1.4,
            r, g, b, 1, floor);
    }
}

export function fxGlow(x, y, z, size, r, g, b, life = 0.16) {
    if (mesh) emit(GLOW, x, y, z, 0, 0, 0, life, size, size * 1.35, 0, 1, r, g, b, 1, y - 50);
}

// kepulan serbaguna: warnanya menentukan jenisnya (gelap = asap, terang = percik, sisanya debu)
export function fxPuff(x, y, z, hex, scale) {
    if (!mesh) return;
    const r = (hex >> 16 & 255) / 255, g = (hex >> 8 & 255) / 255, b = (hex & 255) / 255;
    const mx = Math.max(r, g, b), mn = Math.min(r, g, b);
    if (mx < 0.3) {
        for (let i = 0; i < 2; i++) emit(SMOKE, x + R(-1, 1), y, z + R(-1, 1), R(-4, 4), R(12, 24), R(-4, 4), R(1.1, 2.1), scale * 0.7, scale * R(2.4, 3.6),
            2, 0.9, 0.035, 0.032, 0.03, 0.6, y - 40, R(-0.5, 0.5), i * 0.05);
    } else if (mx - mn > 0.42) {
        fxGlow(x, y + 0.6, z, scale * 1.5, r * r, g * g, b * b, 0.2);
        fxSparks(x, y + 0.4, z, Math.min(7, 2 + scale * 0.5 | 0), y - 0.6, 0, 0, 0.55 + scale * 0.03, r * r, g * g, b * b);
    } else {
        const n = Math.min(7, 2 + scale * 0.35 | 0);
        for (let i = 0; i < n; i++) {
            const a = i / n * 6.283 + R(-0.4, 0.4), v = R(1.6, 3.4) * scale;
            emit(DUST, x, y + scale * 0.1, z, Math.cos(a) * v, R(2, 7), Math.sin(a) * v, R(0.45, 0.95), scale * 0.28, scale * R(0.7, 1.15),
                2, 3.2, r * r * 0.5, g * g * 0.5, b * b * 0.5, 0.42, y - 0.6, R(-0.8, 0.8));
        }
    }
}

export function fxFlame(x, y, z, s = 1, floor = y - 3) {
    if (!mesh) return;
    emit(FIRE, x + R(-1, 1) * s, y, z + R(-1, 1) * s, R(-2, 2), R(14, 24) * s, R(-2, 2), R(0.45, 0.8), 3.2 * s, 5.5 * s, 12, 0.8, 1, 1, 1, 0.9, floor, R(-1, 1));
    if (Math.random() < 0.4) emit(SMOKE, x, y + 6 * s, z, R(-3, 3), R(16, 26), R(-3, 3), R(1.4, 2.4), 4 * s, 15 * s, 3, 0.7, 0.035, 0.032, 0.03, 0.55, floor, R(-0.5, 0.5));
}

export function tickParticles(dt) {
    if (!mesh) return;
    clock += dt;
    U.uT.value = clock;
    if (hi >= lo) {
        ibuf.updateRange.offset = lo * ST; ibuf.updateRange.count = (hi - lo + 1) * ST;
        ibuf.needsUpdate = true; lo = MAX; hi = -1;
    }
    mesh.visible = clock < lastDeath;
}

// udara: [r,g,b,kuat, ukuran, kedip, vx,vy,vz, jumlah] dari looks.js
export function tickMotes(T, x, y, z, air) {
    if (!motes) return;
    motes.visible = !!air;
    if (!air) return;
    MU.uT.value = T % 2048;
    MU.uF.value.set(x, y, z);
    MU.uC.value.set(air[0], air[1], air[2], air[3]);
    MU.uS.value.set(air[4], air[5]);
    MU.uV.value.set(air[6], air[7], air[8]);
    motes.geometry.instanceCount = air[9];
}

export function resetParticles() {
    if (!mesh) return;
    for (let i = 0; i < MAX; i++) buf[i * ST + 6] = -99;
    lo = 0; hi = MAX - 1; lastDeath = 0;
}

// dipakai pemanasan: satu partikel di depan kamera supaya programnya siap
export function primeParticles(x, y, z) {
    if (!mesh) return;
    fxExplosion(x, y, z, 0.05);
    tickParticles(0.01);
}
