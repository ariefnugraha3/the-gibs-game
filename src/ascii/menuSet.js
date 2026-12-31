// latar menu utama: monas dan jakarta 2045 setelah hujan. semuanya adegan 3d kecil
// yang digambar ulang jadi huruf oleh view.js; gerak kursor menggeser kameranya.
import { AsciiStage, AMBER, EMBER, PALE, RED, TEAL } from './stage.js';
import { TAU, V, V2, add, hull, lathe, lerp, mix, mul, prism, smooth, tube } from './kit.js';

const FULL_V = 'varying vec3 wp; void main() { vec4 w = modelMatrix * vec4(position, 1.); wp = w.xyz; gl_Position = projectionMatrix * viewMatrix * w; }';
const NOISE = `
precision highp float;
uniform sampler2D noise; uniform float now; varying vec3 wp;
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return texture2D(noise, (i + f + .5) / 128.).r; }
float fbm(vec2 p) { return vn(p) * .5 + vn(p * 2.03 + 17.) * .25 + vn(p * 4.1 + 5.) * .15 + vn(p * 8.3 + 31.) * .1; }`;

// awan rendah yang disinari kota terbakar dari bawah, bulan, dan kilat jauh
const SKY_F = NOISE + `
uniform vec3 moon; uniform float flash;
void main() {
    vec3 d = normalize(wp - cameraPosition);
    float up = max(d.y, 0.);
    vec2 q = vec2(d.x * 1.5, 1.) / (up + .1);
    float n = fbm(q * 1.1 + vec2(now * .02, now * .01));
    float big = fbm(q * vec2(.55, 1.) + n * 1.1 + vec2(-now * .012, 3.));
    float cl = smoothstep(.4, .72, big * .72 + fbm(q * vec2(2.2, 4.6) + n * 2.) * .34);
    float side = .5 + .5 * sin(d.x * 5.2 + 1.1) * cos(d.x * 2.3);
    float low = exp(-up * 5.);
    vec3 warm = mix(vec3(.34, .12, .06), vec3(.66, .3, .1), side) * low;
    vec3 c = warm * (.22 + .78 * cl) + vec3(.2, .13, .2) * cl * exp(-up * 1.6) + vec3(.02, .035, .055) * (1. - low);
    float m = distance(d, moon), veil = 1. - cl * .5;
    float disc = 1. - smoothstep(.074, .079, m);
    float mare = smoothstep(.45, .6, fbm(d.xy * 34.)) * .45;
    c = mix(c, vec3(.98, .9, .76) * (.84 - mare), disc * veil);
    c += vec3(.5, .4, .32) * exp(-max(m - .075, 0.) * 15.) * (.06 + .34 * cl) * (1. - disc);
    c += vec3(.55, .72, .8) * flash * cl * smoothstep(.55, .1, distance(d.xy, vec2(-.32, .22)));
    gl_FragColor = vec4(clamp(c, 0., 1.), 1.);
}`;

// pelataran basah: gambar sebelumnya dibalik di garis cakrawala lalu diriakkan
const WET_F = NOISE + `
uniform sampler2D last; uniform vec2 res; uniform float hz;
void main() {
    vec2 u = gl_FragCoord.xy / res;
    float dist = length(wp - cameraPosition);
    float wet = smoothstep(.36, .62, fbm(wp.xz * .028 + 9.)) * .85 + .15;
    float rip = fbm(wp.xz * vec2(.16, .5) + vec2(now * .3, now * .12)) - .5;
    float far = 1. - smoothstep(0., 420., dist);
    vec2 m = vec2(u.x + rip * .012 * far, 2. * hz - u.y + rip * .05 * far);
    vec3 r = texture2D(last, clamp(m, .001, .999)).rgb * step(m.y, .998);
    vec2 g = abs(fract(wp.xz / 14.) - .5);
    float line = smoothstep(.46, .5, max(g.x, g.y)) * (1. - smoothstep(60., 210., dist));
    vec3 base = vec3(.075, .07, .072) * (.5 + .8 * vn(wp.xz * .5)) + vec3(.09, .07, .05) * line;
    vec3 c = base * (1. - wet * .6) + r * wet * mix(.42, .8, smoothstep(20., 260., dist));
    // tetes hujan membentuk cincin di genangan
    vec2 cell = floor(wp.xz / 7.), f = fract(wp.xz / 7.) - .5;
    float h = texture2D(noise, (cell + .5) / 128.).g, age = fract(now * .55 + h * 7.);
    float ring = smoothstep(.05, .0, abs(length(f - (h - .5) * .4) - age * .42)) * (1. - age);
    c += vec3(.5, .55, .6) * ring * wet * step(.55, h) * (1. - smoothstep(20., 120., dist));
    gl_FragColor = vec4(clamp(c, 0., 1.), 1.);
}`;

// asap kebakaran: bara di pangkal, kelabu saat naik dan condong terbawa angin
const SMOKE_V = 'varying vec2 vUv; varying vec3 wp; void main() { vUv = uv; vec4 w = modelMatrix * vec4(position, 1.); wp = w.xyz; gl_Position = projectionMatrix * viewMatrix * w; }';
const SMOKE_F = NOISE + `
uniform float seed; uniform float lean; varying vec2 vUv;
void main() {
    float y = vUv.y, x = (vUv.x - .5) - lean * y * y;
    float w = mix(.045, .3, pow(y, .8));
    float n = fbm(vec2(x * 9. + seed, y * 6. - now * .22) + fbm(vec2(x * 5., y * 4. - now * .12) + seed) * 1.6);
    float a = smoothstep(1., .25, abs(x + (n - .5) * .16) / w) * smoothstep(.22, .62, n + .14) * smoothstep(1., .5, y) * smoothstep(0., .02, y);
    vec3 c = mix(vec3(1., .46, .12), vec3(.17, .125, .12), smoothstep(0., .34, y - (n - .5) * .3));
    c *= .7 + .9 * n;
    gl_FragColor = vec4(c, a * .92);
}`;

function noiseTexture() {
    const n = 128, a = new Uint8Array(n * n * 4);
    let s = 7;
    for (let i = 0; i < a.length; i++) { s = (Math.imul(s, 1103515245) + 12345) >>> 0; a[i] = s >>> 23; }
    const t = new THREE.DataTexture(a, n, n, THREE.RGBAFormat, THREE.UnsignedByteType);
    t.wrapS = t.wrapT = THREE.RepeatWrapping;
    t.magFilter = t.minFilter = THREE.LinearFilter;
    t.needsUpdate = true;
    return t;
}

export class MenuSet extends AsciiStage {
    constructor() { super(); this.pointer = V2(); this.ease = V2(); this.noise = noiseTexture(); this.cam.far = 4000; }

    shader(fragmentShader, uniforms, o = {}) {
        const u = { noise: { value: this.noise }, now: { value: 0 } };
        for (const k in uniforms) u[k] = { value: uniforms[k] };
        const m = new THREE.ShaderMaterial({ vertexShader: FULL_V, fragmentShader, uniforms: u, ...o });
        m.own = [];
        this.mats.push(m);
        return m;
    }

    menu() {
        const { root, rng } = this;
        Object.assign(this.light, { keyDir: V(0.35, 0.5, -0.5), keyCol: mul(PALE, 0.5), rimCol: V(0.42, 0.24, 0.13), amb: 0.1, fog: V2(500, 2600) });
        const moon = V(0.165, 0.315, -1).normalize();
        this.n.sky = this.shader(SKY_F, { moon, flash: 0 }, { side: 1, depthWrite: false });
        const dome = this.put(root, new THREE.SphereGeometry(2600, 32, 16), this.n.sky);
        dome.renderOrder = -2;
        this.mirror = this.shader(WET_F, { last: null, res: V2(1, 1), hz: 0.3 });
        this.put(root, new THREE.PlaneGeometry(2400, 1000).rotateX(-Math.PI / 2), this.mirror, V(0, 0, 100));

        // tugu dan cawannya, disorot dari bawah
        const stone = this.clay(V(1, 0.94, 0.84), { keyCol: V(0.42, 0.38, 0.34), keyDir: V(-0.5, 0, 0.85), amb: 0.2, rimCol: mul(PALE, 0.3), lampPos: V(-20, 14, 42), lampCol: V(1.5, 1.28, 0.98), lampR: 210, fog: V2(1500, 3000) });
        this.n.flame = this.clay(AMBER, { glow: 1, vcol: 0 });
        const m = this.monas(root, stone, this.n.flame);
        m.scale.setScalar(1.12);
        for (const s of [-1, 1]) {
            const b = this.beam(root, 1, 6, 130, mul(PALE, 0.8), 0.07).parent;
            b.position.set(s * 34, 1, 16);
            b.rotation.z = s * 0.2;
        }

        this.city();
        this.plaza();

        // asap dari gedung yang terbakar
        this.n.smoke = [];
        for (const [x, z, w, h, lean, y] of [[-330, -520, 420, 520, -0.32, 118], [352, -470, 360, 460, -0.26, 96], [-70, -760, 420, 420, -0.3, 80], [640, -640, 420, 420, -0.22, 70]]) {
            const mat = this.shader(SMOKE_F, { seed: rng.randf() * 50, lean }, { vertexShader: SMOKE_V, transparent: true, depthWrite: false, side: 2 });
            this.n.smoke.push(this.put(root, new THREE.PlaneGeometry(w, h).translate(0, h / 2, 0), mat, V(x, y, z)));
        }

        // sorot patroli dan pesawat pengangkut robot
        this.n.beams = [];
        for (const [x, z, a] of [[-300, -400, 0.1], [130, -420, 2.6], [470, -380, 4.4]]) {
            const b = this.beam(root, 1.5, 13, 560, mix(PALE, TEAL, 0.35), 0.17).parent;
            b.position.set(x, 30, z);
            this.n.beams.push([b, a]);
        }
        this.n.ships = [];
        const plate = this.clay(V(0.3, 0.3, 0.34), { rimCol: V(0.6, 0.32, 0.18), vcol: 0 });
        for (let i = 0; i < 3; i++) {
            const s = this.node(root), k = [1, 0.62, 0.5][i];
            hull(s, plate, [[-26, 5, 3], [-14, 11, 5], [8, 10, 5], [22, 4, 2.4], [27, 1, 1]], V(), V(), 'z');
            for (const x of [-1, 1]) {
                prism(s, plate, [V2(x * 8, 8), V2(x * 24, -8), V2(x * 24, -14), V2(x * 8, -12)], 1.4, V(), V(), 0.2, 'y');
                this.ball(s, 1.7, this.clay(RED, { glow: 1, vcol: 0, gain: 1.4 }), V(x * 23, 0, -12), 8);
            }
            const b = this.beam(s, 1.6, 15, 130, PALE, 0.34).parent;
            b.rotation.x = Math.PI;
            s.scale.setScalar(k);
            this.n.ships.push([s, b, i]);
        }

        this.drift(root, 150, { tint: EMBER, tintB: AMBER, box: V(420, 130, 260), vel: V(9, 11, 5), sway: V(5, 2, 4), dotSize: V2(0.75, 0.75), twinkle: 0.8 }, V(10, 60, 90));
        this.drift(root, 260, { tint: V(0.55, 0.62, 0.7), box: V(260, 130, 200), vel: V(-10, -150, 0), dotSize: V2(0.12, 6.5), power: 0.3, twinkle: 0 }, V(0, 60, 190));
    }

    city() {
        const { root, rng } = this, far = [], mid = [], near = [], dark = V(0.16, 0.13, 0.15);
        const tower = (out, x, z, w, h, d) => {
            out.push([V(x, 0, z), w, h, d]);
            if (rng.randf() < 0.55) out.push([V(x, h, z), w * 0.62, h * rng.randfRange(0.06, 0.16), d * 0.62]);
            if (rng.randf() < 0.45) out.push([V(x + w * 0.15, h, z), 1.4, h * rng.randfRange(0.2, 0.36), 1.4]);
        };
        for (let i = 0; i < 90; i++) tower(far, lerp(-1150, 1250, (i + rng.randf()) / 90), rng.randfRange(-980, -820), rng.randfRange(20, 44), rng.randfRange(50, 210) * (0.6 + 0.5 * Math.abs(Math.sin(i * 0.31))), 30);
        for (let i = 0; i < 64; i++) {
            const x = lerp(-820, 900, (i + rng.randf() * 0.8) / 64);
            if (Math.abs(x) < 60) continue;
            tower(mid, x, rng.randfRange(-640, -480), rng.randfRange(24, 42), rng.randfRange(40, 150) * (0.55 + 0.75 * Math.abs(Math.sin(i * 0.47 + 1))), 34);
        }
        for (let i = 0; i < 30; i++) {
            const x = lerp(-620, 700, (i + rng.randf() * 0.7) / 30);
            if (Math.abs(x) < 105) continue;
            tower(near, x, rng.randfRange(-340, -250), rng.randfRange(26, 46), rng.randfRange(16, 54), 30);
        }
        const lights = (lit, k, win) => ({ win, lit, vcol: 0, winA: mul(AMBER, k), winB: mul(PALE, k * 0.9) });
        this.blocks(far, this.clay(V(0.34, 0.2, 0.17), { ...lights(0.12, 0.42, V2(14, 17)), rimCol: V(0.12, 0.06, 0.04), amb: 0.62, keyCol: V(0.4, 0.22, 0.12), keyDir: V(0.8, 0.2, 0.5) }));
        this.blocks(mid, this.clay(V(0.24, 0.18, 0.19), { ...lights(0.3, 0.8, V2(8.5, 11)), burn: 0.4, amb: 0.42, rimCol: V(0.2, 0.1, 0.06), keyCol: V(1, 0.55, 0.3), keyDir: V(0.85, 0.2, 0.35) }));
        this.blocks(near, this.clay(dark, { ...lights(0.34, 0.95, V2(6, 8)), amb: 0.36, rimCol: V(0.2, 0.1, 0.06), keyCol: V(0.9, 0.5, 0.28), keyDir: V(0.85, 0.2, 0.35) }));

        // siluet khas: wisma 46 berpuncak miring, menara kembar, kubah istiqlal
        const glass = this.clay(V(0.3, 0.27, 0.3), { ...lights(0.42, 0.9, V2(9, 11)), amb: 0.4, keyCol: V(0.9, 0.52, 0.3), keyDir: V(0.85, 0.2, 0.35) });
        const w46 = this.node(root, V(-215, 0, -520));
        this.box(w46, V(40, 190, 34), glass, V(0, 95, 0));
        prism(w46, this.clay(V(0.72, 0.68, 0.66), { vcol: 0, amb: 0.35 }), [V2(-20, 188), V2(20, 188), V2(16, 214), V2(5, 236), V2(-1, 270), V2(-3, 236), V2(-9, 208)], 30, V(), V(), 0.4);
        for (const s of [-1, 1]) {
            const t = this.node(root, V(250 + s * 26, 0, -560));
            hull(t, glass, [[0, 17, 17, 0.4], [120, 15, 15, 0.4], [176, 10, 10, 0.4], [204, 3, 3, 0.4], [238, 0.6, 0.6, 0.4]]);
        }
        const white = this.clay(V(0.95, 0.9, 0.84), { keyDir: V(-0.4, 0.1, 0.9), keyCol: V(0.62, 0.56, 0.48), amb: 0.25, vcol: 0 });
        const mosque = this.node(root, V(196, 0, -230));
        this.box(mosque, V(74, 17, 40), white, V(0, 8.5, 0));
        lathe(mosque, white, [[0, 0], [21, 0], [22, 7], [19, 15], [12, 21], [4, 24.5], [0, 25]], 18, V(0, 17, 0));
        tube(mosque, white, [V(0, 41, 0), V(0, 50, 0)], 0.6, 5);
        hull(mosque, white, [[0, 3, 3, 0.3], [70, 2.4, 2.4, 0.3], [72, 3.4, 3.4, 0.3], [75, 3.4, 3.4, 0.3], [76, 1.2, 1.2, 0.3], [96, 0.3, 0.3, 0.3]], V(50, 0, 6));

        // lampu bahaya di puncak menara
        this.n.warn = this.clay(RED, { glow: 1, vcol: 0, gain: 1.5 });
        for (const e of [...mid, ...far]) if (e[1] < 2) this.ball(root, 2, this.n.warn, V(e[0].x, e[0].y + e[2], e[0].z), 6);
    }

    plaza() {
        const { root, rng } = this;
        const leaf = this.clay(V(0.2, 0.3, 0.17), { rimCol: V(0.42, 0.24, 0.1), amb: 0.2 }), bark = this.clay(V(0.26, 0.2, 0.16));
        const crowns = [], trunks = [];
        for (let i = 0; i < 74; i++) {
            const s = i % 2 ? 1 : -1, x = s * rng.randfRange(74, 520), z = rng.randfRange(-210, -30) - Math.abs(x) * 0.1, h = rng.randfRange(9, 16);
            trunks.push([V(x, 0, z), 1.2, h, 1.2]);
            for (let j = 0; j < 3; j++) crowns.push([x + rng.randfRange(-6, 6), h + rng.randfRange(-1, 6), z + rng.randfRange(-4, 4), rng.randfRange(5.5, 9.5)]);
        }
        this.blocks(trunks, bark);
        const c = this.instanced(new THREE.IcosahedronGeometry(1, 1), leaf, crowns.length), M = new THREE.Matrix4();
        crowns.forEach((e, i) => c.setMatrixAt(i, M.makeScale(e[3], e[3] * 0.78, e[3]).setPosition(e[0], e[1], e[2])));

        // deret lampu taman menuju tugu; dua di antaranya sekarat
        const steel = this.clay(V(0.4, 0.38, 0.38));
        this.n.lamps = [];
        for (let i = 0; i < 9; i++) for (const s of [-1, 1]) {
            const z = 226 - i * 25, x = s * (36 + i * 1.2), p = this.node(root, V(x, 0, z));
            tube(p, steel, [V(), V(0, 15.5, 0)], 0.42, 6);
            tube(p, steel, [V(0, 0, 0), V(0, 2.4, 0)], 1, 6);
            const glow = this.clay(mix(PALE, AMBER, 0.4), { glow: 1, vcol: 0 });
            this.ball(p, 1.15, glow, V(0, 16.4, 0), 10);
            this.n.lamps.push([glow, (i * 7 + (s > 0 ? 3 : 0)) % 11 === 0 ? 1 : 0, i * 1.7 + s]);
        }

        // rintangan perang di pelataran
        const lit = { keyCol: V(0.95, 0.72, 0.5), keyDir: V(0.45, 0.75, 0.4), amb: 0.3 };
        const block = this.clay(V(0.42, 0.37, 0.33), { ...lit, rimCol: V(0.3, 0.18, 0.1) }), iron = this.clay(V(0.5, 0.34, 0.24), { ...lit, rimCol: V(0.5, 0.28, 0.14) });
        for (const [x, z, y] of [[58, 214, 0.2], [82, 196, -0.35], [-6, 168, 0.1], [112, 238, 0.5], [-58, 150, -0.2], [66, 120, 0], [-84, 206, 0.3]]) {
            const b = this.node(root, V(x, 0, z));
            b.rotation.y = y;
            prism(b, block, [V2(-2.6, 0), V2(2.6, 0), V2(1.5, 1.6), V2(0.9, 6), V2(-0.9, 6), V2(-1.5, 1.6)], 21, V(0, 0, 0), V(0, 90, 0), 0.2);
        }
        for (const [x, z, k] of [[40, 246, 1], [20, 190, 1], [92, 160, 1], [-30, 128, 1], [140, 200, 1.1], [-104, 176, 1]]) {
            const h = this.node(root, V(x, 4.6 * k, z));
            h.rotation.y = x;
            for (const r of [V(0.9, 0, 0.7), V(-0.9, 0.4, 0.7), V(0.1, 1.2, -1)]) {
                const b = this.box(h, V(1.3, 15 * k, 1.3), iron);
                b.rotation.set(r.x, r.y, r.z);
            }
        }
        const rubble = [];
        for (let i = 0; i < 70; i++) { const s = rng.randfRange(0.6, 2.6); rubble.push([V(rng.randfRange(-150, 190), 0, rng.randfRange(110, 285)), s * 1.6, s, s * 1.3]); }
        this.blocks(rubble, block);

        // patroli robot melintas jauh di depan tugu
        const spots = [];
        for (let i = 0; i < 14; i++) spots.push(V((i >> 1) * 21 + (i % 2) * 6, 0, (i % 2) * 17));
        this.n.patrol = this.legion('C', spots, { gain: 1.5, eye: RED, amb: 0.35, tint: V(0.8, 0.72, 0.68) });
        this.n.patrol.turn = -Math.PI / 2;
    }

    menuGo(t) {
        const { n, cam } = this, P = this.ease, asp = cam.aspect || 1.78, wide = smooth(0.9, 1.6, asp);
        P.x += (this.pointer.x - P.x) * 0.06; P.y += (this.pointer.y - P.y) * 0.06;
        const from = V(-4 + P.x * 15 + Math.sin(t * 0.06) * 5, 7.5 + P.y * 2.4 + Math.sin(t * 0.11) * 0.7, 322);
        const yaw = lerp(0, 0.195, wide), fov = lerp(62, 40, wide), d = 330;
        this.look(from, V(-Math.tan(yaw) * d + P.x * 7, from.y + 46 + P.y * -5, from.z - d), fov);
        const pitch = Math.atan2(46 - P.y * 5, d), hz = 0.5 - 0.5 * Math.tan(pitch) / Math.tan(fov * Math.PI / 360);
        this.mirror.uniforms.hz.value = hz;

        const bolt = Math.max(0, Math.sin(t * 0.37) - 0.985) * 66;
        n.sky.uniforms.flash.value = bolt * (0.5 + 0.5 * Math.sin(t * 61));
        n.flame.uniforms.gain.value = 0.9 + 0.08 * Math.sin(t * 9.1) + 0.06 * Math.sin(t * 15.7);
        n.warn.uniforms.gain.value = Math.sin(t * 2.1) > 0.1 ? 1.5 : 0.18;
        for (const [m, sick, p] of n.lamps) m.uniforms.gain.value = sick ? (Math.sin(t * 23 + p) * Math.sin(t * 7.3) > -0.2 ? 1 : 0.12) : 1.05;
        for (const [b, a] of n.beams) b.rotation.set(-0.22 + 0.16 * Math.sin(t * 0.17 + a * 2), 0, 0.55 * Math.sin(t * 0.13 + a));
        for (const [s, b, i] of n.ships) {
            const u = (t * [0.011, 0.016, 0.013][i] + [0.55, 0.15, 0.82][i]) % 1, dir = i === 1 ? -1 : 1;
            s.position.set(lerp(-560, 620, dir > 0 ? u : 1 - u), 118 + i * 26 + Math.sin(t * 0.7 + i) * 3, [-150, -300, -380][i]);
            s.rotation.set(0.05, dir * Math.PI / 2, Math.sin(t * 0.5 + i) * 0.04);
            b.rotation.set(Math.PI + 0.3 * Math.sin(t * 0.6 + i * 2), 0, 0.25 * Math.sin(t * 0.43 + i));
        }
        this.stride(n.patrol.rig, t * 3.4, 0.45);
        this.march(n.patrol, V(150 - (t * 6) % 480, 0, 128));
    }
}
